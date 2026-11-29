import QtQuick
import QtQuick.Controls
import qs.Commons as Theme
import "VolumePalette.js" as Palette

Item {
    id: control
    property int level: 0
    property bool available: false
    property bool colorful: true
    property string paletteText: ""
    property string uiFont: Theme.Style.font.family
    signal levelRequested(int value)
    readonly property var colors: Palette.palette(paletteText,[Theme.Color.background,Theme.Color.muted,Theme.Color.accent,Theme.Color.urgent,Theme.Color.foreground])
    readonly property real segmentWidth: width / 10
    readonly property real activeWidth: available ? width * Math.max(0,Math.min(10,level)) / 10 : 0
    readonly property var themeAccents: Palette.accents(paletteText,[Theme.Color.accent,Theme.Color.urgent,Theme.Color.foreground,Theme.Color.muted])
    readonly property var gradientColors: [themeAccents[0],themeAccents[1],themeAccents[2]]
    function stopColor(index) { return colorful ? gradientColors[index] : Theme.Color.accent }
    property int hovered: -1
    implicitHeight: 32
    height: implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: "Volume"
    Accessible.description: available?"Volume "+level+" of 10. Use left and right arrows to adjust.":"Select a soundpack to adjust volume."

    function levelAt(position) { return Math.max(1,Math.min(10,Math.floor(position/Math.max(1,segmentWidth))+1)) }
    function choose(value) { if(available) levelRequested(Math.max(1,Math.min(10,value))) }
    Keys.onPressed: function(event) {
        if (!available) { event.accepted=false; return }
        if (event.key===Qt.Key_Left || event.key===Qt.Key_Down) choose(level-1)
        else if(event.key===Qt.Key_Right || event.key===Qt.Key_Up) choose(level+1)
        else if(event.key===Qt.Key_Home) choose(1)
        else if(event.key===Qt.Key_End) choose(10)
        else {event.accepted=false;return}
        event.accepted=true
    }

    Rectangle {
        id: track
        objectName: "volume-track"
        width: parent.width
        height: 6
        anchors.verticalCenter: parent.verticalCenter
        radius: 0
        color: Theme.Color.muted
        opacity: control.available ? 0.35 : 0.18
    }
    Item {
        objectName: "volume-fill"
        x: track.x
        y: track.y
        width: control.activeWidth
        height: track.height
        clip: true
        Rectangle {
            // Keep the gradient fixed across the full track; reveal it with volume.
            width: control.width
            height: parent.height
            radius: 0
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: control.stopColor(0) }
                GradientStop { position: 0.5; color: control.stopColor(1) }
                GradientStop { position: 1; color: control.stopColor(2) }
            }
        }
    }
    Rectangle {
        objectName: "volume-thumb"
        width: 8
        height: 16
        x: Math.max(0,Math.min(control.width-width,control.activeWidth-width/2))
        anchors.verticalCenter: track.verticalCenter
        radius: 0
        color: Theme.Color.foreground
        opacity: control.available && (pointer.containsMouse || pointer.pressed || control.activeFocus) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.Style.duration(100); easing.type: Easing.OutCubic } }
    }
    MouseArea {
        id: pointer
        anchors.fill:parent
        hoverEnabled:true
        cursorShape:control.available?Qt.PointingHandCursor:Qt.ArrowCursor
        onEntered:control.hovered=control.levelAt(mouseX)-1
        onPositionChanged:function(mouse){control.hovered=control.levelAt(mouse.x)-1;if(pressed)control.choose(control.hovered+1)}
        onExited:control.hovered=-1
        onPressed:function(mouse){control.forceActiveFocus();control.choose(control.levelAt(mouse.x))}
        onWheel:function(wheel){if(!control.available)return;var delta=wheel.angleDelta.y||wheel.angleDelta.x;if(delta){control.choose(control.level+(delta>0?1:-1));wheel.accepted=true}}
    }
    ToolTip {
        id: volumeTip
        visible:pointer.containsMouse
        delay:250
        text:control.available?(pointer.pressed?"Volume "+control.level+" / 10":"Set volume to "+(control.hovered+1)+" / 10"):"Select a soundpack to adjust volume"
        contentItem:Text {text:volumeTip.text;textFormat:Text.PlainText;color:Theme.Color.popups.text;font.family:control.uiFont;font.pixelSize:12}
        background:Rectangle {color:Theme.Color.popups.background;radius:0;border.width:1;border.color:Theme.Color.popups.border}
    }
}
