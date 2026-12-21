import QtQuick
import Quickshell
import Quickshell.Io
import "."

Item {
  id: root

  property bool loaded: false
  readonly property var panel: panelLoader.item
  readonly property string settingsPath: Quickshell.env("HOME") + "/.config/omarchy/qnowledge-settings.json"

  QtObject {
    id: serviceState
    property bool gDictCalcOpen: false
    property bool forceCardsLeft: false
    property bool forceCardsRight: true
    property bool cardOnRight: true
    property bool spreadCardsMode: false
    property bool open: false
    property bool appSwitcherHovered: false
    property string raisedCardModule: "gdictcalc"
    property string activeWindowId: ""
    property string activeCompositor: ""
    property string localWeatherLocation: "Jakarta"
    property var workspaces: []
    property var _spreadTargets: ({})
    function openUrlAndFocusBrowser(url) { Quickshell.execDetached(["xdg-open", String(url)]) }
    function raiseCardModule(name) { raisedCardModule = name }
    function registerCardPlacement(name, callback) {}
    function unregisterCardPlacement(name) {}
    function savePlacement() { root.saveSettings() }
    function setLocalWeatherLocation(location) {
      var trimmed = String(location || "").trim()
      if (!trimmed) return false
      localWeatherLocation = trimmed
      root.saveSettings()
      return true
    }
  }

  QtObject {
    id: sessionState
    property string gDictCalcSavedExpression: ""
  }

  function restoreSettings(raw) {
    try {
      const saved = JSON.parse(String(raw || "{}"))
      if (saved && typeof saved.cardOnRight === "boolean") {
        serviceState.cardOnRight = saved.cardOnRight
        serviceState.forceCardsRight = saved.cardOnRight
        serviceState.forceCardsLeft = !saved.cardOnRight
      }
      if (saved && typeof saved.localWeatherLocation === "string" && saved.localWeatherLocation.trim().length > 0) {
        serviceState.localWeatherLocation = saved.localWeatherLocation.trim()
      }
    } catch (error) {
      console.warn("Qnowledge could not read settings:", error)
    }
  }

  function saveSettings() {
    settingsFile.setText(JSON.stringify({
      cardOnRight: serviceState.cardOnRight,
      localWeatherLocation: serviceState.localWeatherLocation
    }, null, 2) + "\n")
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

  function open() {
    if (panel) panel.open()
    else loaded = true
  }

  function close() {
    if (panel) panel.close()
    else loaded = false
  }

  function toggle() {
    if (panel) panel.toggle()
    else loaded = true
  }

  function openOtherSide() {
    if (panel && panel.opened) panel.toggleSide()
    else open()
  }

  function toggleSide() {
    if (panel) panel.toggleSide()
    else {
      serviceState.cardOnRight = !serviceState.cardOnRight
      serviceState.forceCardsRight = serviceState.cardOnRight
      serviceState.forceCardsLeft = !serviceState.cardOnRight
      saveSettings()
    }
  }

  function openOtherSide() {
    if (panel && (panel.opened || panel.openPending)) {
      panel.toggleSide()
      panel.focusSearchBox()
      return
    }

    serviceState.cardOnRight = !serviceState.cardOnRight
    serviceState.forceCardsRight = serviceState.cardOnRight
    serviceState.forceCardsLeft = !serviceState.cardOnRight
    saveSettings()
    open()
  }

  Loader {
    id: panelLoader
    active: root.loaded
    sourceComponent: Component {
      Qnowledge {
        service: serviceState
        sessionService: sessionState
        onOpenedChanged: if (!opened && !openPending && !closing) root.loaded = false
      }
    }
    onLoaded: item.open()
  }

  IpcHandler {
    target: "io.github.zmata535-dev.qnowledge"
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): string {
      root.toggle()
      return root.panel && (root.panel.opened || root.panel.openPending) ? "open" : "closed"
    }
    function toggleSide(): void { root.toggleSide() }
    function openOtherSide(): void { root.openOtherSide() }
  }
}
