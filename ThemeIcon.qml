import QtQuick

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
    Canvas {
        id: gradientGlyph
        anchors.fill: parent
        visible: icon.colorful
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            if (!width || !height || !icon.text) return
            var palette = icon.colors && icon.colors.length ? icon.colors : [icon.color]
            var gradient = ctx.createLinearGradient(0, 0, width, 0)
            if (palette.length === 1) {
                gradient.addColorStop(0, palette[0])
                gradient.addColorStop(1, palette[0])
            } else {
                for (var i = 0; i < palette.length; ++i)
                    gradient.addColorStop(i / (palette.length - 1), palette[i])
            }
            var px = Math.max(1, Math.round(glyph.font.pixelSize || 16))
            var family = String(glyph.font.family || "sans-serif").replace(/"/g, "")
            ctx.font = (glyph.font.bold ? "bold " : "") + px + "px " + family
            ctx.fillStyle = gradient
            ctx.textAlign = "center"
            ctx.textBaseline = "middle"
            ctx.fillText(icon.text, width / 2, height / 2)
        }
    }
    onTextChanged: gradientGlyph.requestPaint()
    onColorsChanged: gradientGlyph.requestPaint()
    onColorChanged: gradientGlyph.requestPaint()
    onColorfulChanged: gradientGlyph.requestPaint()
}
