#!/usr/bin/env python3
"""Exercise production playback state transitions and search focus in Qt."""
import os
from pathlib import Path
import re
import subprocess
import tempfile
root=Path(__file__).resolve().parent.parent
source=(root/'OmaVibesState.qml').read_text()
functions={m.group(1):m.group(0) for m in re.finditer(r'    function (\w+)\([^)]*\) \{.*?^    \}',source,re.S|re.M)}
methods='\n'.join(functions[k] for k in ['togglePack','play','startSound','stop','setVolume','volumeFor','randomPack','setAppearance'])
proc=source[source.index('    property Process launchProc:'):source.index('    property Process keyboardDeviceProc:')]
ready=re.search(r'onRead: function\(line\) \{(.*?)\n            \}',proc,re.S).group(1)
exited=re.search(r'onExited: function\(exitCode\) \{(.*?)\n        \}',proc,re.S).group(1)
panel=(root/'Panel.qml').read_text()
activation='\n'.join(re.search(r'    function '+name+r'\([^)]*\) \{.*?^    \}',panel,re.S|re.M).group(0) for name in ['activatePack','syncPlaybackFocus','showView','stopPlayback','open','updateCompactHeight'])
qml='''import QtQuick
import QtTest
import "TestCommons" as Commons
TestCase {
 id: root
 name: "PlaybackUI"
 when: windowShown
 width: 400; height: 200
 property var omaState: state
 property int highlightedIndex: 0
 property string activeView: "sounds"
 property real compactHeight: 510
 property QtObject content: QtObject { property real implicitHeight: 500 }
 property QtObject controller: QtObject { function show() {} }
 Item { id: keyCatcher; width: 50; height: 50 }
 TextInput { id: searchField; y: 60; width: 200; height: 30 }
 __ACTIVATION__
 QtObject {
  id: state
  property var packs: [{name:"A",folder:"a"},{name:"B",folder:"b"}]
  property string pluginBin: "/tmp/wayvibes"
  property string pluginPacksDir: "/tmp/packs/"
  property string userPacksDir: "/tmp/user/"
  property string stateFile: "/tmp/state.json"
  property string inputDevicePath: "/tmp/keyboard"
  property bool inputDeviceLoaded: true
  property bool trackingModePreferenceLoaded: true
  property string requestedPack: ""
  property string currentPack: ""
  property bool isPlaying: false
  property bool soundBusy: false
  property bool restartSound: false
  property bool analyticsBusy: false
  property string trackingMode: "onlyWhenSound"
  property string playbackError: ""
  property string playbackWarning: ""
  property string runtimeError: ""
  property int defaultVolume: 3
  property bool randomFromFavorites: false
  property var favoritePacks: []
  property var packVolumes: ({})
  property int saves: 0
  property QtObject launchProc: QtObject { property bool running: false; property var command: [] }
  property QtObject soundStartupTimer: QtObject { function restart() {} function stop() {} }
  property string appearance: "gradient"
  function save() { saves++ }
  function startAnalyticsProcess() {}
 __METHODS__
  function ready(line) { __READY__ }
  function exited(exitCode) { __EXITED__ }
 }
 function init() {
  state.requestedPack="";state.currentPack="";state.isPlaying=false
  state.soundBusy=false;state.restartSound=false;state.analyticsBusy=false
  state.inputDeviceLoaded=true;state.inputDevicePath="/tmp/keyboard";state.playbackError=""
  state.runtimeError="";state.packVolumes={};state.saves=0
  state.launchProc.running=false;state.launchProc.command=[]
  root.activeView="sounds";searchField.text="";keyCatcher.forceActiveFocus()
 }
 function test_compact_frame_tracks_home_only() {
  root.activeView="sounds";root.content.implicitHeight=500;root.updateCompactHeight();compare(root.compactHeight,504)
  root.activeView="profile";root.content.implicitHeight=800;root.updateCompactHeight();compare(root.compactHeight,504)
 }
 function test_ready_then_toggle_off() {
  state.togglePack("A");compare(state.isPlaying,false);verify(state.soundBusy)
  verify(state.launchProc.command.indexOf("--background")<0)
  state.ready("OMAVIBES_READY");verify(state.isPlaying);compare(state.currentPack,"A")
  state.togglePack("A");verify(!state.launchProc.running);compare(state.requestedPack,"")
  state.exited(0);state.ready("OMAVIBES_READY");verify(!state.isPlaying)
 }
 function test_fast_selection_and_cancel() {
  state.play("A");state.play("B");verify(state.restartSound)
  state.ready("OMAVIBES_READY");verify(!state.isPlaying)
  state.exited(0);compare(state.launchProc.command[1],"/tmp/packs/b")
  state.stop();state.exited(0);verify(!state.launchProc.running);compare(state.requestedPack,"")
 }
 function test_appearance_preference() {
  state.appearance="gradient"
  var before=state.saves
  state.setAppearance("classic");compare(state.appearance,"classic");compare(state.saves,before+1)
  state.setAppearance("invalid");compare(state.appearance,"classic");compare(state.saves,before+1)
  state.setAppearance("gradient");compare(state.appearance,"gradient");compare(state.saves,before+2)
 }
 function test_live_volume_does_not_restart() {
  state.play("A");state.ready("OMAVIBES_READY")
  const cmd=state.launchProc.command
  state.setVolume(9);compare(state.packVolumes.A,9);verify(state.isPlaying)
  verify(state.launchProc.running);verify(!state.restartSound);compare(state.launchProc.command,cmd)
 }
 function test_error_and_missing_keyboard() {
  state.inputDevicePath="";state.play("A");verify(state.playbackError.length>0);verify(!state.isPlaying)
  state.inputDevicePath="/tmp/keyboard";state.play("A");state.runtimeError="Device disconnected";state.exited(1)
  compare(state.playbackError,"Device disconnected");verify(!state.isPlaying)
 }
 function test_open_always_focuses_search() {
  state.play("A");state.ready("OMAVIBES_READY")
  root.open();tryCompare(searchField,"activeFocus",true)
  keyClick(Qt.Key_X);compare(searchField.text,"x")
 }
 function test_deselect_restores_search_and_stops_playback() {
  root.activatePack("A");state.ready("OMAVIBES_READY")
  root.activatePack("A");verify(searchField.activeFocus)
  compare(state.requestedPack,"");verify(!state.isPlaying);verify(!state.launchProc.running)
  keyClick(Qt.Key_X);compare(searchField.text,"x")
 }
 function test_side_actions_and_return_focus() {
  state.randomPack();root.syncPlaybackFocus();verify(keyCatcher.activeFocus)
  state.ready("OMAVIBES_READY")
  root.showView("profile");verify(keyCatcher.activeFocus)
  root.showView("sounds");verify(keyCatcher.activeFocus)
  root.stopPlayback();verify(searchField.activeFocus);verify(!state.launchProc.running)
  root.showView("settings");verify(keyCatcher.activeFocus)
  root.showView("sounds");verify(searchField.activeFocus)
 }
 function test_typing_after_select_does_not_edit_search() {
  searchField.forceActiveFocus();verify(searchField.activeFocus)
  searchField.text="filter"
  root.activatePack("A");verify(keyCatcher.activeFocus)
  keyClick(Qt.Key_X);compare(searchField.text,"filter")
  searchField.forceActiveFocus();keyClick(Qt.Key_X);compare(searchField.text,"filterx")
 }
}
'''
for key,value in [('ACTIVATION',activation),('METHODS',methods),('READY',ready),('EXITED',exited)]:qml=qml.replace('__'+key+'__',value)
with tempfile.TemporaryDirectory(prefix='omavibes-ui-') as directory:
 p=Path(directory)/'tst_playback.qml';p.write_text(qml)
 tc=Path(directory)/'TestCommons';tc.mkdir()
 (tc/'qmldir').write_text('singleton Style 1.0 Style.qml\n')
 (tc/'Style.qml').write_text('pragma Singleton\nimport QtQuick\nQtObject { function space(value) { return value } }\n')
 env=dict(os.environ,QT_QPA_PLATFORM='offscreen',QT_QUICK_CONTROLS_STYLE='Basic',QT_QPA_PLATFORMTHEME='')
 subprocess.run(['/usr/lib/qt6/bin/qmltestrunner','-input',str(p),'-o','-,txt'],env=env,check=True)
