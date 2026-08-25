import QtQuick
import ".."

Item {
    id: root

    property bool checked: false
    property bool busy: false
    signal toggled()

    property int trackHeight: 22
    property int trackWidth: Math.round(trackHeight * 1.9)
    property int knobSize: Math.max(6, Math.round(trackHeight * 0.72))
    readonly property int knobInset: Math.max(1, Math.round((trackHeight - knobSize) / 2))

    implicitWidth: trackWidth
    implicitHeight: trackHeight

    Rectangle {
        id: track

        anchors.centerIn: parent
        width: root.trackWidth
        height: root.trackHeight
        radius: height / 2
        color: root.checked ? Qt.alpha(Theme.popupText, 0.28) : Qt.alpha(Theme.popupText, 0.10)
        border.color: Qt.alpha(Theme.popupText, root.checked ? 0.55 : 0.30)
        border.width: 1

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }

        Rectangle {
            width: root.knobSize
            height: root.knobSize
            radius: height / 2
            x: root.checked ? track.width - width - root.knobInset : root.knobInset
            anchors.verticalCenter: parent.verticalCenter
            color: root.checked ? Theme.popupText : Theme.popupMuted

            Behavior on x {
                NumberAnimation {
                    duration: 120
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: !root.busy
        onClicked: root.toggled()
    }
}
