import QtQuick
import Quickshell.Io
import ".."

Tip {
    id: root

    property bool available: false
    property int capacity: 0
    property bool charging: false

    implicitWidth: label.implicitWidth
    implicitHeight: 25
    visible: available

    tip: (charging ? "Charging" : "Discharging") + " (" + capacity + "%)"

    Label {
        id: label

        color: root.capacity <= 15 ? Theme.criticalColor : Theme.textColor
        anchors.verticalCenter: parent.verticalCenter
        text: {
            if (!root.available)
                return "";
            const icon = root.charging ? Icons.batteryCharging : Icons.batteryLevel(root.capacity);
            return icon + " " + root.capacity + "%";
        }
    }

    Process {
        id: batteryReader

        command: ["bash", "-c", `
FOUND=false
CAP=0
CHG=false
for dev in /sys/class/power_supply/BAT*; do
  if [ -f "$dev/capacity" ]; then
    CAP=$(cat "$dev/capacity")
    ST=$(cat "$dev/status")
    CHG=false
    [ "$ST" = "Charging" ] && CHG=true
    FOUND=true
    break
  fi
done
jq -nc --argjson found "$FOUND" --argjson cap "$CAP" --argjson chg "$CHG" '{available:$found,capacity:$cap,charging:$chg}'
`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text.trim().split("\n").pop());
                    root.available = data.available === true;
                    root.capacity = data.capacity ?? 0;
                    root.charging = data.charging === true;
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
        onTriggered: Runner.restart(batteryReader)
    }
}
