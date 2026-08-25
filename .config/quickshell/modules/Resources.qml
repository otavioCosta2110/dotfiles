import QtQuick
import Quickshell.Io
import ".."

Item {
    id: root

    property bool open: false
    property bool diskAlt: false

    implicitWidth: open ? contentRow.implicitWidth : cpuBox.implicitWidth
    implicitHeight: 25
    clip: true

    function fmtSize(bytes) {
        const units = ["B", "K", "M", "G", "T", "P"];
        let value = bytes;
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        return (value >= 100 ? Math.round(value) : Math.round(value * 10) / 10) + units[unit];
    }

    Behavior on implicitWidth {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutQuad
        }
    }

    HoverHandler {
        onHoveredChanged: root.open = hovered
    }

    Row {
        id: contentRow

        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        component Box: Item {
            implicitHeight: 25
        }

        Box {
            id: cpuBox

            implicitWidth: cpuLabel.implicitWidth

            property real prevIdle: -1
            property real prevTotal: -1
            property int usage: 0

            Label {
                id: cpuLabel

                text: Icons.cpu + "  " + cpuBox.usage + "%"
                anchors.verticalCenter: parent.verticalCenter
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor

                onClicked: Runner.run(["alacritty", "-e", "btop"])
            }

            Process {
                id: statReader

                command: ["cat", "/proc/stat"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        try {
                            const parts = text.split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
                            const idle = parts[3] + parts[4];
                            const total = parts.reduce((a, b) => a + b, 0);
                            if (cpuBox.prevIdle >= 0 && total > cpuBox.prevTotal)
                                cpuBox.usage = Math.max(0, Math.min(100, Math.round((1 - (idle - cpuBox.prevIdle) / (total - cpuBox.prevTotal)) * 100)));
                            cpuBox.prevIdle = idle;
                            cpuBox.prevTotal = total;
                        } catch (e) {
                        }
                    }
                }
            }

            Timer {
                interval: 15000
                running: true
                repeat: true
                onTriggered: Runner.restart(statReader)
            }
        }

        Box {
            id: memBox

            implicitWidth: memLabel.implicitWidth

            property int usage: 0
            property real usedGb: 0
            property real totalGb: 0

            Label {
                id: memLabel

                text: Icons.memory + "  " + memBox.usage + "%"
                anchors.verticalCenter: parent.verticalCenter
            }

            Tip {
                anchors.fill: parent
                tip: "RAM: " + memBox.usedGb.toFixed(1) + "G / " + memBox.totalGb.toFixed(1) + "G (" + memBox.usage + "%)"
            }

            Process {
                id: memReader

                command: ["cat", "/proc/meminfo"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        try {
                            let total = 0;
                            let available = 0;
                            for (const line of text.split("\n")) {
                                if (line.startsWith("MemTotal:"))
                                    total = parseInt(line.replace(/\D/g, ""));
                                else if (line.startsWith("MemAvailable:"))
                                    available = parseInt(line.replace(/\D/g, ""));
                            }
                            if (total > 0) {
                                const used = total - available;
                                memBox.usage = Math.round(used / total * 100);
                                memBox.usedGb = used / 1048576;
                                memBox.totalGb = total / 1048576;
                            }
                        } catch (e) {
                        }
                    }
                }
            }

            Timer {
                interval: 15000
                running: true
                triggeredOnStart: true
                repeat: true
                onTriggered: Runner.restart(memReader)
            }
        }

        Box {
            id: diskBox

            implicitWidth: diskLabel.implicitWidth

            property int percentUsed: 0
            property real usedBytes: 0
            property real totalBytes: 0

            Label {
                id: diskLabel

                text: root.diskAlt ? root.fmtSize(diskBox.usedBytes) + " / " + root.fmtSize(diskBox.totalBytes) : Icons.disk + "  " + diskBox.percentUsed + "%"
                anchors.verticalCenter: parent.verticalCenter
            }

            Tip {
                anchors.fill: parent
                tip: "Disk: " + root.fmtSize(diskBox.usedBytes) + " / " + root.fmtSize(diskBox.totalBytes) + " (" + diskBox.percentUsed + "%)"

                onActivated: button => {
                    if (button === Qt.MiddleButton)
                        root.diskAlt = !root.diskAlt;
                }
            }

            Process {
                id: diskReader

                command: ["df", "-B1", "--output=size,used,pcent", "/"]
                stdout: StdioCollector {
                    onStreamFinished: {
                        try {
                            const fields = text.trim().split("\n")[1].split(/\s+/);
                            diskBox.totalBytes = parseInt(fields[0]);
                            diskBox.usedBytes = parseInt(fields[1]);
                            diskBox.percentUsed = parseInt(fields[2]);
                        } catch (e) {
                        }
                    }
                }
            }

            Timer {
                interval: 30000
                running: true
                triggeredOnStart: true
                repeat: true
                onTriggered: Runner.restart(diskReader)
            }
        }
    }
}
