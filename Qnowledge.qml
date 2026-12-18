import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui

Item {
  id: root

  property bool opened: false
  property bool openPending: false
  property bool cardFocused: false
  property bool closing: false
  property bool cardOnRight: true
  property var targetScreen: null
  property real cardX: 0
  property real openTargetX: 0
  property real exitX: 0
  readonly property int cornerRadius: 8
  readonly property string settingsPath: Quickshell.env("HOME") + "/.config/omarchy/qnowledge-settings.json"

  width: targetScreen ? targetScreen.width : 0
  height: targetScreen ? targetScreen.height : 0

  function restoreSettings(raw) {
    try {
      const saved = JSON.parse(String(raw || "{}"))
      if (saved && typeof saved.cardOnRight === "boolean")
        cardOnRight = saved.cardOnRight
    } catch (error) {
      console.warn("Qnowledge could not read settings:", error)
    }
  }

  function saveSettings() {
    settingsFile.setText(JSON.stringify({
      cardOnRight: cardOnRight
    }, null, 2) + "\n")
  }

  function focusedScreen() {
    var monitor = Hyprland.focusedMonitor
    var name = monitor ? String(monitor.name || "") : ""
    for (let i = 0; i < Quickshell.screens.length; i++)
      if (Quickshell.screens[i].name === name) return Quickshell.screens[i]
    return Quickshell.screens.length ? Quickshell.screens[0] : null
  }

  function screenAtPointer(rawPosition) {
    var match = String(rawPosition || "").match(/(-?\d+)\s*,\s*(-?\d+)/)
    if (!match) return null
    var x = Number(match[1])
    var y = Number(match[2])
    for (let i = 0; i < Quickshell.screens.length; i++) {
      const screen = Quickshell.screens[i]
      if (x >= screen.x && x < screen.x + screen.width
          && y >= screen.y && y < screen.y + screen.height) return screen
    }
    return null
  }

  function targetSideX() {
    return cardOnRight ? Math.max(0, root.width - panelCard.width - 2) : 2
  }

  function open() {
    cardFocused = false
    if (closing) {
      slideOut.stop()
      closing = false
    }
    openPending = true
    pointerPositionProcess.running = true
  }

  function toggle() {
    if (closing) open()
    else if (opened || openPending) close()
    else open()
  }

  function toggleSide() {
    cardOnRight = !cardOnRight
    saveSettings()
    animateIntoSavedSide()
  }

  function close() {
    openPending = false
    cardFocused = false
    if (!opened || closing) return
    closing = true
    exitX = cardOnRight ? root.width + 12 : -panelCard.width - 12
    slideOut.to = exitX
    slideOut.start()
  }

  function animateIntoSavedSide() {
    Qt.callLater(function() {
      if (!root.opened || !root.targetScreen || root.closing || root.width <= 0 || panelCard.width <= 0) return
      root.openTargetX = root.targetSideX()
      root.cardX = root.cardOnRight ? root.width + 12 : -panelCard.width - 12
      slideIn.to = root.openTargetX
      slideIn.restart()
    })
  }

  FileView {
    id: settingsFile
    path: root.settingsPath
    watchChanges: false
    printErrors: false
    blockLoading: true
    onLoaded: root.restoreSettings(text())
    onLoadFailed: {}
    onSaveFailed: function(error) { console.warn("Qnowledge could not save settings:", error) }
  }

  Process {
    id: pointerPositionProcess
    command: ["hyprctl", "cursorpos"]
    running: false
    stdout: StdioCollector { id: pointerPositionOutput }
    onExited: function(exitCode) {
      if (!root.openPending) return
      root.openPending = false
      root.targetScreen = exitCode === 0
          ? root.screenAtPointer(pointerPositionOutput.text) : null
      if (!root.targetScreen) root.targetScreen = root.focusedScreen()
      root.opened = !!root.targetScreen
      if (root.opened) {
        root.cardFocused = true
        root.animateIntoSavedSide()
      }
    }
  }

  Shortcut {
    sequence: "Escape"
    context: Qt.ApplicationShortcut
    enabled: root.opened
    onActivated: root.close()
  }

  NumberAnimation {
    id: slideIn
    target: root
    property: "cardX"
    to: root.openTargetX
    duration: 300
    easing.type: Easing.OutCubic
  }

  NumberAnimation {
    id: slideOut
    target: root
    property: "cardX"
    from: root.cardX
    to: root.exitX
    duration: 240
    easing.type: Easing.InCubic
    onFinished: {
      root.closing = false
      root.opened = false
      root.targetScreen = null
    }
  }

  onWidthChanged: {
    if (opened && targetScreen && !closing && !slideIn.running) {
      openTargetX = targetSideX()
      cardX = openTargetX
    }
  }

  PanelWindow {
    id: panel
    screen: root.targetScreen
    visible: root.opened && !!root.targetScreen
    onVisibleChanged: if (!visible) root.cardFocused = false
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "zm.qnowledge"
    WlrLayershell.keyboardFocus: root.cardFocused ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region { Region { item: panelCard } }

    Ui.BorderSurface {
      id: panelCard
      width: Math.min(340, root.width)
      height: Math.min(420, Math.max(0, root.height - 32))
      x: root.cardX
      y: Math.max(16, Math.round((root.height - panelCard.height) / 2))
      radius: Style.cornerRadius
      opacity: 0.92
      color: Commons.Color.menu.background
      borderSpec: Border.surfaceSpec("menu", "border", Commons.Color.menu.border, Style.normalBorderWidth)

      TapHandler {
        acceptedButtons: Qt.LeftButton
        grabPermissions: PointerHandler.CanTakeOverFromAnything
        onPressedChanged: if (pressed) root.cardFocused = true
      }

      HoverHandler {
        onHoveredChanged: if (!hovered) root.cardFocused = false
      }

      Keys.onEscapePressed: root.close()

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.space(14)
        spacing: Style.space(10)

        RowLayout {
          Layout.fillWidth: true
          Layout.preferredHeight: Style.space(30)
          spacing: Style.space(8)

          Item {
            Layout.preferredWidth: Style.space(18)
            Layout.preferredHeight: Style.space(18)

            Image {
              id: headerIcon
              anchors.fill: parent
              sourceSize: Qt.size(width, height)
              source: Qt.resolvedUrl("assets/knowledge_line.svg")
              fillMode: Image.PreserveAspectFit
              smooth: true
              visible: false
            }

            MultiEffect {
              anchors.fill: headerIcon
              source: headerIcon
              colorization: 1.0
              colorizationColor: Commons.Color.menu.text
            }
          }

          Text {
            text: "Qnowledge"
            color: Commons.Color.menu.text
            font.family: Style.font.family
            font.pixelSize: Style.font.subtitle
            font.bold: true
          }

          Item { Layout.fillWidth: true }

          ShellButton {
            id: sideButton
            Layout.preferredWidth: 28
            implicitWidth: 28
            implicitHeight: 28
            font.pixelSize: 12
            text: "↹"
            contentItem: Text {
              text: "↹"
              color: sideButton.hovered ? "#abc7ff" : "#dce5f2"
              font: sideButton.font
              horizontalAlignment: Text.AlignHCenter
              verticalAlignment: Text.AlignVCenter
            }
            ShellToolTip {
              parent: sideButton
              visible: sideButton.hovered
              text: root.cardOnRight ? "Move to left side" : "Move to right side"
            }
            onClicked: root.toggleSide()
          }

          ShellButton {
            id: closeButton
            Layout.preferredWidth: 28
            implicitWidth: 28
            implicitHeight: 28
            font.pixelSize: 14
            danger: true
            text: "×"
            contentItem: Text {
              text: "×"
              color: closeButton.hovered ? "#ffb3ba" : "#dce5f2"
              font: closeButton.font
              horizontalAlignment: Text.AlignHCenter
              verticalAlignment: Text.AlignVCenter
            }
            ShellToolTip {
              parent: closeButton
              visible: closeButton.hovered
              text: "Close"
            }
            onClicked: root.close()
          }
        }

        Rectangle {
          Layout.fillWidth: true
          Layout.fillHeight: true
          radius: root.cornerRadius
          color: "#111722"
          border.width: 1
          border.color: "#222936"

          Text {
            anchors.centerIn: parent
            text: "To Know"
            color: "#8b9bb4"
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }
        }
      }
    }
  }
}
