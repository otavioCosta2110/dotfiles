import QtQuick
import Quickshell
import ".."

MouseArea {
    id: root

    implicitWidth: label.implicitWidth
    implicitHeight: 25
    cursorShape: Qt.PointingHandCursor

    onClicked: Runner.run(["alacritty", "--title", "calcurse", "-e", "bash", "-c", "calcurse"])

    Label {
        id: label

        font.family: Theme.clockFontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.ExtraBold
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, "MMMM dd dddd HH:mm")
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }
}
