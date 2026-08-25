import QtQuick
import Quickshell.Io
import ".."

Tip {
    id: root

    property string state: "down"
    property string essid: ""
    property int signalQuality: 0
    property real frequencyGhz: 0
    property real downBytes: 0
    property real upBytes: 0

    function fmtRate(bytes) {
        if (bytes < 1024)
            return bytes + "B";
        const units = ["KiB", "MiB", "GiB", "TiB"];
        let value = bytes;
        let unit = -1;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        return Math.round(value) + units[unit];
    }

    property QtObject flyout

    implicitWidth: label.implicitWidth
    implicitHeight: 25

    onActivated: button => {
        if (button === Qt.LeftButton) {
            if (flyout !== null)
                flyout.toggle();
            else
                Runner.run(["bash", "-c", "exec \"$HOME/.local/scripts/launch-wifi\""]);
        }
    }

    Label {
        id: label

        anchors.verticalCenter: parent.verticalCenter
        text: {
            if (root.state === "wifi")
                return Icons.wifiLevel(root.signalQuality) + "   " + root.essid;
            if (root.state === "ethernet")
                return Icons.ethernet;
            return Icons.networkDisconnected;
        }
    }

    tip: {
        if (root.state === "wifi")
            return root.essid + " (" + root.frequencyGhz.toFixed(3) + " GHz)\n\u21E3" + fmtRate(root.downBytes) + "  \u21E1" + fmtRate(root.upBytes);
        if (root.state === "ethernet")
            return "\u21E3" + fmtRate(root.downBytes) + "  \u21E1" + fmtRate(root.upBytes);
        return "Disconnected";
    }

    Process {
        id: netReader

        command: ["bash", "-c", `
DEV=$(ip -4 route show default 2>/dev/null | awk '{print $5; exit}')
RX=0; TX=0; FREQ=0; SIGPCT=50; ESSID=""
STATE="down"
if [ -n "$DEV" ]; then
  RX=$(cat "/sys/class/net/$DEV/statistics/rx_bytes" 2>/dev/null || echo 0)
  TX=$(cat "/sys/class/net/$DEV/statistics/tx_bytes" 2>/dev/null || echo 0)
  case "$DEV" in
    wl*)
      STATE="wifi"
      LINK=$(iw dev "$DEV" link 2>/dev/null)
      ESSID=$(printf '%s' "$LINK" | sed -n '/^[[:space:]]*[Ss][Ss][Ii][Dd]:/Is/^[[:space:]]*[Ss][Ss][Ii][Dd]:[[:space:]]*//p')
      DBM=$(printf '%s' "$LINK" | awk '/signal:/ {print int($2)}')
      FREQ=$(printf '%s' "$LINK" | awk '/freq:/ {print $2}')
      SIGPCT=$(( (DBM + 100) * 2 ))
      [ "$SIGPCT" -lt 0 ] && SIGPCT=0
      [ "$SIGPCT" -gt 100 ] && SIGPCT=100
      ;;
    *)
      STATE="ethernet"
      ;;
  esac
fi
PREV="/tmp/otashell-net.stat"
NOW=$(date +%s%N)
RATE_RX=0; RATE_TX=0
if [ -f "$PREV" ]; then
  read -r PRX PTX PTS < "$PREV"
  DT=$(( (NOW - PTS) / 1000000000 ))
  [ "$DT" -le 0 ] && DT=1
  if [ "$PRX" -le "$RX" ]; then RATE_RX=$(( (RX - PRX) / DT )); fi
  if [ "$PTX" -le "$TX" ]; then RATE_TX=$(( (TX - PTX) / DT )); fi
fi
echo "$RX $TX $NOW" > "$PREV"
jq -nc --arg state "$STATE" --arg essid "$ESSID" --argjson signal "$SIGPCT" --argjson freq "\${FREQ%%.*}" --argjson rxb "$RATE_RX" --argjson txb "$RATE_TX" '{state:$state,essid:$essid,signal:$signal,freq:($freq/1000),rxb:$rxb,txb:$txb}'
`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text.trim().split("\n").pop());
                    root.state = data.state;
                    root.essid = data.essid ?? "";
                    root.signalQuality = data.signal ?? 0;
                    root.frequencyGhz = data.freq ?? 0;
                    root.downBytes = data.rxb ?? 0;
                    root.upBytes = data.txb ?? 0;
                } catch (e) {
                }
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        triggeredOnStart: true
        repeat: true
        onTriggered: Runner.restart(netReader)
    }
}
