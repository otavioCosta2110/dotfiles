import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower
import ".."

Tip {
    id: root

    property string driver: ""

    readonly property var cycleOrder: {
        const order = [PowerProfile.Performance, PowerProfile.Balanced, PowerProfile.PowerSaver];
        return PowerProfiles.hasPerformanceProfile ? order : order.slice(1);
    }

    function profileName(profile) {
        if (profile === PowerProfile.Performance)
            return "performance";
        if (profile === PowerProfile.Balanced)
            return "balanced";
        return "power-saver";
    }

    function iconFor(profile) {
        if (profile === PowerProfile.Performance)
            return Icons.powerPerformance;
        if (profile === PowerProfile.Balanced)
            return Icons.powerBalanced;
        return Icons.powerSaver;
    }

    implicitWidth: label.implicitWidth
    implicitHeight: 25
    visible: driver.length > 0 && PowerProfiles.profile !== undefined

    tip: "Power profile: " + profileName(PowerProfiles.profile) + (driver.length > 0 ? "\nDriver: " + driver : "")

    onActivated: button => {
        if (button !== Qt.LeftButton || cycleOrder.length < 2)
            return;
        const index = cycleOrder.indexOf(PowerProfiles.profile);
        const next = cycleOrder[(index + 1 + cycleOrder.length) % cycleOrder.length];
        if (next >= 0)
            PowerProfiles.profile = next;
    }

    Label {
        id: label

        anchors.verticalCenter: parent.verticalCenter
        text: root.iconFor(PowerProfiles.profile)
    }

    Process {
        id: driverReader

        command: ["powerprofilesctl", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/Driver:\s*(\S+)/);
                root.driver = match ? match[1] : "";
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        triggeredOnStart: true
        repeat: true
        onTriggered: Runner.restart(driverReader)
    }
}
