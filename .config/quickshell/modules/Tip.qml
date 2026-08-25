import QtQuick
import Quickshell
import ".."

MouseArea {
    id: root

    property string tip: ""
    signal activated(int button)
    signal wheeled(bool up)

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor

    onClicked: mouse => root.activated(mouse.button)
    onWheel: wheel => root.wheeled(wheel.angleDelta.y > 0)

    onContainsMouseChanged: tipWindow.visible = containsMouse && tip.length > 0

    PopupWindow {
        id: tipWindow

        anchor.window: root.QsWindow.window
        anchor.item: root
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
        visible: false
        color: "transparent"

        Rectangle {
            implicitWidth: tipText.implicitWidth + 16
            implicitHeight: tipText.implicitHeight + 10
            radius: 6
            color: Theme.tooltipBackground
            border.color: Theme.borderColor

            Label {
                id: tipText

                text: root.tip
                anchors.centerIn: parent
            }
        }
    }
}
