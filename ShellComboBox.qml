import QtQuick
import QtQuick.Controls
import qs.Commons

ComboBox {
    id: root

    font.family: "JetBrainsMono Nerd Font Mono"
    font.weight: Font.Light
    font.pixelSize: 12
    implicitHeight: 26

    contentItem: Text {
        leftPadding: 9
        rightPadding: 26
        text: root.displayText
        color: Color.menu.text
        font: root.font
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    indicator: Text {
        x: root.width - width - 8
        y: (root.height - height) / 2
        text: "⌄"
        color: root.activeFocus ? Color.accent : Util.alpha(Color.menu.text, 0.65)
        font.family: "JetBrainsMono Nerd Font Mono"
        font.pixelSize: 13
    }

    background: Rectangle {
        radius: 6
        color: Style.controlFill(root.activeFocus, root.hovered, Color.menu.text, Color.accent)
        border.width: 1
        border.color: root.activeFocus ? Color.accent : Style.normalBorderFor(Color.menu.text, Color.accent, Color.urgent)
    }

    delegate: ItemDelegate {
        width: ListView.view ? ListView.view.width : root.width - 8
        height: 28
        text: root.textAt(index)
        highlighted: root.highlightedIndex === index

        contentItem: Text {
            text: parent.text
            color: parent.highlighted ? Color.menu.selectedText : Color.menu.text
            font: root.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        background: Rectangle {
            radius: 4
            color: parent.highlighted ? Color.menu.selectedBackground : "transparent"
        }
    }

    popup: Popup {
        y: root.height + 3
        width: root.width
        padding: 4
        implicitHeight: Math.min(optionList.implicitHeight + padding * 2, 240)

        background: Rectangle {
            radius: 8
            color: Color.popups.background
            border.color: Color.popups.border
            border.width: 1
        }

        contentItem: ListView {
            id: optionList
            clip: true
            implicitHeight: contentHeight
            model: root.popup.visible ? root.delegateModel : null
            currentIndex: root.highlightedIndex
            boundsBehavior: Flickable.StopAtBounds
        }
    }
}
