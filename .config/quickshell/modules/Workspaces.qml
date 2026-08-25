import QtQuick
import Quickshell
import QtQuick.Layouts
import Quickshell.Io
import ".."

Rectangle {
    id: root

    property string screenName: ""

    function refresh() {
        Runner.restart(fetcher);
    }

    function apply(text) {
        try {
            const all = JSON.parse(text);
            root.workspaces = all.filter(ws => (ws.representation !== null || ws.focused) && (!root.screenName || ws.output === root.screenName)).sort((a, b) => a.num - b.num || a.name.localeCompare(b.name));
        } catch (e) {
        }
    }

    color: Theme.workspaceBackground
    border.color: Theme.borderColor
    border.width: 1
    radius: 8
    implicitWidth: buttonRow.implicitWidth + 14
    implicitHeight: 15
    Layout.alignment: Qt.AlignVCenter

    property var workspaces: []

    Component.onCompleted: refresh()

    Row {
        id: buttonRow

        anchors.centerIn: parent
        spacing: 0

        Repeater {
            model: ScriptModel {
                values: root.workspaces
            }

            Item {
                id: button

                required property var modelData

                readonly property bool focused: modelData.focused
                readonly property string label: String(modelData.num > 0 && modelData.name === String(modelData.num) ? modelData.num : modelData.name)

                implicitWidth: buttonLabel.implicitWidth + 8
                implicitHeight: root.height

                Label {
                    id: buttonLabel

                    text: button.label
                    font.pixelSize: 8
                    opacity: button.modelData.representation === null ? 0.5 : 1.0
                    color: button.focused ? Theme.textColor : Theme.dimmedColor
                    anchors.centerIn: parent
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor

                    onClicked: Runner.run(["swaymsg", "workspace", button.modelData.num > 0 ? "number:" + button.modelData.num : button.modelData.name])

                    onWheel: wheel => Runner.run(["swaymsg", "workspace", wheel.angleDelta.y > 0 ? "prev_on_output" : "next_on_output"])
                }
            }
        }
    }

    Process {
        id: fetcher

        command: ["swaymsg", "-t", "get_workspaces"]
        stdout: StdioCollector {
            onStreamFinished: root.apply(text)
        }
    }

    Process {
        id: eventStream

        command: ["swaymsg", "-m", "-t", "subscribe", "[\"workspace\"]"]
        running: true
        stdout: SplitParser {
            onRead: root.refresh()
        }

        onExited: restartTimer.restart()
    }

    Timer {
        id: restartTimer

        interval: 1000
        onTriggered: eventStream.running = true
    }
}
