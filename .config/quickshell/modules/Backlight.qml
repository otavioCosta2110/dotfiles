import QtQuick
import Quickshell.Io
import ".."

Tip {
    id: root

    property int percent: 0

    implicitWidth: label.implicitWidth
    implicitHeight: 25

    onWheeled: up => {
        Runner.run(["brightnessctl", "set", up ? "5%+" : "5%-"]);
        refreshTimer.restart();
    }

    Label {
        id: label

        text: (root.percent < 50 ? Icons.brightnessDim : Icons.brightnessBright) + "  " + root.percent + "%"
        anchors.verticalCenter: parent.verticalCenter
    }

    Process {
        id: backlightReader

        command: ["bash", "-c", "brightnessctl -m | head -1 | cut -d, -f4 | tr -d '%'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const value = parseInt(text.trim());
                if (!isNaN(value))
                    root.percent = value;
            }
        }
    }

    Timer {
        id: refreshTimer

        interval: 2000
        running: true
        triggeredOnStart: true
        repeat: true
        onTriggered: Runner.restart(backlightReader)
    }
}
