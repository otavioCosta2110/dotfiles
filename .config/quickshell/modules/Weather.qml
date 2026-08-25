import QtQuick
import Quickshell.Io
import ".."

Tip {
    id: root

    property string text: ""
    property string tooltip: ""
    property string condition: ""

    implicitWidth: label.implicitWidth
    implicitHeight: 25
    tip: tooltip

    Label {
        id: label

        text: root.text.length > 0 ? Icons.weatherIcon(root.condition) + "  " + root.text + "\u00B0" : ""
        anchors.verticalCenter: parent.verticalCenter
    }

    Process {
        id: fetcher

        command: ["wttrbar", "--custom-indicator", "{temp_C}"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.condition = data.class ?? "";
                    root.text = (data.text ?? "").trim();
                    root.tooltip = data.tooltip ?? "";
                } catch (e) {
                }
            }
        }
    }

    Timer {
        interval: 3600000
        running: true
        triggeredOnStart: true
        repeat: true
        onTriggered: Runner.restart(fetcher)
    }
}
