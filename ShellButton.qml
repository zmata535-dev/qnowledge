import QtQuick
import QtQuick.Controls
import qs.Commons

Button {
  id: root

  font.family: "JetBrainsMono Nerd Font Mono"
  font.weight: Font.Light
  property bool selected: false
  property bool accent: false
  property bool danger: false
  property bool darkBorder: false
  readonly property bool isHighlighted: accent || selected
  readonly property bool isPressedOrHovered: hovered || down

  implicitHeight: 30
  font.pixelSize: 12

  HoverHandler {
    cursorShape: Qt.PointingHandCursor
  }

  background: Rectangle {
    radius: 6
    color: !root.enabled ? Util.alpha(Color.menu.text, 0.02)
      : (root.danger && root.isPressedOrHovered ? Util.alpha(Color.urgent, 0.25)
      : (root.down ? Style.pressedFillFor(Color.menu.text, Color.accent, Color.urgent)
      : (root.hovered ? Style.hoverFillFor(Color.menu.text, Color.accent, Color.urgent)
      : (root.isHighlighted ? Style.selectedFillFor(Color.menu.text, Color.accent, Color.urgent)
      : Style.normalFillFor(Color.menu.text, Color.accent, Color.urgent)))))
    border.width: 1
    border.color: !root.enabled ? Util.alpha(Color.menu.text, 0.15)
      : (root.darkBorder ? Util.alpha(Color.menu.text, 0.15)
      : ((root.isPressedOrHovered || root.activeFocus) ? (root.danger ? Color.urgent : Color.accent)
      : (root.isHighlighted ? Color.accent : Style.normalBorderFor(Color.menu.text, Color.accent, Color.urgent))))
  }

  contentItem: Text {
    text: root.text
    color: !root.enabled ? Util.alpha(Color.menu.text, 0.4)
      : (root.danger && root.isPressedOrHovered ? Color.urgent
      : ((root.isHighlighted || root.hovered) ? Color.accent : Color.menu.text))
    font: root.font
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
  }
}
