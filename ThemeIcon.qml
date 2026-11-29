import QtQuick
import Qt5Compat.GraphicalEffects

Item {
    id: icon
    property string text: ""
    property alias font: glyph.font
    property color color: "white"
    property var colors: [color]
    property bool colorful: false
    implicitWidth: glyph.implicitWidth
    implicitHeight: glyph.implicitHeight
    Text {
        id: glyph
        anchors.fill: parent
        text: icon.text
        textFormat: Text.PlainText
        color: icon.color
        visible: !icon.colorful
    }
    Rectangle {
        id: paint
        anchors.fill: parent
        visible: false
        gradient: ThemeGradient { colors: icon.colors; accent: icon.color }
    }
    OpacityMask {
        anchors.fill: parent
        visible: icon.colorful
        source: paint
        maskSource: glyph
    }
}
