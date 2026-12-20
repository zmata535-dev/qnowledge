import QtQuick
import qs.Commons

Rectangle {
    id: root

    property real cornerRadius: parent && parent.radius !== undefined ? parent.radius : 14
    property string glyph: "✕"
    property int glyphSize: 11
    signal clicked()

    anchors.top: parent ? parent.top : undefined
    anchors.right: parent ? parent.right : undefined
    z: 20

    width: 30
    height: 28
    topLeftRadius: 0
    topRightRadius: cornerRadius
    bottomLeftRadius: 10
    bottomRightRadius: 0

    color: mouse.containsMouse ? Util.alpha(Color.urgent, 0.25) : Style.normalFillFor(Color.menu.text, Color.accent, Color.urgent)
    border.width: 1
    border.color: mouse.containsMouse
        ? Color.urgent
        : (parent && parent.border ? parent.border.color : Color.menu.border)

    Text {
        anchors.centerIn: parent
        text: root.glyph
        color: mouse.containsMouse ? Color.urgent : Util.alpha(Color.menu.text, 0.7)
        font.family: "JetBrainsMono Nerd Font Mono"
        font.weight: Font.Light
        font.pixelSize: root.glyphSize
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
