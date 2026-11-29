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
methods='\n'.join(functions[k] for k in ['togglePack','play','startSound','stop','setVolume','volumeFor'])
proc=source[source.index('    property Process launchProc:'):source.index('    property Process keyboardDeviceProc:')]
ready=re.search(r'onRead: function\(line\) \{(.*?)\n            \}',proc,re.S).group(1)
exited=re.search(r'onExited: function\(exitCode\) \{(.*?)\n        \}',proc,re.S).group(1)
activation=re.search(r'    function activatePack\(name\) \{.*?^    \}',(root/'Panel.qml').read_text(),re.S|re.M).group(0)
qml='''import QtQuick
import QtTest
TestCase {
 id: root
 name: "PlaybackUI"
 when: windowShown
 width: 400; height: 200
 property var omaState: state
 property int highlightedIndex: 0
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
  property var packVolumes: ({})
  property int saves: 0
  property QtObject launchProc: QtObject { property bool running: false; property var command: [] }
  property QtObject soundStartupTimer: QtObject { function restart() {} function stop() {} }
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
  searchField.text="";keyCatcher.forceActiveFocus()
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
 env=dict(os.environ,QT_QPA_PLATFORM='offscreen',QT_QUICK_CONTROLS_STYLE='Basic',QT_QPA_PLATFORMTHEME='')
 subprocess.run(['/usr/lib/qt6/bin/qmltestrunner','-input',str(p),'-o','-,txt'],env=env,check=True)
