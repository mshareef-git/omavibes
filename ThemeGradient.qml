import QtQuick

Gradient {
    property var colors: ["#808080"]
    property bool colorful: true
    property color accent: "#808080"
    orientation: Gradient.Horizontal
    GradientStop { position: 0; color: colorful ? colors[0] : accent }
    GradientStop { position: 0.333; color: colorful ? colors[Math.floor((colors.length-1)/3)] : accent }
    GradientStop { position: 0.667; color: colorful ? colors[Math.floor((colors.length-1)*2/3)] : accent }
    GradientStop { position: 1; color: colorful ? colors[colors.length-1] : accent }
}
