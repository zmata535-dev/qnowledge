import QtQuick
import QtQuick.Controls
import qs.Commons

TextField {
    id: root

    readonly property bool contextMenuOpen: editMenu.visible

    font.family: "JetBrainsMono Nerd Font Mono"
    font.weight: Font.Light
    color: Color.menu.text
    placeholderTextColor: Util.alpha(Color.menu.text, 0.6)
    selectionColor: Style.selectionFill
    selectedTextColor: Color.menu.text
    font.pixelSize: 13
    leftPadding: 10
    rightPadding: 10

    background: Rectangle {
        radius: 6
        color: Style.controlFill(root.activeFocus, root.hovered, Color.menu.text, Color.accent)
        border.width: 1
        border.color: root.activeFocus ? Color.accent : Style.normalBorderFor(Color.menu.text, Color.accent, Color.urgent)
    }

    ContextMenu.menu: Menu {
        id: editMenu

        MenuItem {
            text: "Cut"
            enabled: !root.readOnly && root.selectedText.length > 0
            onTriggered: root.cut()
        }

        MenuItem {
            text: "Copy"
            enabled: root.selectedText.length > 0
            onTriggered: root.copy()
        }

        MenuItem {
            text: "Paste"
            enabled: !root.readOnly
            onTriggered: {
                root.forceActiveFocus()
                root.paste()
            }
        }

        MenuItem {
            text: "Select All"
            enabled: root.length > 0
            onTriggered: {
                root.forceActiveFocus()
                root.selectAll()
            }
        }
    }
}
