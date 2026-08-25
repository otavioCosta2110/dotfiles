import QtQuick
import Quickshell.Services.Pipewire
import ".."

Tip {
    id: root

    readonly property var sink: {
        const nodes = Pipewire.nodes.values.filter(node => node.isSink && !node.isStream && node.audio !== undefined);
        const ignored = node => (node.name ?? "").indexOf("Easy Effects") >= 0 || (node.description ?? "").indexOf("Easy Effects") >= 0;
        const candidates = nodes.filter(node => !ignored(node));
        const preferred = Pipewire.defaultAudioSink;
        if (preferred && !ignored(preferred))
            return preferred;
        return candidates.length > 0 ? candidates[0] : null;
    }

    readonly property bool ready: sink !== null && sink.ready && sink.audio !== undefined
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready && sink.audio.muted
    readonly property int volumePercent: Math.round(volume * 100)
    readonly property bool bluetooth: {
        if (!ready)
            return false;
        const keys = Object.keys(sink.properties ?? {});
        return keys.some(key => key.indexOf("bluez") === 0);
    }

    function iconFor() {
        if (muted)
            return Icons.volumeMute;
        const props = ready ? (sink.properties ?? {}) : {};
        const portType = props["port.type"] ?? "";
        const formFactor = props["device.form.factor"] ?? "";
        let icon;
        if (portType === "headphone" || portType === "headphones" || formFactor === "headphones")
            icon = Icons.headphones;
        else if (portType === "hands-free" || portType === "headset" || formFactor === "handsfree" || formFactor === "headset")
            icon = Icons.headset;
        else if (portType === "phone" || portType === "portable" || formFactor === "phone" || formFactor === "handset")
            icon = Icons.phone;
        else if (portType === "car")
            icon = Icons.car;
        else
            icon = volumePercent < 33 ? Icons.volumeLow : (volumePercent < 66 ? Icons.volumeMedium : Icons.volumeHigh);
        return bluetooth ? icon + Icons.bluetooth : icon;
    }

    property QtObject flyout

    implicitWidth: label.implicitWidth
    implicitHeight: 25
    visible: ready

    onActivated: button => {
        if (button === Qt.LeftButton) {
            if (flyout !== null)
                flyout.toggle();
            else
                Runner.run(["pavucontrol"]);
        } else if (button === Qt.MiddleButton)
            Runner.run(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
    }

    onWheeled: up => Runner.run(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", up ? "1%+" : "1%-"])

    Label {
        id: label

        anchors.verticalCenter: parent.verticalCenter
        text: root.muted ? root.iconFor() : root.iconFor() + "  " + root.volumePercent + "%"
    }

    PwObjectTracker {
        objects: Pipewire.nodes.values
    }
}
