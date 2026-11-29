#!/usr/bin/env python3
"""Render the real analytics view and check data, chart, and calendar behavior in Qt."""
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
ROOT=Path(__file__).resolve().parent.parent
state=(ROOT/'OmaVibesState.qml').read_text()
methods={m.group(1):m.group(0) for m in re.finditer(r'    function (\w+)\([^)]*\) \{.*?^    \}',state,re.S|re.M)}
needed=['dateKeyFor','parseDateKey','dayStart','lifetimeWords','lifetimeTypingSeconds','lifetimeActiveDays','lifetimeBestDay','lifetimeLongestStreak','lifetimeTier','lifetimeTierIndex','lifetimeNextTier','lifetimeTierProgress','lifetimeWordsToNextTier']
helpers='\n'.join(methods[k] for k in needed)
tiers=state[state.index('    readonly property var typingTiers:'):state.index('    function lifetimeWords()')]
qml=r'''import QtQuick
import QtTest
import "AnalyticsData.js" as Data
import "GuideData.js" as Guide
import "VolumePalette.js" as Palette
TestCase {
 id: test
 name: "Dashboard"
 visible: true
 width: 600; height: 740
 when: windowShown
 Rectangle { anchors.fill:parent;color:"#151923" }
 QtObject {
  id: state
  property var dailyWords: ({})
  property var dailyTypingSeconds: ({})
  property var dailyTrackedSeconds: ({})
  property var keyCounts: ({})
  property var favoritePacks: ["nk cream","akko lavender purples"]
  property string currentPack: "NK Cream"
  property string requestedPack: "NK Cream"
  property bool isPlaying: true
  property string soundVariation: "natural"
  property bool keyReleaseSound: true
  property bool analyticsTrackingActive: true
  function volumeFor(name){return 6}
  function lifetimeKeyPresses(){var n=0;for(var k in keyCounts)n+=keyCounts[k];return n}
 __TIERS__
 __HELPERS__
 }
 property string samplePalette: __PALETTE__
 VolumeBlocks { id: blocks; x: 20; y: 20; width: 440; available: true; level: 3; visible: false; onLevelRequested: function(value) { blocks.level=value } }
 ThemeIcon { id: iconTest; x:20; y:60; text:"★"; font.pixelSize:40; colors:blocks.gradientColors; color:"#ffffff"; visible:false }
 AnalyticsView { id:screen;anchors.fill:parent;anchors.margins:12;omaState:state;uiFont:"DejaVu Sans" }
 function initTestCase() {
  var words={},typing={},tracked={}
  for(var d=Data.date("2026-01-01"),i=0;d<=Data.date("2026-11-29");d=Data.addDays(d,1),i++) {
   var key=Data.dateKey(d),n=i%7===2||i%11===0?0:Math.floor(150+Math.pow(Math.sin(i*1.77),2)*1800)
   words[key]=n;typing[key]=n*1.8;tracked[key]=n*2.4
  }
  state.dailyWords=words;state.dailyTypingSeconds=typing;state.dailyTrackedSeconds=tracked
  state.keyCounts={E:32145,T:24960,A:19800,O:16432,I:14320,N:12840,S:11340,H:9880,R:9120,D:7800,L:6700,U:6200,C:5900,M:5700,W:5100,F:4400,G:4100,Y:3800,P:3100,B:2800,V:2200,K:1800,J:800,X:450,Q:300,Z:240,SPACE:64000,ENTER:7500}
 }
 function init() {screen.visible=true;blocks.visible=false;blocks.available=true;test.width=600;test.height=740;screen.today="2026-11-29";screen.anchor=screen.today;screen.calendarYear=2026;screen.view="stats";screen.section="overview";screen.period="week";screen.selectedDay="";screen.metric="words";findChild(screen,"activityScroll").contentY=0}
 function test_theme_accent_roles() {
  var raw='magenta="#bb66cc"\nred="#dd4455"\nblue="#5577dd"\ncyan="#44bbcc"\ngreen="#66bb77"\nyellow="#ddbb44"\norange="#dd8844"\nforeground="#eeeeee"'
  var roles=Palette.accents(raw,[])
  compare(roles.length,8)
  compare(roles[0],"#5577dd");compare(roles[1],"#44bbcc")
  compare(roles[5],"#dd4455");compare(roles[6],"#bb66cc")
  compare(JSON.stringify(roles),JSON.stringify(Palette.accents(raw.split("\n").reverse().join("\n"),[])))
 }
 function test_volume_palette_sizes_and_order() {
  for(var count of [0,1,3,5,10,16,30]) {
   var raw="";for(var i=0;i<count;i++)raw+="color"+i+" = \"#"+(20+i*7).toString(16).padStart(2,"0")+"7090\"\n"
   var colors=Palette.palette(raw,["#102030","#90a0b0","#e0e0e0"])
   compare(colors.length,10)
   compare(JSON.stringify(colors),JSON.stringify(Palette.palette(raw,["#102030","#90a0b0","#e0e0e0"])))
   verify(colors.some(function(color,index){return index>0&&Palette.luminance(color)<Palette.luminance(colors[index-1])}))
   if(count>=10) colors.forEach(function(color){verify(Palette.parse(raw).indexOf(color)>=0)})
  }
  compare(Palette.parse('color0 = "#abc"\ncolor1 = "#aabbcc"\nbroken="pink"').length,1)
  compare(Palette.palette('accent = "#777777"',["#777777"]).length,10)
  var visible=Palette.palette('background="#000000"\ndark_background="#030303"\naccent="#ee8844"\nforeground="#eeeeee"',[])
  compare(visible.length,10)
  visible.forEach(function(color){verify(Palette.luminance(color)>=.08)})
  compare(blocks.gradientColors.length,3)
  blocks.gradientColors.forEach(function(color){verify(blocks.themeAccents.indexOf(color)>=0)})
 }
 function test_volume_blocks_click_drag_keys_and_theme() {
  screen.visible=false;blocks.visible=true;blocks.level=3;blocks.paletteText=samplePalette
  var first=blocks.colors[0],last=blocks.colors[9]
  var step=blocks.segmentWidth
  mouseClick(blocks,7.5*step,blocks.height/2);compare(blocks.level,8)
  mousePress(blocks,1.5*step,blocks.height/2)
  mouseMove(blocks,9.5*step,blocks.height/2)
  mouseRelease(blocks,9.5*step,blocks.height/2);compare(blocks.level,10)
  keyClick(Qt.Key_Left);compare(blocks.level,9);keyClick(Qt.Key_Home);compare(blocks.level,1);keyClick(Qt.Key_End);compare(blocks.level,10)
  blocks.available=false;mouseClick(blocks,0.5*step,blocks.height/2);compare(blocks.level,10)
  blocks.available=true;blocks.paletteText='background="#eeeeee"\nforeground="#222222"\naccent="#cc4455"'
  verify(blocks.colors[0]!==first||blocks.colors[9]!==last)
  blocks.paletteText=samplePalette;blocks.level=7;test.width=480;test.height=120;wait(180)
  grabImage(test).save("/tmp/omavibes-volume-blocks.png")
 }
 function test_appearance_live_switch() {
  screen.colorful=true
  screen.themeColors=["#ee8844","#55bbcc","#aa88ff","#99dd66"]
  compare(screen.sliceColor(0),"#ee8844")
  compare(screen.sliceColor(1),"#55bbcc")
  screen.colorful=false
  verify(screen.sliceColor(0)!=="#ee8844")
  screen.colorful=true
  iconTest.visible=true;iconTest.colorful=true
  screen.visible=false;wait(80)
  var shot=grabImage(iconTest),painted=0
  for(var x=0;x<shot.width;x++)for(var y=0;y<shot.height;y++)if(shot.alpha(x,y)>0)painted++
  verify(painted>20)
  iconTest.colorful=false;wait(30)
  verify(grabImage(iconTest).width>0)
  iconTest.visible=false
  screen.themeColors=blocks.colors.slice(0,8)
 }
 function test_classic_slider_and_colorful_heatmap() {
  blocks.colorful=false
  compare(String(blocks.stopColor(0)),String(blocks.stopColor(2)))
  blocks.colorful=true
  compare(blocks.stopColor(0),blocks.gradientColors[0])
  screen.colorful=true
  var tinted=screen.tint("#44bbcc",.75)
  verify(tinted.g>.7);verify(tinted.b>.7);compare(tinted.a,.75)
  for(var level=1;level<=4;level++) {
   var cell=screen.heatColor(level)
   verify(cell.r+cell.g+cell.b>.1)
   verify(cell.a>.5)
  }
  verify(String(screen.heatColor(1))!==String(screen.heatColor(4)))
  screen.colorful=false
  compare(String(screen.heatColor(4)),String(screen.accent))
  screen.colorful=true
 }
 function test_gradient_volume_fill() {
  blocks.available=true;blocks.level=4
  var colors=JSON.stringify(blocks.gradientColors)
  compare(findChild(blocks,"volume-track").height,6)
  compare(findChild(blocks,"volume-fill").width,blocks.width*.4)
  blocks.level=10
  compare(findChild(blocks,"volume-fill").width,blocks.width)
  compare(JSON.stringify(blocks.gradientColors),colors)
  blocks.available=false
  compare(findChild(blocks,"volume-fill").width,0)
  tryCompare(findChild(blocks,"volume-thumb"),"opacity",0)
 }
 function test_current_guide_topics() {
  compare(Guide.topics.length,5)
  var ids={}
  Guide.topics.forEach(function(topic){verify(!ids[topic.id]);ids[topic.id]=true;verify(topic.title.length>0);verify(topic.sections.length>0);topic.sections.forEach(function(s){verify(s.heading.length>0);verify(s.body.length>0)})})
  verify(!ids.install);verify(ids.metrics);verify(ids.troubleshooting)
  verify(Guide.topic("metrics").sections.some(function(s){return s.body.indexOf("Shannon entropy")>=0}))
 }
 function test_calendar_leap_year_and_boundaries() {
  var calendar=Data.yearCalendar(2024,"2026-11-29",{"2024-02-29":42},{})
  var days=[];calendar.columns.forEach(function(week){compare(week.length,7);week.forEach(function(day){if(day.inside)days.push(day.key)})})
  compare(days.length,366);compare(days[0],"2024-01-01");compare(days[days.length-1],"2024-12-31");verify(days.indexOf("2024-02-29")>=0);compare(calendar.total,42)
  var seen={};days.forEach(function(key){verify(!seen[key]);seen[key]=true})
  compare(Data.yearCalendar(2023,"2026-11-29",{},{}).columns.reduce(function(n,w){return n+w.filter(function(d){return d.inside}).length},0),365)
 }
 function test_future_days_and_matching_comparison() {
  var words={"2026-11-23":100,"2026-11-24":200,"2026-11-25":9000,"2026-11-16":50,"2026-11-17":100,"2026-11-18":10000}
  var p=Data.period("week","2026-11-24","2026-11-24",words,{},{});
  compare(p.words,300);compare(p.days,2);compare(p.average,150);compare(p.previousWords,150);compare(p.change,100)
  compare(p.points.length,7);verify(p.points[2].future);compare(p.points[2].words,0)
  var c=Data.yearCalendar(2026,"2026-11-24",words,{})
  var future=c.columns.reduce(function(a,w){return a.concat(w)},[]).filter(function(d){return d.key==="2026-11-25"})[0];compare(future.words,0)
 }
 function test_period_series_and_summary_agree() {
  for(var mode of ["week","month","year"]) {
   var p=Data.period(mode,"2026-11-29","2026-11-29",state.dailyWords,state.dailyTypingSeconds,state.dailyTrackedSeconds)
   compare(p.words,p.points.reduce(function(n,point){return n+point.words},0))
   compare(p.seconds,p.points.reduce(function(n,point){return n+point.seconds},0))
  }
  compare(Data.shift("month","2024-03-31",-1),"2024-02-01")
  compare(Data.shift("week","2026-01-02",-1),"2025-12-26")
 }
 function test_hover_lift_keeps_layout_stable() {
  var metric=findChild(screen,"metric-Estimated words"),scroll=findChild(screen,"activityScroll")
  verify(metric!==null);var width=metric.width,height=scroll.contentHeight
  mouseMove(metric,metric.width/2,metric.height/2);wait(180)
  verify(metric.scale>1);compare(metric.width,width);compare(scroll.contentHeight,height)
  mouseMove(screen,0,0);wait(180);verify(Math.abs(metric.scale-1)<.001)
 }
 function test_keyboard_usage_selection_and_empty_state() {
  var keyboard=findChild(screen,"keyboardUsage"),key=findChild(screen,"keyboard-key-E")
  verify(keyboard!==null);verify(key!==null)
  verify(keyboard.y<findChild(screen,"activityTrend").mapToItem(keyboard.parent,0,0).y)
  compare(key.entry.count,state.keyCounts.E)
  mouseClick(key,key.width/2,key.height/2)
  compare(keyboard.selectedKey,"E")
  keyboard.hoveredKey="T";compare(keyboard.inspected.key,"T")
  keyboard.hoveredKey="";compare(keyboard.inspected.key,"E")
  var old=state.keyCounts;state.keyCounts={}
  compare(key.intensity,0);compare(keyboard.inspected.count,0)
  state.keyCounts=old;keyboard.selectedKey=""
 }
 function test_letters_and_entropy() {
  var mix=Data.letters({A:10,B:10,SPACE:1000,ENTER:90});compare(mix.total,20);compare(mix.entries[0].key,"A");compare(mix.entropy,1)
  var uniform={};for(var i=0;i<26;i++)uniform[String.fromCharCode(65+i)]=100
  mix=Data.letters(uniform);compare(mix.slices.length,6);compare(mix.slices.reduce(function(n,s){return n+s.count},0),2600);verify(Math.abs(mix.entropy-4.700439718)<.00001)
  compare(Data.letters({}).entropy,0)
 }
 function test_streaks_and_next_milestone() {
  compare(Data.currentStreak({"2026-11-27":1,"2026-11-28":1},"2026-11-29"),2)
  compare(Data.currentStreak({"2026-11-26":1},"2026-11-29"),0)
  var ms=Data.milestones(90,1000,90,1),next=Data.nextMilestone(ms)
  compare(next.name,"First 100");compare(next.progress,.9)
  compare(Data.nextMilestone(Data.milestones(2000000,2000000,20000,200)),null)
 }
 function test_period_navigation_and_calendar_click() {
  screen.changePeriod("month");compare(screen.summary.points.length,30)
  screen.movePeriod(-1);compare(screen.anchor,"2026-10-01");compare(screen.summary.points.length,31)
  screen.chooseDay("2025-06-13");compare(screen.period,"month");compare(screen.anchor,"2025-06-13");compare(screen.selectedDay,"2025-06-13")
 }
 function test_selection_and_hover_survive_updates_safely() {
  var donut=findChild(screen,"letterDonut"),trend=findChild(screen,"activityTrend")
  donut.selectedKey="E";screen.period="month";trend.hoverIndex=27
  screen.period="week";compare(trend.hoverIndex,-1)
  var counts=Object.assign({},state.keyCounts);counts.E+=1;state.keyCounts=counts
  compare(donut.selectedKey,"E");compare(donut.selected,0)
 }
 function test_render_overview() {
  wait(300);compare(screen.summary.points.length,7);verify(findChild(screen,"activityTrend").width>400)
  grabImage(test).save("/tmp/omavibes-overview.png")
  var scroll=findChild(screen,"activityScroll");scroll.contentY=scroll.contentHeight-scroll.height;wait(120)
  grabImage(test).save("/tmp/omavibes-calendar.png")
 }
 function test_render_letter_lab() {
  screen.section="letters";wait(280)
  var donut=findChild(screen,"letterDonut");compare(screen.letterData.total,212227)
  donut.selectedKey="E";compare(donut.inspected,0)
  grabImage(test).save("/tmp/omavibes-letter-lab.png")
  var scroll=findChild(screen,"activityScroll");scroll.contentY=450;wait(100)
  grabImage(test).save("/tmp/omavibes-rank-curve.png")
 }
 function test_render_profile() {
  screen.view="profile";wait(280);verify(screen.nextMilestone!==null)
  grabImage(test).save("/tmp/omavibes-profile.png")
 }
 function test_small_screen_and_empty_state() {
  var old=state.keyCounts;state.keyCounts={};test.width=364;test.height=504;screen.section="letters";wait(100)
  compare(screen.letterData.total,0);compare(screen.width,340);compare(screen.height,480);verify(findChild(screen,"activityScroll").contentHeight>0)
  grabImage(test).save("/tmp/omavibes-empty.png")
  state.keyCounts=old
 }
}
'''
qml=qml.replace('__HELPERS__',helpers).replace('__TIERS__',tiers).replace('__PALETTE__','"# Year of the Horse: jade palette\\nmode = \\"dark\\"\\n\\naccent = \\"#8bcbb1\\"\\nselection = \\"#2b5147\\"\\nmuted = \\"#64887b\\"\\n\\nbackground = \\"#142620\\"\\ndark_background = \\"#0f1e19\\"\\ndarker_background = \\"#0a1713\\"\\nlighter_background = \\"#203b31\\"\\n\\nforeground = \\"#dfede5\\"\\ndark_foreground = \\"#91ad9f\\"\\nlight_foreground = \\"#bed6c9\\"\\nbright_foreground = \\"#f0faf4\\"\\n\\nred = \\"#d88d91\\"\\nyellow = \\"#c5cc91\\"\\norange = \\"#d2ab8d\\"\\ngreen = \\"#8bcbb1\\"\\ncyan = \\"#86c7c5\\"\\nblue = \\"#96b7d0\\"\\nmagenta = \\"#b7a1c8\\"\\nbrown = \\"#7e8970\\"\\n\\nbright_red = \\"#e6a6aa\\"\\nbright_yellow = \\"#dce1ac\\"\\nbright_green = \\"#a7dfc5\\"\\nbright_cyan = \\"#a2dcda\\"\\nbright_blue = \\"#b0cde3\\"\\nbright_magenta = \\"#cfbce0\\"\\n"' )
with tempfile.TemporaryDirectory(prefix='omavibes-dashboard-') as directory:
 tmp=Path(directory);commons=tmp/'qs/Commons';commons.mkdir(parents=True)
 (commons/'qmldir').write_text('module qs.Commons\nsingleton Color 1.0 Color.qml\nsingleton Style 1.0 Style.qml\n')
 (commons/'Color.qml').write_text('''pragma Singleton
import QtQuick
QtObject { property color accent: "#9dbaeb";property color background:"#151923";property color urgent:"#e08080";property color foreground:"#e3e8ef";property color muted:"#909cad";property var popups:({text:"#e3e8ef",background:"#151923",border:"#343c4b"}) }
''')
 (commons/'Style.qml').write_text('''pragma Singleton
import QtQuick
QtObject { property var font:({family:"DejaVu Sans"});function duration(ms){return ms} }
''')
 for name in ['AnalyticsView.qml','AnalyticsData.js','GuideData.js','VolumeBlocks.qml','VolumePalette.js','ThemeGradient.qml','ThemeIcon.qml']:shutil.copy(ROOT/name,tmp/name)
 # Use the fixture namespace explicitly; Quickshell's qs URI is virtual in the live shell.
 for component in ['AnalyticsView.qml','VolumeBlocks.qml']:
  view=tmp/component
  view.write_text(view.read_text().replace('import qs.Commons as Theme','import "qs/Commons" as Theme'))
 (tmp/'tst_dashboard.qml').write_text(qml)
 env=dict(os.environ,QT_QPA_PLATFORM='offscreen',QT_QPA_PLATFORMTHEME='',QT_QUICK_CONTROLS_STYLE='Basic')
 result=subprocess.run(['/usr/lib/qt6/bin/qmltestrunner','-import',str(tmp),'-input',str(tmp/'tst_dashboard.qml'),'-o','-,txt'],env=env,text=True,capture_output=True)
 (Path('/tmp')/'omavibes-dashboard-test.log').write_text(result.stdout+result.stderr)
 lines=result.stdout.splitlines();warnings=list(dict.fromkeys(l for l in lines if l.startswith('QWARN')))
 print('\n'.join(l for l in lines if not l.startswith('QWARN')))
 print('Unique warnings:',len(warnings));print('\n'.join(warnings[:12]));print(result.stderr)
 if result.returncode or re.search('ReferenceError|TypeError|Unable to assign|Binding loop',result.stdout+result.stderr):raise SystemExit(result.returncode or 1)
