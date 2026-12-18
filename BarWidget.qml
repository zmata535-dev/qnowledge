import QtQuick
import QtQuick.Effects
import Quickshell
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "zm.qnowledge"
  implicitWidth: Math.max(button.implicitWidth, button.implicitHeight, Style.space(28))
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: ""
    tooltipText: "Qnowledge"
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton)
        Quickshell.execDetached(["omarchy-shell", "zm.qnowledge", "toggle"])
    }

    Image {
      id: iconImage
      anchors.centerIn: parent
      width: Style.space(18)
      height: Style.space(18)
      sourceSize: Qt.size(width, height)
      source: Qt.resolvedUrl("assets/knowledge_line.svg")
      fillMode: Image.PreserveAspectFit
      smooth: true
      visible: false
    }

    MultiEffect {
      anchors.fill: iconImage
      source: iconImage
      colorization: 1.0
      colorizationColor: button.foreground
    }
  }
}
