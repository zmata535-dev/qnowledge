import QtQuick
import QtQuick.Controls
import qs.Commons

ToolTip {
  id: root

  delay: 450
  timeout: 12000
  padding: 6

  background: Rectangle {
    color: Color.tooltip.background
    border.width: 1
    border.color: Color.tooltip.border
    radius: 6
  }

  contentItem: Text {
    text: root.text
    color: Color.tooltip.text
    font.family: "JetBrainsMono Nerd Font Mono"
    font.weight: Font.Light
    font.pixelSize: 11
    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
  }
}
