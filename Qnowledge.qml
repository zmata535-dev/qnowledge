import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import "GDictCalc.js" as Scientific
import "PanelPlacement.js" as PanelPlacement

PanelWindow {
    id: root

    property var service: localService
    property var sessionService: localSessionService
    readonly property bool opened: service.gDictCalcOpen
    readonly property bool openPending: false
    readonly property bool closing: false

    QtObject {
        id: localService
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
        function savePlacement() {}
    }

    QtObject {
        id: localSessionService
        property string gDictCalcSavedExpression: ""
    }

    function open() { service.gDictCalcOpen = true }
    function toggle() { service.gDictCalcOpen = !service.gDictCalcOpen }
    function toggleSide() {
        var currentlyRight = openTargetX + card.width / 2 >= root.width / 2
        service.forceCardsLeft = currentlyRight
        service.forceCardsRight = !currentlyRight
        service.cardOnRight = !currentlyRight
        service.savePlacement()
        repositionForFocusedApp(true, true)
    }

    screen: Quickshell.screens[0]
    visible: service.gDictCalcOpen
    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.layer: service.raisedCardModule === "gdictcalc" ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.namespace: "io.github.zmata535-dev.qnowledge"
    WlrLayershell.keyboardFocus: visible && (focusedInput || comboPopupOpen || calcField.contextMenuOpen)
        ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region { Region { item: card } }
    onComboPopupOpenChanged: {
        if (!comboPopupOpen && !cardHover.hovered)
            releaseKeyboardFocus()
    }
    property real cardX: -500
    property real openTargetX: 12
    property string focusAtOpen: ""
    property bool openingScheduled: false
    property var focusedInput: null
    readonly property real widthScale: 0.84
    readonly property bool comboPopupOpen:
        languageFrom.popup.visible || languageSelect.popup.visible ||
        convertCategory.popup.visible || targetSelect.popup.visible

    function updateOpenTarget() {
        var requestedX = PanelPlacement.oppositeTargetX(
            service, root.screen.x, root.width, card.width, 12, "gdictcalc")
        var margin = Math.min(12, Math.max(0, (root.width - card.width) / 2))
        var maxX = Math.max(margin, root.width - card.width - margin)
        openTargetX = Math.max(margin, Math.min(requestedX, maxX))
    }

    function placeOppositeFocusedWindow() {
        updateOpenTarget()
        cardX = PanelPlacement.entryX(openTargetX, root.width, card.width, root.screen.x, 12)
    }

    function repositionForFocusedApp(force, ignoreSwitcher) {
        Qt.callLater(function() {
            if (!root.visible || (!ignoreSwitcher && PanelPlacement.switcherActive(root.service))) return
            var activeId = String(root.service.activeWindowId || "")
            if (!force && (!activeId || activeId === root.focusAtOpen)) return
            root.focusAtOpen = activeId
            root.updateOpenTarget()
            slideIn.stop()
            moveToOpenSide.restart()
        })
    }

    function openAtOppositeSide() {
        if (!visible || slideIn.running || openingScheduled) return
        openingScheduled = true
        if (dictionaryMode) releaseKeyboardFocus()
        focusAtOpen = String(service.activeWindowId || "")
        Qt.callLater(function() {
            root.openingScheduled = false
            if (!root.visible || card.width <= 0 || root.width <= 0) return
            root.placeOppositeFocusedWindow()
            slideIn.to = root.openTargetX
            slideIn.restart()
        })
    }

    function movePointerToSearchBox() {
        if (!root.visible || !calcField.visible || root.service.activeCompositor !== "hyprland") return
        var point = calcField.mapToGlobal(calcField.width / 2, calcField.height / 2)
        Quickshell.execDetached([
            "hyprctl", "eval",
            "hl.dispatch(hl.dsp.cursor.move({ x = " + Math.round(point.x)
                + ", y = " + Math.round(point.y) + " }))"
        ])
        root.focusSearchBox()
    }

    NumberAnimation {
        id: slideIn
        target: root
        property: "cardX"
        to: root.openTargetX
        duration: 300
        easing.type: Easing.OutCubic
        onFinished: {
            root.focusSearchBox()
            pointerToSearchBoxTimer.restart()
        }
    }

    Timer {
        id: pointerToSearchBoxTimer
        interval: 80
        repeat: false
        onTriggered: root.movePointerToSearchBox()
    }

    NumberAnimation {
        id: moveToOpenSide
        target: root
        property: "cardX"
        to: root.openTargetX
        duration: 300
        easing.type: Easing.OutCubic
    }

    Connections {
        target: root.service
        function onActiveWindowIdChanged() {
            var activeId = String(root.service.activeWindowId || "")
            if (!activeId) return
            root.repositionForFocusedApp(false)
        }
        function onOpenChanged() { if (!root.service.open) root.repositionForFocusedApp(true) }
        function onAppSwitcherHoveredChanged() {
            if (!root.service.appSwitcherHovered) root.repositionForFocusedApp(true)
        }
        function onMoveCardsRightRequested() { root.repositionForFocusedApp(true, true) }
        function onMoveCardsLeftRequested() { root.repositionForFocusedApp(true, true) }
    }

    Shortcut {
        sequence: "Ctrl+T"
        context: Qt.WindowShortcut
        enabled: root.visible && languageFrom.currentText !== languageSelect.currentText
        onActivated: root.openGoogleTranslation()
    }
    Shortcut {
        sequence: "Ctrl+W"
        context: Qt.WindowShortcut
        enabled: root.visible
        onActivated: root.searchWeather()
    }
    Shortcut {
        sequence: "Ctrl+P"
        context: Qt.WindowShortcut
        enabled: root.visible
        onActivated: root.openWebSearch("current price")
    }
    Shortcut {
        sequence: "Ctrl+O"
        context: Qt.WindowShortcut
        enabled: root.visible
        onActivated: root.openWebConversion()
    }
    Shortcut {
        sequence: "Ctrl+S"
        context: Qt.WindowShortcut
        enabled: root.visible
        onActivated: root.openWebSearch()
    }
    Shortcut {
        sequence: "Ctrl+L"
        context: Qt.WindowShortcut
        enabled: root.visible
        onActivated: root.showDetectedColor()
    }
    Shortcut {
        sequence: "Ctrl+D"
        context: Qt.WindowShortcut
        enabled: root.visible
        onActivated: {
            if (root.dictionaryMode) {
                root.dictionaryMode = false
                root.colorResult = false
                root.statusText = ""
                Qt.callLater(function() { calcField.forceActiveFocus() })
            } else {
                root.searchDefinition()
            }
        }
    }

    property bool dictionaryMode: false
    property bool definitionRequested: false
    property bool translationRequested: false
    property string expression: sessionService.gDictCalcSavedExpression
    onExpressionChanged: sessionService.gDictCalcSavedExpression = expression
    property string statusText: ""
    property string lastGoogleUrl: ""
    property string googleResultTitle: ""
    property string googleResultText: ""
    property string dictionaryPhonetic: ""
    property var dictionaryMeanings: []
    property bool definitionSecondLanguageTried: false
    property bool weatherResult: false
    property bool weatherDefaultEditing: false
    property bool colorResult: false
    property string detectedColor: ""
    property var detectedColors: []
    property bool dictionaryApiResult: false
    property string dictionarySourceUrl: ""
    property bool searching: false
    readonly property var universalUnitRegex: /(^|[^A-Za-z])(?:USD|US dollars?|dollars?|EUR|euros?|GBP|pound sterling|JPY|yen|IDR|rupiah|CNY|yuan|RMB|AUD|CAD|CHF|INR|rupees?|square\s*(?:kilometers?|kilometres?|meters?|metres?|centimeters?|centimetres?|millimeters?|millimetres?|miles?|yards?|feet|foot|inches?)|sq\.?\s*(?:km|m|cm|mm|mi|yd|ft|in)|hectares?|acres?|meters?|metres?|kilometers?|kilometres?|miles?|feet|foot|inch|inches|kilograms?|grams?|pounds?|lbs?|ounces?|tons?|tonnes?|bytes?|kilobytes?|megabytes?|gigabytes?|terabytes?|bits?|kilobits?|megabits?|gigabits?|terabits?|[KMG]?B|[KMGT]?bit|[mk]m?|mi|ft|in|kg|g|oz)(?=$|[^A-Za-z])/i
    readonly property string weatherUrl: "https://wttr.in/" +
        encodeURIComponent(weatherProcess.location).replace(/%20/g, "+")
    readonly property string weatherImageUrl: weatherProcess.imageLocation.length
        ? "https://wttr.in/" + encodeURIComponent(weatherProcess.imageLocation).replace(/%20/g, "+") + ".png?F2"
        : ""
    readonly property string calculationResult: {
        var result = Scientific.evaluate(expression)
        return result ? result.value : ""
    }
    readonly property var languageCodes: ({
        "Bahasa Indonesia": "id", "English": "en", "Spanish": "es",
        "French": "fr", "German": "de", "Italian": "it", "Portuguese": "pt-BR",
        "Japanese": "ja", "Korean": "ko", "Chinese (Simplified)": "zh-CN",
        "Arabic": "ar", "Russian": "ru", "Hindi": "hi", "Dutch": "nl",
        "Turkish": "tr", "Vietnamese": "vi", "Thai": "th", "Polish": "pl",
        "Swedish": "sv", "Greek": "el", "Hebrew": "he", "Ukrainian": "uk",
        "Bengali": "bn", "Malay": "ms", "Filipino": "tl"
    })
    readonly property var languages: Object.keys(languageCodes)
    function dictionaryLanguageCode(language) {
        return languageCodes[language] || "en"
    }
    function hasUniversalUnit(value) {
        return universalUnitRegex.test(String(value || ""))
    }
    readonly property var targetOptions: {
        switch (convertCategory.currentIndex) {
        case 1: return ["meters", "kilometers", "miles", "feet", "inches"]
        case 2: return ["kilograms", "grams", "pounds", "ounces", "tons"]
        case 3: return ["bytes", "kilobytes", "megabytes", "gigabytes", "terabytes", "bits", "kilobits", "megabits", "gigabits", "terabits"]
        case 4: return ["square meters", "square kilometers", "square centimeters", "square millimeters", "hectares", "acres", "square miles", "square yards", "square feet", "square inches"]
        case 5: return []
        default: return ["USD", "EUR", "JPY", "GBP", "CNY", "AUD", "CAD", "CHF", "INR", "IDR"]
        }
    }

    Process {
        id: weatherProcess
        property string location: ""
        property string imageLocation: ""
        property bool localLookup: false
        command: ["curl", "--fail", "--silent", "--show-error", "--max-time", "15",
            root.weatherUrl + "?format=j1"]
        running: false
        stdout: StdioCollector { id: weatherOutput }
        stderr: StdioCollector { id: weatherError }

        onExited: function(exitCode, exitStatus) {
            root.searching = false
            if (exitCode !== 0) {
                root.statusText = "Weather service request failed."
                root.googleResultText = weatherError.text.trim() || "Check your network connection and try again."
                return
            }
            var resolvedLocation = location
            var resolvedAreaName = ""
            try {
                var data = JSON.parse(String(weatherOutput.text || "").trim())
                var area = data.nearest_area && data.nearest_area.length ? data.nearest_area[0] : null
                if (area) {
                    resolvedAreaName = area.areaName && area.areaName.length
                        ? String(area.areaName[0].value || "").trim() : ""
                    var locationParts = [area.areaName, area.region, area.country].map(function(value) {
                        return value && value.length ? String(value[0].value || "").trim() : ""
                    }).filter(function(value, index, values) {
                        return value && values.indexOf(value) === index
                    })
                    if (locationParts.length) resolvedLocation = locationParts.join(", ")
                }
            } catch (e) {}
            weatherProcess.imageLocation = location || resolvedAreaName
            root.statusText = ""
            root.googleResultTitle = weatherProcess.localLookup
                ? "Local weather: " + (resolvedLocation || "near you")
                : "Weather report: " + location + " ~ " + resolvedLocation
            root.googleResultText = ""
        }
    }

    Process {
        id: dictionaryProcess
        property string word: ""
        property string languageCode: "en"
        property string resultLanguage: "English"
        command: ["curl", "--fail", "--silent", "--show-error", "--max-time", "12",
            "https://api.dictionaryapi.dev/api/v2/entries/" + languageCode + "/" + encodeURIComponent(word)]
        running: false
        stdout: StdioCollector { id: dictionaryOutput }
        stderr: StdioCollector { id: dictionaryError }

        onExited: function(exitCode, exitStatus) {
            root.searching = false
            if (exitCode !== 0) {
                root.trySecondDefinitionLanguage()
                return
            }
            try {
                var entries = JSON.parse(dictionaryOutput.text.trim())
                var entry = entries && entries.length ? entries[0] : null
                if (!entry || !entry.meanings || !entry.meanings.length) {
                    root.trySecondDefinitionLanguage()
                    return
                }
                var phonetic = String(entry.phonetic || "")
                if (!phonetic && entry.phonetics) {
                    for (var phoneticIndex = 0; phoneticIndex < entry.phonetics.length; phoneticIndex++) {
                        if (entry.phonetics[phoneticIndex].text) {
                            phonetic = String(entry.phonetics[phoneticIndex].text)
                            break
                        }
                    }
                }
                var meanings = []
                for (var meaningIndex = 0; meaningIndex < entry.meanings.length; meaningIndex++) {
                    var sourceMeaning = entry.meanings[meaningIndex]
                    var definitions = []
                    var sourceDefinitions = sourceMeaning.definitions || []
                    for (var definitionIndex = 0; definitionIndex < sourceDefinitions.length; definitionIndex++) {
                        var sourceDefinition = sourceDefinitions[definitionIndex]
                        if (!sourceDefinition.definition) continue
                        definitions.push({
                            definition: String(sourceDefinition.definition),
                            example: String(sourceDefinition.example || "")
                        })
                    }
                    if (definitions.length) meanings.push({
                        partOfSpeech: String(sourceMeaning.partOfSpeech || "Definition"),
                        definitions: definitions
                    })
                }
                if (!meanings.length) {
                    root.trySecondDefinitionLanguage()
                    return
                }
                root.dictionaryApiResult = true
                root.weatherResult = false
                root.definitionRequested = true
                root.translationRequested = false
                root.dictionaryPhonetic = phonetic
                root.dictionaryMeanings = meanings
                root.statusText = ""
                root.googleResultTitle = String(entry.word || dictionaryProcess.word)
                root.googleResultText = root.formatDefinitions(root.googleResultTitle, phonetic, meanings)
                var sourceUrl = ""
                if (entry.sourceUrls && entry.sourceUrls.length)
                    sourceUrl = String(entry.sourceUrls[0])
                root.dictionarySourceUrl = sourceUrl
                if (sourceUrl) root.lastGoogleUrl = sourceUrl
                if (root.definitionSecondLanguageTried)
                    root.statusText = "Definition found in " + dictionaryProcess.resultLanguage + "."
                root.dictionaryMode = true
                root.searching = false
            } catch (e) {
                root.trySecondDefinitionLanguage()
            }
        }
    }

    function close() {
        service.gDictCalcOpen = false
    }

    function setInputFocus(field, focused) {
        if (focused) {
            focusedInput = field
            return
        }
        Qt.callLater(function() {
            if (!root || !field) return
            if (root.focusedInput === field && !field.activeFocus)
                root.focusedInput = null
        })
    }

    function focusSearchBox() {
        if (!root.visible || root.dictionaryMode) return
        Qt.callLater(function() {
            if (!root || !root.visible || root.dictionaryMode) return
            if (!calcField || !calcField.visible || !calcField.enabled) return
            root.focusedInput = calcField
            calcField.forceActiveFocus()
            calcField.cursorPosition = calcField.text.length
        })
    }

    function releaseKeyboardFocus() {
        var field = focusedInput
        focusedInput = null
        if (field) field.focus = false
    }

    function handleShortcut(event) {
        if (event.key === Qt.Key_Escape) {
            root.close()
            event.accepted = true
        }
    }

    function insertToken(token) {
        var start = calcField.selectionStart
        var end = calcField.selectionEnd
        if (start < 0 || end < 0) start = end = calcField.cursorPosition
        expression = expression.slice(0, start) + token + expression.slice(end)
        Qt.callLater(function() {
            calcField.forceActiveFocus()
            calcField.cursorPosition = start + token.length
        })
    }

    function copyCalculation() {
        if (!calculationResult) return
        Quickshell.execDetached(["bash", "-c", "printf '%s' \"$1\" | wl-copy", "gdictcalc-copy", calculationResult])
    }

    function copyResult() {
        if (!googleResultText) return
        Quickshell.execDetached(["bash", "-c", "printf '%s' \"$1\" | wl-copy", "gdictcalc-copy-result", googleResultText])
    }

    function findColorInText(value) {
        var exact = String(value || "").trim()
        var hex = exact.charAt(0) === "#" ? exact.substring(1) : exact
        if (/^(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{4}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(hex))
            return "#" + hex

        var matches = String(value || "").match(/#[0-9a-fA-F]{3,8}(?![0-9a-fA-F])|[a-zA-Z]+/g) || []
        for (var i = 0; i < matches.length; i++) {
            var candidate = matches[i]
            if (candidate.charAt(0) === "#" && !/^#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{4}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(candidate))
                continue
            var parsed = Qt.color(candidate)
            if (parsed && parsed.valid) return candidate
        }
        return ""
    }

    function findColorsInText(value) {
        var text = String(value || "").trim()
        if (text.indexOf(",") < 0) {
            var single = findColorInText(text)
            if (!single && text && text.charAt(0) !== "#") single = findColorInText("#" + text)
            return single ? [single] : []
        }

        var parts = text.split(",")
        var colors = []
        for (var i = 0; i < parts.length; i++) {
            var part = parts[i].trim()
            if (!part) continue
            var found = findColorInText(part)
            if (!found && part.charAt(0) !== "#") found = findColorInText("#" + part)
            if (found) colors.push(found)
        }
        return colors
    }

    function showDetectedColor() {
        var searchText = String(expression || "").trim()
        var foundColors = findColorsInText(searchText)
        if (foundColors.length === 0) {
            colorResult = false
            weatherResult = false
            dictionaryApiResult = false
            dictionarySourceUrl = ""
            dictionaryMode = true
            googleResultTitle = "Color"
            googleResultText = ""
            statusText = "No color found. Try a color name or hex value, such as blue or #89a9ff."
            return
        }
        detectedColors = foundColors
        detectedColor = foundColors[0]
        colorResult = true
        weatherResult = false
        dictionaryApiResult = false
        dictionarySourceUrl = ""
        definitionRequested = false
        translationRequested = false
        dictionaryMode = true
        statusText = ""
        googleResultTitle = "Color detected from your text"
        googleResultText = ""
    }

    function formatDefinitions(word, phonetic, meanings) {
        var lines = [String(word || "") + (phonetic ? "  " + phonetic : "")]
        for (var i = 0; i < meanings.length; i++) {
            var meaning = meanings[i]
            lines.push(String(meaning.partOfSpeech || "Definition").toUpperCase())
            for (var j = 0; j < meaning.definitions.length; j++) {
                var item = meaning.definitions[j]
                lines.push("• " + item.definition)
                if (item.example) lines.push("  Example: “" + item.example + "”")
            }
        }
        return lines.join("\n")
    }

    function calculate() {
        if (!calculationResult) return
        expression = calculationResult
        Qt.callLater(function() {
            calcField.forceActiveFocus()
            calcField.cursorPosition = calcField.text.length
        })
    }

    function searchWeather() {
        if (weatherProcess.running) {
            statusText = "Wait for the current search to finish."
            return
        }
        var requestedPlace = expression.trim()
        var place = requestedPlace || String(service.localWeatherLocation || "Jakarta").trim()
        weatherDefaultEditing = false
        weatherResult = true
        colorResult = false
        dictionaryApiResult = false
        dictionarySourceUrl = ""
        definitionRequested = false
        translationRequested = false
        weatherProcess.location = place
        weatherProcess.imageLocation = place
        weatherProcess.localLookup = !requestedPlace
        dictionaryMode = true
        googleResultTitle = ""
        googleResultText = ""
        statusText = "Fetching today's weather…"
        lastGoogleUrl = weatherImageUrl
        searching = true
        weatherProcess.running = true
    }

    function saveDefaultWeatherLocation(place) {
        var trimmed = String(place || "").trim()
        if (!trimmed) return
        if (service && typeof service.setLocalWeatherLocation === "function") {
            service.setLocalWeatherLocation(trimmed)
        } else if (service) {
            service.localWeatherLocation = trimmed
            if (typeof service.savePlacement === "function") service.savePlacement()
        }
        weatherDefaultEditing = false
        releaseKeyboardFocus()
        if (!expression.trim() && trimmed.toLowerCase() !== weatherProcess.location.toLowerCase()) {
            searchWeather()
        }
    }

    function openGoogleQuery(query) {
        root.service.openUrlAndFocusBrowser("https://www.google.com/search?q=" + encodeURIComponent(query).replace(/%20/g, "+"))
        root.close()
    }

    function openWebSearch(suffix) {
        var query = expression.trim()
        if (!query) {
            statusText = "Enter text to search."
            return
        }
        if (suffix) query = query + " " + suffix
        openGoogleQuery(query)
    }

    function openWebConversion() {
        var value = expression.trim()
        if (!value) {
            statusText = "Enter a word or value to search."
            return
        }
        var target = convertCategory.currentIndex === 5
            ? customTarget.text.trim() : targetSelect.currentText
        if (!target) {
            statusText = "Enter a custom unit, currency, or target."
            return
        }
        openGoogleQuery("convert " + value + " to " + target)
    }

    function searchDefinition() {
        if (dictionaryProcess.running || weatherProcess.running) {
            statusText = "Wait for the current search to finish."
            return
        }
        var value = expression.trim()
        if (!value) {
            statusText = "Enter a word to define."
            return
        }

        colorResult = false
        weatherResult = false
        dictionaryApiResult = false
        dictionarySourceUrl = ""
        dictionaryMeanings = []
        dictionaryPhonetic = ""
        definitionRequested = true
        translationRequested = false
        dictionaryMode = true
        definitionSecondLanguageTried = false
        lastGoogleUrl = ""
        googleResultTitle = ""
        googleResultText = ""
        statusText = "Looking up the definition…"
        searching = true
        dictionaryProcess.word = value
        dictionaryProcess.resultLanguage = languageFrom.currentText
        dictionaryProcess.languageCode = dictionaryLanguageCode(languageFrom.currentText)
        dictionaryProcess.running = true
    }

    function trySecondDefinitionLanguage() {
        if (!root.visible || !root.definitionRequested) return
        if (!definitionSecondLanguageTried && languageSelect.currentText !== languageFrom.currentText) {
            definitionSecondLanguageTried = true
            dictionaryProcess.resultLanguage = languageSelect.currentText
            dictionaryProcess.languageCode = dictionaryLanguageCode(languageSelect.currentText)
            statusText = "No entry in " + languageFrom.currentText + "; trying " + languageSelect.currentText + "…"
            searching = true
            dictionaryProcess.running = true
            return
        }
        showDefinitionFallback()
    }

    function showDefinitionFallback() {
        if (!root.visible || !root.definitionRequested) return
        dictionaryApiResult = false
        dictionarySourceUrl = ""
        dictionaryMeanings = []
        dictionaryPhonetic = ""
        googleResultTitle = expression.trim()
        googleResultText = ""
        statusText = definitionSecondLanguageTried
            ? "No dictionary entry was found in " + languageFrom.currentText + " or " + languageSelect.currentText + "."
            : "No dictionary entry was found for this word in " + languageFrom.currentText + "."
        searching = false
    }

    function openGoogleTranslation() {
        var value = expression.trim()
        if (!value) return
        var sourceCode = dictionaryLanguageCode(languageFrom.currentText)
        var targetCode = dictionaryLanguageCode(languageSelect.currentText)
        var url = "https://translate.google.com/?sl=" + encodeURIComponent(sourceCode) +
            "&tl=" + encodeURIComponent(targetCode) + "&text=" +
            encodeURIComponent(value) + "&op=translate"
        root.service.openUrlAndFocusBrowser(url)
        root.close()
    }

    onVisibleChanged: {
        if (visible) {
            moveToOpenSide.stop()
            openAtOppositeSide()
            focusSearchBox()
        } else {
            slideIn.stop()
            moveToOpenSide.stop()
            releaseKeyboardFocus()
        }
    }

    Component.onCompleted: {
        if (service && service.registerCardPlacement) {
            service.registerCardPlacement("gdictcalc", function() {
                return { visible: root.visible, width: card.width, x: root.cardX }
            })
        }
        if (visible) openAtOppositeSide()
    }

    Component.onDestruction: {
        if (service && service.unregisterCardPlacement)
            service.unregisterCardPlacement("gdictcalc")
    }

    onWidthChanged: {
        if (visible && !slideIn.running && !moveToOpenSide.running && cardX !== openTargetX)
            openAtOppositeSide()
    }

    Item {
        anchors.fill: parent

        Rectangle {
            id: card
            readonly property real baseWidth: Math.max(0, Math.min(480, root.width - 24) * root.widthScale)
            readonly property real horizontalChrome: 40 * root.widthScale
            width: root.weatherResult && root.googleResultTitle.length > 0 &&
                weatherImage.status === Image.Ready && weatherImage.sourceSize.width > 0
                ? Math.min(root.width - 24, Math.max(baseWidth, weatherImage.sourceSize.width + horizontalChrome))
                : baseWidth
            height: Math.min(content.implicitHeight + 30, root.height - 48)
            x: Math.min(root.cardX, Math.max(12, root.width - width - 12))
            y: (parent.height - height) / 2
            radius: 14
            color: Color.menu.background
            border.color: Color.menu.border
            border.width: 1

            TapHandler {
                acceptedButtons: Qt.LeftButton
                onPressedChanged: {
                    if (pressed) root.service.raiseCardModule("gdictcalc")
                }
            }

            HoverHandler {
                id: cardHover
                onHoveredChanged: {
                    if (!hovered && !root.comboPopupOpen) {
                        root.releaseKeyboardFocus()
                    }
                }
            }

            ColumnLayout {
                z: 1
                id: content
                anchors.fill: parent
                anchors.topMargin: 12
                anchors.bottomMargin: 12
                anchors.leftMargin: 12 * root.widthScale
                anchors.rightMargin: 12 * root.widthScale
                spacing: 7

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: root.dictionaryMode
                            ? (root.definitionRequested ? "Definition"
                                : (root.translationRequested ? "Translation" : "Result"))
                            : "Question"
                        color: Color.accent
                        font.family: "JetBrainsMono Nerd Font Mono"
                        font.pixelSize: 12
                    }

                    Item { Layout.fillWidth: true }

                    ShellButton {
                        id: sideButton
                        Layout.preferredWidth: 24
                        implicitWidth: 24
                        implicitHeight: 23
                        font.pixelSize: 12
                        focusPolicy: Qt.NoFocus
                        text: "↹"
                        onClicked: root.toggleSide()

                        ShellToolTip {
                            parent: sideButton
                            visible: sideButton.hovered
                            text: root.service.cardOnRight ? "Move to left side" : "Move to right side"
                        }
                    }

                    ShellButton {
                        Layout.preferredWidth: 24
                        implicitWidth: 24
                        implicitHeight: 23
                        font.pixelSize: 10
                        focusPolicy: Qt.NoFocus
                        visible: root.dictionaryMode
                        text: "<< Question"
                        onClicked: {
                            root.dictionaryMode = false
                            root.definitionRequested = false
                            root.translationRequested = false
                            root.statusText = ""
                            root.lastGoogleUrl = ""
                            root.googleResultTitle = ""
                            root.googleResultText = ""
                            root.dictionarySourceUrl = ""
                            root.colorResult = false
                            Qt.callLater(function() {
                                root.focusSearchBox()
                            })
                        }
                    }

                    ShellButton {
                        Layout.preferredWidth: 24
                        implicitWidth: 24
                        implicitHeight: 23
                        font.pixelSize: 10
                        focusPolicy: Qt.NoFocus
                        visible: root.dictionaryMode && root.googleResultText.length > 0
                        text: "Copy"
                        onClicked: root.copyResult()
                    }

                    ShellButton {
                        Layout.preferredWidth: 24
                        implicitWidth: 24
                        implicitHeight: 23
                        font.pixelSize: 12
                        focusPolicy: Qt.NoFocus
                        text: "×"
                        onClicked: root.close()
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    ShellTextField {
                        id: calcField
                        visible: !root.dictionaryMode
                        Layout.fillWidth: true
                        placeholderText: "Search · blank = local weather"
                        text: root.expression
                        rightPadding: 38 * root.widthScale
                        selectByMouse: true
                        onTextEdited: root.expression = text
                        onAccepted: root.calculate()
                        onActiveFocusChanged: root.setInputFocus(calcField, activeFocus)
                        Keys.onPressed: function(event) { root.handleShortcut(event) }

                        ShellButton {
                            id: searchClearButton
                            font.pixelSize: 13
                            focusPolicy: Qt.NoFocus
                            anchors.right: parent.right
                            anchors.rightMargin: 3
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22
                            height: 22
                            leftPadding: 0
                            rightPadding: 0
                            visible: calcField.text.length > 0
                            text: "󰃢"
                            onClicked: {
                                root.expression = ""
                                calcField.forceActiveFocus()
                            }
                            ShellToolTip {
                                parent: searchClearButton
                                visible: searchClearButton.hovered
                                text: "Clear search text"
                            }
                        }
                    }

                    RowLayout {
                        visible: !root.dictionaryMode
                        Layout.fillWidth: true
                        spacing: 5 * root.widthScale
                        Text { text: "From"; color: Util.alpha(Color.menu.text, 0.7); font.pixelSize: 11 }
                        ShellComboBox {
                            id: languageFrom
                            Layout.fillWidth: true
                            font.pixelSize: 10
                            model: root.languages
                            currentIndex: 0
                            onActiveFocusChanged: root.setInputFocus(languageFrom, activeFocus)
                        }
                        Text { text: "To"; color: Util.alpha(Color.menu.text, 0.7); font.pixelSize: 11 }
                        ShellComboBox {
                            id: languageSelect
                            Layout.fillWidth: true
                            font.pixelSize: 10
                            model: root.languages
                            currentIndex: 1
                            onActiveFocusChanged: root.setInputFocus(languageSelect, activeFocus)
                        }
                        ShellButton {
                            id: swapLanguagesButton
                            focusPolicy: Qt.NoFocus
                            Layout.preferredWidth: 28
                            implicitHeight: 22
                            font.pixelSize: 12
                            text: "⇄"
                            onClicked: {
                                var sourceIndex = languageFrom.currentIndex
                                languageFrom.currentIndex = languageSelect.currentIndex
                                languageSelect.currentIndex = sourceIndex
                            }
                            ShellToolTip {
                                parent: swapLanguagesButton
                                visible: swapLanguagesButton.hovered
                                text: "Swap source and target languages"
                            }
                        }
                    }

                    RowLayout {
                        visible: !root.dictionaryMode
                        Layout.fillWidth: true
                        spacing: 5 * root.widthScale
                        Text { text: "Convert"; color: Util.alpha(Color.menu.text, 0.7); font.pixelSize: 11 }
                        ShellComboBox {
                            id: convertCategory
                            Layout.fillWidth: true
                            Layout.preferredWidth: 125 * root.widthScale
                            Layout.minimumWidth: 0
                            font.pixelSize: 10
                            model: ["Currencies", "Length", "Weight", "Tech units", "Area", "Custom"]
                            onActivated: targetSelect.currentIndex = 0
                            onActiveFocusChanged: root.setInputFocus(convertCategory, activeFocus)
                        }
                        ShellComboBox {
                            id: targetSelect
                            Layout.fillWidth: true
                            Layout.preferredWidth: 125 * root.widthScale
                            Layout.minimumWidth: 0
                            font.pixelSize: 10
                            visible: convertCategory.currentIndex !== 5
                            model: root.targetOptions
                            currentIndex: 0
                            onActiveFocusChanged: root.setInputFocus(targetSelect, activeFocus)
                        }
                        ShellTextField {
                            id: customTarget
                            Layout.fillWidth: true
                            visible: convertCategory.currentIndex === 5
                            placeholderText: "Enter target unit or currency"
                            onAccepted: root.openWebConversion()
                            onActiveFocusChanged: root.setInputFocus(customTarget, activeFocus)
                        }
                    }

                    RowLayout {
                        visible: !root.dictionaryMode
                        Layout.fillWidth: true
                        spacing: 2

                        Repeater {
                            model: [
                                { id: "search", text: "S̲earch", tip: "Open a Google search in the browser (Ctrl+S)." },
                                { id: "define", text: "D̲efine", tip: "Define the text in the selected source language (Ctrl+D)." },
                                { id: "translate", text: "T̲ranslate", tip: "Open this translation in Google Translate (Ctrl+T)." },
                                { id: "convert", text: "Co̲nvert", tip: "Open this conversion in the browser (Ctrl+O)." },
                                { id: "price", text: "P̲rice", tip: "Open the current price search in the browser (Ctrl+P)." },
                                { id: "weather", text: "W̲eather", tip: "Show weather (Ctrl+W)." },
                                { id: "color", text: "Col̲or", tip: "Show detected color (Ctrl+L)." }
                            ]

                            delegate: ShellButton {
                                id: actionBtn
                                required property var modelData
                                focusPolicy: Qt.NoFocus
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                implicitHeight: 25
                                font.pixelSize: 9
                                text: modelData.text
                                contentItem: Text {
                                    text: actionBtn.text
                                    color: !actionBtn.enabled ? Color.muted
                                        : (actionBtn.hovered ? Color.accent : Color.menu.text)
                                    font: actionBtn.font
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }
                                leftPadding: modelData.id === "color" ? 6 : 3
                                rightPadding: modelData.id === "color" ? 6 : 3
                                enabled: {
                                    switch (modelData.id) {
                                    case "translate": return root.expression.trim().length > 0 && languageFrom.currentText !== languageSelect.currentText
                                    case "convert": return root.hasUniversalUnit(root.expression)
                                    case "weather": return true
                                    default: return root.expression.trim().length > 0
                                    }
                                }
                                accent: true
                                darkBorder: true
                                onClicked: {
                                    switch (modelData.id) {
                                    case "search": root.openWebSearch(); break
                                    case "define": root.searchDefinition(); break
                                    case "translate": root.openGoogleTranslation(); break
                                    case "convert": root.openWebConversion(); break
                                    case "price": root.openWebSearch("current price"); break
                                    case "weather": root.searchWeather(); break
                                    case "color": root.showDetectedColor(); break
                                    }
                                }
                                ShellToolTip {
                                    parent: actionBtn
                                    visible: actionBtn.hovered
                                    text: modelData.tip
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: resultBox
                        clip: true
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.dictionaryMode
                            ? ((root.weatherResult || root.dictionaryApiResult)
                                ? Math.min(Math.max(260, root.height - 220), resultColumn.implicitHeight + 16)
                                : Math.min(220, resultColumn.implicitHeight + 16))
                            : 42
                        radius: 7
                        color: Util.mix(Color.menu.background, Color.menu.text, 0.04)
                        border.color: Style.normalBorderFor(Color.menu.text, Color.accent, Color.urgent)

                        RowLayout {
                            anchors.fill: parent
                            anchors.topMargin: 6
                            anchors.bottomMargin: 6
                            anchors.leftMargin: 6 * root.widthScale
                            anchors.rightMargin: 6 * root.widthScale
                            visible: !root.dictionaryMode
                            Item {
                                Layout.fillWidth: true
                                implicitHeight: calcResultText.implicitHeight
                                clip: true

                                Text {
                                    id: calcResultText
                                    width: parent.width
                                    text: root.calculationResult || (root.expression.length ? "Invalid expression" : "Enter an expression")
                                    color: root.calculationResult ? Color.accent : Util.alpha(Color.menu.text, 0.6)
                                    font.family: "JetBrainsMono Nerd Font Mono"
                                    font.pixelSize: 14
                                }

                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    anchors.right: parent.right
                                    width: 24
                                    visible: calcResultText.implicitWidth > calcResultText.width
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: "transparent" }
                                        GradientStop { position: 1.0; color: resultBox.color }
                                    }
                                }
                            }
                            ShellButton {
                                font.pixelSize: 10
                                focusPolicy: Qt.NoFocus
                                text: "Copy"
                                enabled: !!root.calculationResult
                                onClicked: root.copyCalculation()
                            }
                        }

                        ColumnLayout {
                            id: resultColumn
                            anchors.fill: parent
                            anchors.topMargin: 8
                            anchors.bottomMargin: 8
                            anchors.leftMargin: 8 * root.widthScale
                            anchors.rightMargin: 8 * root.widthScale
                            spacing: 4
                            visible: root.dictionaryMode

                            Text {
                                Layout.fillWidth: true
                                text: root.statusText
                                visible: text.length > 0
                                color: Util.alpha(Color.menu.text, 0.85)
                                font.family: "JetBrainsMono Nerd Font Mono"
                                font.pixelSize: 11
                                wrapMode: Text.Wrap
                            }
                            Text {
                                Layout.fillWidth: true
                                text: root.googleResultTitle +
                                    (root.dictionaryApiResult && root.dictionaryPhonetic
                                        ? "  " + root.dictionaryPhonetic : "")
                                visible: text.length > 0
                                color: Color.accent
                                font.family: "JetBrainsMono Nerd Font Mono"
                                font.pixelSize: 12
                                font.bold: true
                                wrapMode: Text.Wrap
                            }
                            Rectangle {
                                visible: root.colorResult
                                Layout.fillWidth: true
                                Layout.preferredHeight: colorSwatches.implicitHeight
                                RowLayout {
                                    id: colorSwatches
                                    anchors.fill: parent
                                    spacing: 6
                                    Repeater {
                                        model: root.detectedColors
                                        delegate: Rectangle {
                                            required property string modelData
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 76
                                            radius: 8
                                            color: "transparent"
                                            clip: true
                                            border.color: Style.normalBorderFor(Color.menu.text, Color.accent, Color.urgent)
                                            border.width: 1
                                            Grid {
                                                anchors.fill: parent
                                                columns: 2
                                                rows: 2
                                                Repeater {
                                                    model: 4
                                                    Rectangle {
                                                        required property int index
                                                        width: parent.width / 2
                                                        height: parent.height / 2
                                                        color: index % 2 === 0 ? "#d8d8d8" : "#777777"
                                                    }
                                                }
                                            }
                                            Rectangle {
                                                anchors.fill: parent
                                                color: Qt.color(modelData)
                                            }
                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.toUpperCase()
                                                color: {
                                                    var swatch = Qt.color(modelData)
                                                    return swatch && swatch.valid &&
                                                        (swatch.r * 0.299 + swatch.g * 0.587 + swatch.b * 0.114) > 0.55
                                                        ? "#172033" : "#f5f7fb"
                                                }
                                                font.family: "JetBrainsMono Nerd Font Mono"
                                                font.pixelSize: 12
                                                font.bold: true
                                                z: 1
                                            }
                                        }
                                    }
                                }
                            }
                            Item {
                                visible: root.dictionaryApiResult
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.min(definitionColumn.implicitHeight, Math.max(180, root.height - 260))

                                ScrollView {
                                    id: definitionScrollView
                                    anchors.fill: parent
                                    clip: true
                                    ScrollBar.vertical.policy: ScrollBar.AsNeeded

                                    ColumnLayout {
                                        id: definitionColumn
                                        width: definitionScrollView.availableWidth
                                        spacing: 7

                                        Repeater {
                                            model: root.dictionaryMeanings

                                            delegate: ColumnLayout {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                spacing: 3

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: modelData.partOfSpeech
                                                    color: Color.accent
                                                    font.family: "JetBrainsMono Nerd Font Mono"
                                                    font.pixelSize: 10
                                                    font.bold: true
                                                }

                                                Repeater {
                                                    model: modelData.definitions

                                                    delegate: ColumnLayout {
                                                        required property var modelData
                                                        Layout.fillWidth: true
                                                        spacing: 1

                                                        Text {
                                                            Layout.fillWidth: true
                                                            text: "• " + modelData.definition
                                                            color: Color.menu.text
                                                            font.family: "JetBrainsMono Nerd Font Mono"
                                                            font.pixelSize: 11
                                                            wrapMode: Text.Wrap
                                                        }

                                                        Text {
                                                            Layout.fillWidth: true
                                                            visible: modelData.example.length > 0
                                                            text: "  Example: “" + modelData.example + "”"
                                                            color: Util.alpha(Color.menu.text, 0.7)
                                                            font.family: "JetBrainsMono Nerd Font Mono"
                                                            font.pixelSize: 10
                                                            wrapMode: Text.Wrap
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                VerticalOverflowFade {
                                    target: definitionScrollView.contentItem
                                    fadeColor: resultBox.color
                                }
                            }
                            ShellButton {
                                font.pixelSize: 10
                                focusPolicy: Qt.NoFocus
                                visible: root.dictionaryApiResult && root.dictionarySourceUrl.length > 0
                                Layout.alignment: Qt.AlignRight
                                implicitHeight: 24
                                text: "Source"
                                onClicked: root.service.openUrlAndFocusBrowser(root.dictionarySourceUrl)
                                ShellToolTip {
                                    parent: parent
                                    visible: parent.hovered
                                    text: root.dictionarySourceUrl
                                }
                            }

                            Item {
                                visible: root.googleResultText.length > 0 && !root.weatherResult && !root.dictionaryApiResult
                                Layout.fillWidth: true
                                Layout.preferredHeight: 180

                                Flickable {
                                    id: googleAnswerFlickable
                                    anchors.fill: parent
                                    contentWidth: width
                                    contentHeight: Math.max(height, googleAnswerText.implicitHeight)
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds

                                    Text {
                                        id: googleAnswerText
                                        width: googleAnswerFlickable.width
                                        text: root.googleResultText
                                        color: Color.menu.text
                                        font.family: "JetBrainsMono Nerd Font Mono"
                                        font.pixelSize: 11
                                        textFormat: Text.PlainText
                                        wrapMode: Text.Wrap
                                    }

                                    ScrollBar.vertical: ScrollBar { }
                                }

                                VerticalOverflowFade {
                                    target: googleAnswerFlickable
                                    fadeColor: resultBox.color
                                }
                            }
                            Flickable {
                                id: weatherImageFlickable
                                visible: root.weatherResult && root.googleResultTitle.length > 0
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.minimumHeight: 120
                                Layout.preferredHeight: weatherImage.status === Image.Ready && weatherImage.sourceSize.height > 0
                                    ? weatherImage.height : 190
                                contentWidth: Math.max(width, weatherImage.width)
                                contentHeight: Math.max(height, weatherImage.height)
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds

                                Image {
                                    id: weatherImage
                                    width: sourceSize.width > 0 ? sourceSize.width : weatherImageFlickable.width
                                    height: sourceSize.height > 0 ? sourceSize.height : 190
                                    source: weatherImageFlickable.visible ? root.weatherImageUrl : ""
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                    cache: false
                                }

                                ScrollBar.vertical: ScrollBar { }
                                ScrollBar.horizontal: ScrollBar { }
                            }
                            RowLayout {
                                visible: root.weatherResult && root.googleResultTitle.length > 0 &&
                                    weatherProcess.imageLocation.length > 0
                                Layout.fillWidth: true
                                spacing: 6 * root.widthScale

                                Text {
                                    Layout.fillWidth: true
                                    text: "Default: " + String(root.service.localWeatherLocation || "Jakarta")
                                    color: Util.alpha(Color.menu.text, 0.65)
                                    font.family: "JetBrainsMono Nerd Font Mono"
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                }

                                ShellButton {
                                    id: defaultWeatherButton
                                    font.pixelSize: 10
                                    focusPolicy: Qt.NoFocus
                                    implicitHeight: 24
                                    text: root.weatherDefaultEditing ? "Cancel" : "Set default"
                                    accent: !root.weatherDefaultEditing &&
                                        weatherProcess.location.toLowerCase() !== String(root.service.localWeatherLocation || "").trim().toLowerCase()
                                    onClicked: {
                                        root.weatherDefaultEditing = !root.weatherDefaultEditing
                                        if (root.weatherDefaultEditing) {
                                            defaultWeatherField.text = weatherProcess.location || String(root.service.localWeatherLocation || "")
                                            Qt.callLater(function() {
                                                defaultWeatherField.forceActiveFocus()
                                                defaultWeatherField.selectAll()
                                            })
                                        } else {
                                            root.releaseKeyboardFocus()
                                        }
                                    }
                                    ShellToolTip {
                                        parent: defaultWeatherButton
                                        visible: defaultWeatherButton.hovered
                                        text: "Set default location for blank weather searches"
                                    }
                                }

                                ShellButton {
                                    font.pixelSize: 10
                                    focusPolicy: Qt.NoFocus
                                    implicitHeight: 24
                                    text: "Show map"
                                    onClicked: root.service.openUrlAndFocusBrowser(
                                        "https://www.google.com/maps/search/?api=1&query=" +
                                        encodeURIComponent(weatherProcess.imageLocation).replace(/%20/g, "+"))
                                }
                            }

                            RowLayout {
                                visible: root.weatherResult && root.googleResultTitle.length > 0 && root.weatherDefaultEditing
                                Layout.fillWidth: true
                                spacing: 6 * root.widthScale

                                ShellTextField {
                                    id: defaultWeatherField
                                    Layout.fillWidth: true
                                    implicitHeight: 26
                                    font.pixelSize: 11
                                    placeholderText: "Default city or location…"
                                    onActiveFocusChanged: root.setInputFocus(defaultWeatherField, activeFocus)
                                    Keys.onEscapePressed: {
                                        root.weatherDefaultEditing = false
                                        root.releaseKeyboardFocus()
                                    }
                                    onAccepted: root.saveDefaultWeatherLocation(text)
                                }

                                ShellButton {
                                    font.pixelSize: 10
                                    focusPolicy: Qt.NoFocus
                                    implicitHeight: 26
                                    accent: true
                                    text: "Save"
                                    enabled: defaultWeatherField.text.trim().length > 0
                                    onClicked: root.saveDefaultWeatherLocation(defaultWeatherField.text)
                                }
                            }
                        }
                    }

                    GridLayout {
                        visible: !root.dictionaryMode
                        Layout.fillWidth: true
                        columns: 4
                        rowSpacing: 4
                        columnSpacing: 6 * root.widthScale

                        Repeater {
                            model: [
                                "sin(", "cos(", "tan(", "sqrt(",
                                "ln(", "log(", "asin(", "acos(",
                                "7", "8", "9", "/",
                                "4", "5", "6", "*",
                                "1", "2", "3", "-",
                                "0", ".", "pi", "+",
                                "(", ")", "!", "^",
                                "C", "⌫", "e", "="
                            ]

                            delegate: ShellButton {
                                required property string modelData
                                readonly property bool numberKey:
                                    /^[0-9.]$/.test(modelData) || modelData === "pi" || modelData === "e"
                                readonly property bool functionKey:
                                    ["sin(", "cos(", "tan(", "sqrt(", "ln(", "log(", "asin(", "acos("]
                                        .indexOf(modelData) >= 0
                                readonly property bool operatorKey:
                                    ["+", "-", "*", "/", "^", "!", "(", ")", "="]
                                        .indexOf(modelData) >= 0
                                focusPolicy: Qt.NoFocus
                                Layout.fillWidth: true
                                implicitHeight: 25
                                font.pixelSize: 10
                                text: modelData
                                enabled: modelData !== "=" || root.expression.trim().length > 0
                                accent: modelData === "="
                                contentItem: Text {
                                    text: parent.text
                                    color: !parent.enabled ? Color.muted
                                        : (parent.accent ? Color.background
                                            : (parent.functionKey ? Color.accent
                                            : (parent.operatorKey ? Color.warning
                                                : (parent.accent || parent.selected || parent.hovered
                                                    ? Color.accent : Color.menu.text))))
                                    scale: !parent.enabled ? 0.8 : (parent.accent ? 1.6 : 1)
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }
                                background: Rectangle {
                                    radius: 6
                                    color: parent.accent
                                        ? (parent.down ? Qt.darker(Color.accent, 1.15)
                                            : (parent.hovered ? Qt.lighter(Color.accent, 1.12) : Color.accent))
                                        : (!parent.enabled ? Util.alpha(Color.menu.text, 0.02)
                                        : (parent.down ? (parent.danger ? Util.alpha(Color.urgent, 0.25) : Style.pressedFillFor(Color.menu.text, Color.accent, Color.urgent))
                                        : (parent.hovered ? (parent.danger ? Util.alpha(Color.urgent, 0.25) : Style.hoverFillFor(Color.menu.text, Color.accent, Color.urgent))
                                        : (parent.accent || parent.selected ? Style.selectedFillFor(Color.menu.text, Color.accent, Color.urgent)
                                        : Style.normalFillFor(Color.menu.text, Color.accent, Color.urgent)))))
                                    border.width: 1
                                    border.color: parent.numberKey ? "#000000"
                                        : (parent.functionKey ? Util.alpha(Color.menu.text, 0.15) : "#111722")
                                }
                                onClicked: {
                                    if (modelData === "C") root.expression = ""
                                    else if (modelData === "⌫") root.expression = root.expression.slice(0, -1)
                                    else if (modelData === "=") root.calculate()
                                    else root.insertToken(modelData)
                                }
                            }
                        }
                    }

                    Text {
                        visible: !root.dictionaryMode
                        Layout.fillWidth: true
                        text: "Trig functions use degrees · ^ for powers · ! for factorial"
                        color: Util.alpha(Color.menu.text, 0.65)
                        font.family: "JetBrainsMono Nerd Font Mono"
                        font.pixelSize: 10
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                    }
                }

            }
        }
    }
}
