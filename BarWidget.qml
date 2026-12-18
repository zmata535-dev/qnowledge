import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "zm.qnowledge"
  implicitWidth: button.implicitWidth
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
      anchors.centerIn: parent
      width: Style.space(18)
      height: Style.space(18)
      source: Qt.resolvedUrl("assets/knowledge_line.svg")
      fillMode: Image.PreserveAspectFit
      smooth: true
    }
  }
}
