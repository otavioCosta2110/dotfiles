import QtQuick
import ".."

Tip {
    id: root

    property string glyph: ""
    property string text: ""
    property bool dimmed: false

    implicitWidth: chipLabel.implicitWidth + 16
    implicitHeight: 22

    Rectangle {
        anchors.fill: parent
        radius: 5
        color: root.containsMouse ? Theme.workspaceBackground : "transparent"
        border.color: Theme.borderColor
    }

    Label {
        id: chipLabel

        anchors.centerIn: parent
        text: root.text.length > 0 ? root.glyph + "  " + root.text : root.glyph
        font.pixelSize: 11
        color: root.dimmed ? Theme.dimmedColor : Theme.textColor
    }
}
