import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import ".."

Flyout {
    id: root

    popupWidth: 400

    property string wifiState: "disabled"
    property var networks: []
    property var knownNames: []
    property string expandedSsid: ""
    property string password: ""
    property string identityText: ""
    property string statusMessage: ""
    property bool statusError: false
    property string actionSsid: ""
    property string actionKind: ""
    property string failureSsid: ""

    property var info: ({})
    property bool hasRateSample: false
    property real lastRx: 0
    property real lastTx: 0
    property real lastStamp: 0
    property real rxRate: 0
    property real txRate: 0
    property real pingMs: -1
    property real pingLoss: 0
    property bool hasPingSample: false

    property string bandCurrent: ""
    property string bandSelected: "auto"
    property var bandAvailable: []
    property bool bandBusy: false

    property string dnsServers: ""
    property bool dnsBusy: false
    property bool customDnsOpen: false
    property string customDnsText: ""

    property bool showQr: false
    property string qrDataUrl: ""
    property string qrSecurity: ""
    property string qrSsid: ""

    property int selectedIndex: -1

    readonly property bool wifiEnabled: wifiState === "enabled"
    readonly property var sortedNetworks: sortNetworks(networks)
    readonly property var connectedNet: sortedNetworks.find(n => n.inUse) ?? null
    readonly property int connectedSignal: connectedNet !== null ? connectedNet.signal : 0
    readonly property bool hasIface: (info.iface ?? "") !== ""
    readonly property bool canSelectBand: wifiEnabled && bandAvailable.length > 1
    readonly property bool bandPinned: bandSelected !== "auto"

    readonly property string bandSetScript: `
CON=$(nmcli -t -f NAME,TYPE,DEVICE connection show --active 2>/dev/null | awk -F: '$2 ~ /wireless/{print $1; exit}')
[ -n "$CON" ] || exit 1
case "$1" in
  auto) nmcli con mod "$CON" 802-11-wireless.band "" ;;
  2ghz) nmcli con mod "$CON" 802-11-wireless.band bg ;;
  5ghz) nmcli con mod "$CON" 802-11-wireless.band a ;;
  6ghz) nmcli con mod "$CON" 802-11-wireless.band ad ;;
  *) exit 2 ;;
esac
nmcli con up "$CON" >/dev/null 2>&1 || true
`

    readonly property string dnsScript: `
IFACE=$(ip route show default 2>/dev/null | awk '{ for (i=1;i<=NF;i++) if ($i=="dev") { print $(i+1); exit } }')
CON=""
[ -n "$IFACE" ] && CON=$(nmcli -t -f NAME,TYPE,DEVICE connection show --active 2>/dev/null | awk -F: -v d="$IFACE" '$3==d{print $1; exit}')
[ -n "$CON" ] || CON=$(nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | awk -F: '$2!="loopback"{print $1; exit}')
[ -n "$CON" ] || exit 1
if [ "$1" = "DHCP" ]; then
  nmcli con mod "$CON" ipv4.dns "" ipv4.ignore-auto-dns no
else
  nmcli con mod "$CON" ipv4.dns "$2" ipv4.ignore-auto-dns yes
fi
nmcli con up "$CON" >/dev/null 2>&1 || true
`

    function setStatus(message, error) {
        statusMessage = message;
        statusError = error;
        statusTimer.restart();
    }

    function refreshAll() {
        Runner.restart(radioProc);
        Runner.restart(knownProc);
        Runner.restart(scanProc);
    }

    function refreshInfo() {
        Runner.restart(infoProc);
    }

    function isKnown(ssid) {
        return knownNames.indexOf(ssid) >= 0;
    }

    function sortNetworks(rows) {
        return (Array.isArray(rows) ? rows.slice() : []).sort((a, b) => {
            if (a.inUse !== b.inUse)
                return a.inUse ? -1 : 1;
            const ka = isKnown(a.ssid);
            const kb = isKnown(b.ssid);
            if (ka !== kb)
                return ka ? -1 : 1;
            return b.signal - a.signal;
        });
    }

    function wifiSectionTitle(index) {
        if (index < 0 || index >= sortedNetworks.length)
            return "";
        if (isKnown(sortedNetworks[index].ssid)) {
            if (index === 0)
                return "KNOWN NETWORKS";
            return "";
        }
        if (index === 0 || isKnown(sortedNetworks[index - 1].ssid))
            return "OTHER NETWORKS";
        return "";
    }

    function formatBytes(bytes) {
        let n = Number(bytes);
        if (!isFinite(n) || n < 0)
            n = 0;
        if (n < 1024)
            return Math.round(n) + " B";
        if (n < 1024 * 1024)
            return (n / 1024).toFixed(1) + " KB";
        if (n < 1073741824)
            return (n / 1048576).toFixed(1) + " MB";
        return (n / 1073741824).toFixed(2) + " GB";
    }

    function formatPingLatency() {
        if (!hasPingSample)
            return "--";
        if (pingMs < 0)
            return "Timeout";
        return (pingMs > 0 && pingMs < 10 ? pingMs.toFixed(1) : Math.round(pingMs)) + " ms";
    }

    function formatPacketLoss() {
        if (!hasPingSample)
            return "--";
        return Math.round(pingLoss) + "%";
    }

    function copyText(label, value) {
        const escaped = String(value).replace(/'/g, "'\\''");
        Runner.run(["bash", "-c", "printf %s '" + escaped + "' | wl-copy"]);
        setStatus("Copied " + label, false);
    }

    function connectTo(ssid, psw) {
        expandedSsid = "";
        password = "";
        actionSsid = ssid;
        actionKind = "connect";
        const cmd = ["nmcli", "--wait", "15", "device", "wifi", "connect", ssid];
        if (psw !== "") {
            cmd.push("password");
            cmd.push(psw);
        }
        connectProc.command = cmd;
        Runner.restart(connectProc);
    }

    function connectEnterprise(ssid, identity, psw) {
        expandedSsid = "";
        identityText = "";
        password = "";
        actionSsid = ssid;
        actionKind = "connect";
        const script = [
            "nmcli connection add type wifi con-name \"$1\" ssid \"$1\"",
            "wifi-sec.key-mgmt wpa-eap",
            "802-1x.eap peap 802-1x.phase2-auth mschapv2",
            "802-1x.identity \"$2\" 802-1x.password \"$3\"",
            "&& nmcli --wait 15 connection up \"$1\""
        ].join(" ");
        connectProc.command = ["bash", "-c", script, "nmcli-eap", ssid, identity, psw];
        Runner.restart(connectProc);
    }

    function disconnectCurrent() {
        actionSsid = connectedNet !== null ? connectedNet.ssid : "";
        actionKind = "disconnect";
        Runner.restart(disconnectProc);
    }

    function forgetNetwork(ssid) {
        actionSsid = ssid;
        actionKind = "forget";
        forgetProc.command = ["nmcli", "connection", "delete", ssid];
        Runner.restart(forgetProc);
    }

    function activateRow(net) {
        if (!net)
            return;
        if (net.inUse) {
            disconnectCurrent();
            return;
        }
        if (!net.secured || isKnown(net.ssid)) {
            connectTo(net.ssid, "");
            return;
        }
        expandedSsid = expandedSsid === net.ssid ? "" : net.ssid;
        password = "";
        identityText = "";
    }

    function rowStatus(ssid, inUse) {
        if (actionSsid === ssid && actionKind === "connect")
            return ["Connecting\u2026", Theme.popupText];
        if (actionSsid === ssid && actionKind === "disconnect")
            return ["Disconnecting\u2026", Theme.popupText];
        if (actionSsid === ssid && actionKind === "forget")
            return ["Forgetting\u2026", Theme.popupText];
        if (failureSsid === ssid)
            return ["Failed", Theme.criticalColor];
        if (inUse)
            return ["Connected", Theme.popupMuted];
        return ["", Theme.popupMuted];
    }

    function bandLabel(band) {
        if (band === "auto")
            return "Auto";
        if (!band)
            return "";
        return band.replace("ghz", "ghz").replace("2ghz", "2.4ghz");
    }

    function currentDnsProvider() {
        const servers = dnsServers.trim();
        if (servers === "")
            return "DHCP";
        if (servers.includes("1.1.1.1"))
            return "Cloudflare";
        if (servers.includes("8.8.8.8"))
            return "Google";
        return "Custom";
    }

    function setDns(provider, servers) {
        if (provider === "Custom") {
            customDnsOpen = true;
            customDnsInput.forceActiveFocus();
            return;
        }
        customDnsOpen = false;
        dnsBusy = true;
        dnsApplyProc.command = ["bash", "-c", dnsScript, "prov", provider];
        if (servers !== "")
            dnsApplyProc.command.push(servers);
        Runner.restart(dnsApplyProc);
    }

    function applyCustomDns() {
        const servers = customDnsText.trim();
        if (servers === "")
            return;
        customDnsOpen = false;
        customDnsText = "";
        dnsBusy = true;
        dnsApplyProc.command = ["bash", "-c", dnsScript, "prov", "Custom", servers];
        Runner.restart(dnsApplyProc);
    }

    function setBand(band) {
        bandBusy = true;
        bandSetProc.command = ["bash", "-c", bandSetScript, "band", band];
        bandSetProc.targetBand = band;
        Runner.restart(bandSetProc);
    }

    function loadQr() {
        showQr = true;
        Runner.restart(qrProc);
    }

    function toggleQr() {
        if (showQr) {
            showQr = false;
            qrDataUrl = "";
        } else {
            loadQr();
        }
    }

    function moveSelection(delta) {
        if (!wifiEnabled || sortedNetworks.length === 0)
            return;
        let next = selectedIndex + delta;
        next = Math.max(0, Math.min(sortedNetworks.length - 1, next));
        selectedIndex = next;
        networkList.positionViewAtIndex(next, ListView.Contain);
    }

    onKeyPressed: event => {
        if (!wifiEnabled)
            return;
        if (event.key === Qt.Key_J)
            moveSelection(1);
        else if (event.key === Qt.Key_K)
            moveSelection(-1);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (selectedIndex >= 0 && selectedIndex < sortedNetworks.length)
                activateRow(sortedNetworks[selectedIndex]);
        }
    }

    onOpenChanged: {
        if (open) {
            statusMessage = "";
            statusError = false;
            expandedSsid = "";
            password = "";
            identityText = "";
            customDnsOpen = false;
            customDnsText = "";
            showQr = false;
            qrDataUrl = "";
            selectedIndex = -1;
            hasRateSample = false;
            hasPingSample = false;
            refreshAll();
            refreshInfo();
            Runner.restart(bandProc);
            Runner.restart(dnsReadProc);
            pingTimer.restart();
        } else {
            password = "";
            qrDataUrl = "";
        }
    }

    component SectionHeader: Label {
        color: Theme.popupMuted
        font.pixelSize: 10
        font.bold: true
        font.letterSpacing: 1.2
        topPadding: 2
    }

    component InfoLabel: Label {
        color: Theme.popupMuted
        font.pixelSize: 10
    }

    component DetailValue: Label {
        font.pixelSize: 11
        elide: Text.ElideRight
    }

    component PillButton: Rectangle {
        id: pill

        required property string label
        property bool active: false
        property bool dimmed: false
        signal activated()

        property bool hovered: false

        implicitHeight: 26
        radius: Theme.popupRadius - 3
        color: active ? Qt.alpha(Theme.popupText, 0.14) : hovered ? Qt.alpha(Theme.popupText, 0.07) : Qt.alpha(Theme.popupText, 0.04)
        opacity: dimmed ? 0.55 : 1
        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }

        Row {
            anchors.centerIn: parent
            spacing: 5

            Label {
                text: pill.label
                font.pixelSize: 11
                font.bold: pill.active
                color: Theme.popupText
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: pill.hovered = containsMouse
            onClicked: pill.activated()
        }
    }

    RowLayout {
        Layout.fillWidth: true

        Label {
            id: heroIcon

            text: connectedNet !== null ? Icons.wifiLevel(connectedSignal) : Icons.networkDisconnected
            font.pixelSize: 24
        }

        ColumnLayout {
            spacing: 2
            Layout.fillWidth: true

            Label {
                property string title: {
                    if (connectedNet !== null)
                        return connectedNet.ssid;
                    if ((root.info.type ?? "") === "ethernet")
                        return "Ethernet";
                    return "Wi-Fi";
                }
                property string detail: (root.info.type ?? "") === "ethernet" && (root.info.speed ?? "") !== "" ? root.info.speed + "mbit" : ""

                text: detail !== "" ? title + " (" + detail + ")" : title
                font.pixelSize: 14
                font.bold: true
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Label {
                text: connectedNet !== null ? "CONNECTED" : (wifiEnabled ? "NOT CONNECTED" : "WI-FI OFF")
                color: Theme.popupMuted
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 1.2
            }
        }

        Chip {
            glyph: Icons.qrcode
            visible: connectedNet !== null
            onActivated: button => root.toggleQr()
        }

        ToggleSwitch {
            checked: root.wifiEnabled
            busy: toggleProc.running || toggleDelay.running
            onToggled: () => {
                toggleProc.command = ["nmcli", "radio", "wifi", checked ? "off" : "on"];
                Runner.restart(toggleProc);
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: showQr && qrDataUrl !== "" ? qrCard.height : 0
        color: "transparent"
        clip: true
        Behavior on implicitHeight {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        ColumnLayout {
            id: qrCard

            width: parent.width
            spacing: 6

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 216
                height: 216
                radius: 8
                color: "white"

                Image {
                    anchors.fill: parent
                    anchors.margins: 6
                    source: root.qrDataUrl
                    fillMode: Image.PreserveAspectFit
                    mipmap: true
                    visible: root.qrDataUrl !== ""
                }
            }

            Label {
                text: qrSsid + " \u00b7 " + (qrSecurity === "nopass" ? "OPEN" : qrSecurity)
                visible: qrSsid !== ""
                color: Theme.popupMuted
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 1.2
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 4
        visible: root.hasIface

        GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: 14
            rowSpacing: 5

            InfoLabel {
                text: "Ping"
            }

            DetailValue {
                text: root.formatPingLatency()
                color: root.pingLoss > 0 ? Theme.criticalColor : Theme.popupText
            }

            InfoLabel {
                text: "Packet Loss"
            }

            DetailValue {
                text: root.formatPacketLoss()
                color: root.pingLoss > 0 ? Theme.criticalColor : Theme.popupText
            }

            InfoLabel {
                text: "Receiving"
            }

            DetailValue {
                text: root.hasRateSample ? root.formatBytes(root.rxRate) + "/s" : "--"
            }

            InfoLabel {
                text: "Sending"
            }

            DetailValue {
                text: root.hasRateSample ? root.formatBytes(root.txRate) + "/s" : "--"
            }

            InfoLabel {
                text: "Downloaded"
            }

            DetailValue {
                text: root.hasIface ? root.formatBytes(root.info.rx ?? 0) : "--"
            }

            InfoLabel {
                text: "Uploaded"
            }

            DetailValue {
                text: root.hasIface ? root.formatBytes(root.info.tx ?? 0) : "--"
            }

            InfoLabel {
                text: "IP Address"
            }

            DetailValue {
                text: root.info.ip ?? "--"

                MouseArea {
                    anchors.fill: parent
                    cursorShape: (root.info.ip ?? "") !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
                    enabled: (root.info.ip ?? "") !== ""
                    onClicked: root.copyText("IP address", root.info.ip)
                }
            }

            InfoLabel {
                text: "Gateway"
            }

            DetailValue {
                text: root.info.gateway ?? "--"

                MouseArea {
                    anchors.fill: parent
                    cursorShape: (root.info.gateway ?? "") !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
                    enabled: (root.info.gateway ?? "") !== ""
                    onClicked: root.copyText("gateway", root.info.gateway)
                }
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8
        visible: root.canSelectBand

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Qt.alpha(Theme.popupText, 0.15)
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: Math.max(bandHeader.implicitHeight, bandAutoRow.implicitHeight)

            SectionHeader {
                id: bandHeader

                text: root.bandPinned ? "WI-FI BAND" : "WI-FI BAND: " + root.bandLabel(root.bandCurrent).toUpperCase()
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
            }

            Row {
                id: bandAutoRow

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                SectionHeader {
                    id: bandAutoLabel

                    text: "AUTOMATIC"
                    anchors.verticalCenter: parent.verticalCenter
                }

                ToggleSwitch {
                    trackHeight: 12
                    trackWidth: 24
                    knobSize: 9
                    checked: !root.bandPinned
                    busy: root.bandBusy
                    onToggled: () => {
                        if (!checked)
                            root.setBand("auto");
                        else
                            root.setBand(root.bandCurrent === "" ? "5ghz" : root.bandCurrent);
                    }
                }
            }
        }

        Row {
            id: bandRow

            Layout.fillWidth: true
            spacing: 6
            visible: root.bandPinned
            height: visible ? implicitHeight : 0
            Behavior on height {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }

            readonly property int count: root.bandAvailable.length
            readonly property real cellWidth: count > 0 ? (width - spacing * (count - 1)) / count : width

            Repeater {
                model: root.bandAvailable

                delegate: PillButton {
                    required property var modelData
                    required property int index

                    label: root.bandLabel(modelData)
                    active: root.bandSelected === modelData
                    width: bandRow.cellWidth
                    onActivated: () => root.setBand(modelData)
                }
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8
        visible: root.hasIface && !root.dnsBusy

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Qt.alpha(Theme.popupText, 0.15)
        }

        SectionHeader {
            text: "DNS PROVIDER"
        }

        Row {
            id: dnsRow

            Layout.fillWidth: true
            spacing: 6

            readonly property int count: 4
            readonly property real cellWidth: (width - spacing * (count - 1)) / count

            Repeater {
                model: ["DHCP", "Cloudflare", "Google", "Custom"]

                delegate: PillButton {
                    required property var modelData
                    required property int index

                    label: modelData
                    active: root.currentDnsProvider() === modelData
                    width: dnsRow.cellWidth
                    onActivated: () => root.setDns(modelData, "")
                }
            }
        }

        Rectangle {
            visible: root.customDnsOpen
            Layout.fillWidth: true
            implicitHeight: 30
            radius: 6
            color: Qt.alpha(Theme.popupText, 0.06)
            border.color: Qt.alpha(Theme.popupText, 0.25)
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.margins: 5
                spacing: 6

                TextInput {
                    id: customDnsInput

                    Layout.fillWidth: true
                    color: Theme.popupText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    onTextEdited: root.customDnsText = text

                    Label {
                        text: "DNS servers (space separated)"
                        color: Theme.popupMuted
                        visible: customDnsInput.text === "" && !customDnsInput.activeFocus
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Keys.onEscapePressed: {
                        root.customDnsOpen = false;
                        customDnsInput.text = "";
                        root.customDnsText = "";
                    }
                    onAccepted: root.applyCustomDns()
                }

                Chip {
                    glyph: Icons.check
                    onActivated: button => root.applyCustomDns()
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Qt.alpha(Theme.popupText, 0.15)
    }

    SectionHeader {
        text: scanning ? "SCANNING WI-FI\u2026" : "WI-FI NETWORKS"
        visible: root.wifiEnabled

        readonly property bool scanning: scanProc.running
    }

    ListView {
        id: networkList

        Layout.fillWidth: true
        visible: root.wifiEnabled && root.sortedNetworks.length > 0
        height: Math.min(contentHeight, 240)
        spacing: 4
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        model: root.wifiEnabled ? root.sortedNetworks : []
        currentIndex: root.selectedIndex
        onCurrentIndexChanged: if (currentIndex >= 0)
            positionViewAtIndex(currentIndex, ListView.Contain)

        delegate: Item {
            id: rowRoot

            required property var modelData
            required property int index
            readonly property bool expanded: root.expandedSsid === modelData.ssid
            readonly property bool isSelected: root.selectedIndex === index
            readonly property var status: root.rowStatus(modelData.ssid, modelData.inUse)
            readonly property bool busy: root.actionSsid === modelData.ssid && root.actionKind !== ""
            readonly property bool canForget: root.isKnown(modelData.ssid) && !modelData.inUse
            readonly property bool enterprise: modelData.enterprise ?? false

            width: networkList.width
            implicitHeight: rowBody.height + (expanded ? expandBox.height + 4 : 0)

            onExpandedChanged: {
                if (expanded) {
                    passInput.text = root.password;
                    entPassInput.text = root.password;
                    identInput.text = root.identityText;
                    if (enterprise)
                        identInput.forceActiveFocus();
                    else
                        passInput.forceActiveFocus();
                }
            }

            Timer {
                interval: 2000
                running: root.failureSsid === rowRoot.modelData.ssid
                onTriggered: {
                    if (!rowRoot.expanded)
                        root.failureSsid = "";
                    else if (rowRoot.enterprise)
                        identInput.forceActiveFocus();
                    else
                        passInput.forceActiveFocus();
                }
            }

            Rectangle {
                anchors.fill: rowBody.parent
                radius: 6
                color: rowArea.containsMouse || rowRoot.expanded || rowRoot.isSelected ? Qt.alpha(Theme.popupText, 0.08) : "transparent"
                border.color: modelData.inUse ? Qt.alpha(Theme.popupText, 0.35) : "transparent"
                border.width: 1
            }

            Item {
                id: rowBody

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 4
                anchors.rightMargin: 4
                height: Math.max(rowIcon.implicitHeight, rowInfo.implicitHeight) + 10

                Label {
                    id: rowIcon

                    text: Icons.wifiLevel(modelData.signal)
                    font.pixelSize: 14
                    color: rowRoot.status[1]
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                }

                Column {
                    id: rowInfo

                    spacing: 1
                    anchors.left: rowIcon.right
                    anchors.leftMargin: 10
                    anchors.right: rowRight.left
                    anchors.rightMargin: rowRight.visible ? 8 : 0
                    anchors.verticalCenter: parent.verticalCenter

                    Label {
                        text: modelData.ssid
                        elide: Text.ElideRight
                        width: parent.width
                    }

                    Label {
                        text: rowRoot.status[0]
                        visible: rowRoot.status[0] !== ""
                        height: visible ? implicitHeight : 0
                        color: rowRoot.status[1]
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }

                Row {
                    id: rowRight

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Label {
                        text: Icons.close
                        font.pixelSize: 11
                        color: Theme.popupMuted
                        visible: rowRoot.canForget && !rowRoot.busy && rowArea.containsMouse
                        anchors.verticalCenter: parent.verticalCenter

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.forgetNetwork(rowRoot.modelData.ssid)
                        }
                    }

                    Label {
                        id: lockGlyph

                        text: modelData.inUse ? Icons.check : (modelData.secured ? Icons.lock : "")
                        font.pixelSize: 11
                        color: Theme.popupMuted
                        visible: text !== ""
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            MouseArea {
                id: rowArea

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: rowBody.height
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                enabled: !rowRoot.busy
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) {
                        if (rowRoot.canForget)
                            root.forgetNetwork(rowRoot.modelData.ssid);
                        return;
                    }
                    root.activateRow(rowRoot.modelData);
                }
            }

            Rectangle {
                id: expandBox

                visible: rowRoot.expanded
                anchors.top: rowArea.bottom
                anchors.topMargin: 4
                anchors.left: parent.left
                anchors.right: parent.right
                implicitHeight: rowRoot.enterprise ? 64 : 30
                radius: 6
                color: Qt.alpha(Theme.popupText, 0.06)
                border.color: Qt.alpha(Theme.popupText, 0.25)
                border.width: 1

                ColumnLayout {
                    visible: rowRoot.enterprise
                    anchors.fill: parent
                    anchors.margins: 5
                    spacing: 5

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        TextInput {
                            id: identInput

                            Layout.fillWidth: true
                            color: Theme.popupText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true

                            Label {
                                text: "Identity"
                                color: Theme.popupMuted
                                visible: identInput.text === "" && !identInput.activeFocus
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            onTextChanged: root.identityText = text
                            Keys.onEscapePressed: {
                                root.expandedSsid = "";
                                root.identityText = "";
                                root.password = "";
                            }
                            onAccepted: passInput.forceActiveFocus()
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        TextInput {
                            id: entPassInput

                            Layout.fillWidth: true
                            color: Theme.popupText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            echoMode: TextInput.Password
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true

                            Label {
                                text: "Passphrase"
                                color: Theme.popupMuted
                                visible: entPassInput.text === "" && !entPassInput.activeFocus
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            onTextChanged: root.password = text
                            Keys.onEscapePressed: {
                                root.expandedSsid = "";
                                root.identityText = "";
                                root.password = "";
                            }
                            onAccepted: () => {
                                if (root.identityText.length > 0)
                                    root.connectEnterprise(rowRoot.modelData.ssid, root.identityText, root.password);
                            }
                        }

                        Chip {
                            glyph: Icons.check
                            onActivated: () => {
                                if (root.identityText.length > 0)
                                    root.connectEnterprise(rowRoot.modelData.ssid, root.identityText, root.password);
                            }
                        }
                    }
                }

                RowLayout {
                    visible: !rowRoot.enterprise
                    anchors.fill: parent
                    anchors.margins: 5
                    spacing: 6

                    TextInput {
                        id: passInput

                        Layout.fillWidth: true
                        color: Theme.popupText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        echoMode: TextInput.Password
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true

                        Label {
                            text: "Passphrase"
                            color: Theme.popupMuted
                            visible: passInput.text === "" && !passInput.activeFocus
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        onTextChanged: root.password = text
                        Keys.onEscapePressed: {
                            root.expandedSsid = "";
                            root.password = "";
                        }
                        onAccepted: root.connectTo(rowRoot.modelData.ssid, root.password)
                    }

                    Chip {
                        glyph: Icons.check
                        onActivated: button => root.connectTo(rowRoot.modelData.ssid, root.password)
                    }
                }
            }
        }
    }

    Label {
        text: root.wifiEnabled ? (root.actionKind === "" ? "No networks found" : "") : "Wi-Fi is off"
        color: Theme.popupMuted
        font.pixelSize: 10
        visible: root.wifiEnabled ? (root.sortedNetworks.length === 0 && root.actionKind === "") : true
    }

    Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Qt.alpha(Theme.popupText, 0.15)
    }

    RowLayout {
        Layout.fillWidth: true

        Label {
            text: root.dnsBusy ? "Applying DNS settings\u2026" : root.bandBusy ? "Switching band\u2026 reconnecting\u2026" : root.statusMessage
            color: root.statusError ? Theme.criticalColor : Theme.popupMuted
            font.pixelSize: 10
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Chip {
            glyph: Icons.refresh
            onActivated: button => {
                root.statusMessage = "";
                root.refreshAll();
                root.refreshInfo();
                Runner.restart(bandProc);
                Runner.restart(dnsReadProc);
            }
        }
    }

    Timer {
        id: statusTimer

        interval: 4000
        onTriggered: {
            root.statusMessage = "";
            root.statusError = false;
        }
    }

    Timer {
        id: failureTimer

        interval: 2000
        onTriggered: root.failureSsid = ""
    }

    Timer {
        id: scanTimer

        interval: 10000
        repeat: true
        running: root.open && root.wifiEnabled
        onTriggered: Runner.restart(scanProc)
    }

    Timer {
        id: toggleDelay

        interval: 800
        onTriggered: {
            root.statusMessage = "";
            root.refreshAll();
            root.refreshInfo();
        }
    }

    Timer {
        id: infoTimer

        interval: 3000
        repeat: true
        running: root.open
        onTriggered: root.refreshInfo()
    }

    Timer {
        id: pingTimer

        interval: 2500
        repeat: true
        running: root.open && root.hasIface
        onTriggered: Runner.restart(pingProc)
    }

    Process {
        id: radioProc

        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector {
            onStreamFinished: root.wifiState = text.trim() === "enabled" ? "enabled" : "disabled"
        }
    }

    Process {
        id: knownProc

        command: ["bash", "-c", "nmcli -t -f NAME,TYPE connection show 2>/dev/null | awk -F: '$2==\"802-11-wireless\"{print $1}'"]
        stdout: StdioCollector {
            onStreamFinished: root.knownNames = text.trim().length > 0 ? text.trim().split("\n") : []
        }
    }

    Process {
        id: scanProc

        command: ["bash", "-c", `
nmcli -t -f SECURITY,SIGNAL,IN-USE,SSID device wifi list --rescan auto 2>/dev/null | awk -F: '{sec=$1; sig=$2; used=$3; ssid=""; for (i=4; i <= NF; i++) ssid = ssid (i > 4 ? ":" : "") $i; gsub(/\\\\/, "", ssid); if (ssid != "") printf "%s\\t%s\\t%s\\t%s\\n", used, sig, sec, ssid}' | jq -Rsc 'split("\\n")[:-1] | map(split("\\t")) | map({inUse:(.[0]=="*"), signal:(.[1]|tonumber), secured:(.[2]!=""), enterprise:(.[2]|test("802.1X")), ssid:.[3]}) | sort_by(-.signal)'
`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text.trim().split("\n").pop());
                    root.networks = Array.isArray(data) ? data : [];
                } catch (e) {
                    root.networks = [];
                }
            }
        }
    }

    Process {
        id: infoProc

        command: ["bash", "-c", `
IFACE=\$(ip route show default 2>/dev/null | awk '{ for (i=1;i<=NF;i++) if (\$i=="dev") { print \$(i+1); exit } }')
[ -n "\$IFACE" ] || exit 0
TYPE=ethernet
if nmcli -t -f TYPE,DEVICE device status 2>/dev/null | awk -F: -v d="\$IFACE" '\$2==d{print \$1}' | grep -q wifi; then TYPE=wifi; fi
CON=""
if [ "\$TYPE" = "wifi" ]; then
  CON=\$(nmcli -t -f NAME,TYPE,DEVICE connection show --active 2>/dev/null | awk -F: -v d="\$IFACE" '\$2 ~ /wireless/ && \$3==d{print \$1; exit}')
fi
[ -n "\$CON" ] || CON=\$(nmcli -t -f NAME,TYPE,DEVICE connection show --active 2>/dev/null | awk -F: -v d="\$IFACE" '\$3==d{print \$1; exit}')
SSID=""
if [ -n "\$CON" ]; then SSID=\$(nmcli -g 802-11-wireless.ssid connection show "\$CON" 2>/dev/null || true); fi
FREQ=\$(iw dev "\$IFACE" link 2>/dev/null | awk '/freq:/ { print \$2; exit }')
IP=\$(ip -4 addr show "\$IFACE" 2>/dev/null | awk '/inet / { split(\$2,a,"/"); print a[1]; exit }')
GW=\$(ip route show default 2>/dev/null | awk '{ for (i=1;i<=NF;i++) if (\$i=="via") { print \$(i+1); exit } }')
RX=\$(cat /sys/class/net/"\$IFACE"/statistics/rx_bytes 2>/dev/null || echo 0)
TX=\$(cat /sys/class/net/"\$IFACE"/statistics/tx_bytes 2>/dev/null || echo 0)
printf 'iface\t%s\ntype\t%s\ncon\t%s\nssid\t%s\nfreq\t%s\nip\t%s\ngateway\t%s\nrx\t%s\ntx\t%s\n' "\$IFACE" "\$TYPE" "\$CON" "\$SSID" "\$FREQ" "\$IP" "\$GW" "\$RX" "\$TX"
`]
        stdout: StdioCollector {
            onStreamFinished: {
                const next = {};
                const lines = text.trim().split("\n");
                for (const line of lines) {
                    const idx = line.indexOf("\t");
                    if (idx > 0)
                        next[line.slice(0, idx)] = line.slice(idx + 1);
                }
                if ((next.iface ?? "") === "")
                    return;
                const stamp = Date.now();
                const rx = parseFloat(next.rx ?? "0") || 0;
                const tx = parseFloat(next.tx ?? "0") || 0;
                if (root.hasRateSample && root.info.iface === next.iface && stamp > root.lastStamp) {
                    const dt = (stamp - root.lastStamp) / 1000;
                    root.rxRate = Math.max(0, rx - root.lastRx) / dt;
                    root.txRate = Math.max(0, tx - root.lastTx) / dt;
                }
                root.lastRx = rx;
                root.lastTx = tx;
                root.lastStamp = stamp;
                root.hasRateSample = true;
                root.info = next;
            }
        }
    }

    Process {
        id: pingProc

        command: ["bash", "-c", "out=$(ping -c 1 -W 2 1.1.1.1 2>&1); ms=$(printf '%s' \"$out\" | sed -n 's/.*time=\\([0-9.]*\\).*/\\1/p'); loss=$(printf '%s' \"$out\" | sed -n 's/.* \\([0-9.]*\\)% packet loss.*/\\1/p'); printf '%s\\t%s\\n' \"\${ms:-}\" \"\${loss:-100}\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split("\t");
                root.hasPingSample = true;
                if (parts[0] !== undefined && parts[0] !== "" && isFinite(parseFloat(parts[0]))) {
                    root.pingMs = parseFloat(parts[0]);
                    root.pingLoss = 0;
                } else {
                    root.pingMs = -1;
                    root.pingLoss = parts[1] !== undefined && parts[1] !== "" ? parseFloat(parts[1]) : 100;
                }
            }
        }
    }

    Process {
        id: bandProc

        command: ["bash", "-c", `
band_of_freq() { awk -v f="$1" 'BEGIN { f=int(f); if (f>=2400 && f<2500) print "2ghz"; else if (f>=4900 && f<5925) print "5ghz"; else if (f>=5925 && f<7125) print "6ghz"; else print "" }'; }
IFACE=$(ip route show default 2>/dev/null | awk '{ for (i=1;i<=NF;i++) if ($i=="dev") { print $(i+1); exit } }')
[ -n "$IFACE" ] || exit 0
CON=$(nmcli -t -f NAME,TYPE,DEVICE connection show --active 2>/dev/null | awk -F: -v d="$IFACE" '$2 ~ /wireless/ && $3==d{print $1; exit}')
CURRENT=""
FREQ=$(iw dev "$IFACE" link 2>/dev/null | awk '/freq:/ { print $2; exit }')
[ -n "$FREQ" ] && CURRENT=$(band_of_freq "$FREQ")
SELECTED="auto"
if [ -n "$CON" ]; then
  SETTING=$(nmcli -g 802-11-wireless.band connection show "$CON" 2>/dev/null || true)
  case "$SETTING" in a) SELECTED="5ghz";; bg) SELECTED="2ghz";; ad) SELECTED="6ghz";; esac
fi
AVAIL=""
declare -A SEEN=()
while read -r F; do
  B=$(band_of_freq "$F")
  [ -n "$B" ] || continue
  [ -n "\${SEEN[$B]-}" ] && continue
  SEEN[$B]=1
  AVAIL="$AVAIL $B"
done < <(nmcli -t -f FREQ dev wifi list 2>/dev/null | tr -d ' MHz')
printf 'band\t%s\nselected\t%s\navailable\t%s\n' "$CURRENT" "$SELECTED" "\${AVAIL# }"
`]
        stdout: StdioCollector {
            onStreamFinished: {
                const values = {};
                for (const line of text.trim().split("\n")) {
                    const idx = line.indexOf("\t");
                    if (idx > 0)
                        values[line.slice(0, idx)] = line.slice(idx + 1);
                }
                root.bandCurrent = values.band ?? "";
                root.bandSelected = values.selected ?? "auto";
                root.bandAvailable = (values.available ?? "").trim().length > 0 ? (values.available ?? "").trim().split(" ") : [];
            }
        }
    }

    Process {
        id: bandSetProc

        property string targetBand: ""

        stdout: StdioCollector {
        }

        onExited: code => {
            root.bandBusy = false;
            if (code === 0)
                root.setStatus(targetBand === "auto" ? "Band selection set to automatic" : "Band pinned to " + targetBand, false);
            else
                root.setStatus("Could not change band", true);
            Runner.restart(bandProc);
            root.refreshInfo();
        }
    }

    Process {
        id: dnsReadProc

        command: ["bash", "-c", `
IFACE=$(ip route show default 2>/dev/null | awk '{ for (i=1;i<=NF;i++) if ($i=="dev") { print $(i+1); exit } }')
CON=""
[ -n "$IFACE" ] && CON=$(nmcli -t -f NAME,TYPE,DEVICE connection show --active 2>/dev/null | awk -F: -v d="$IFACE" '$3==d{print $1; exit}')
[ -n "$CON" ] || CON=$(nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | awk -F: '$2!="loopback"{print $1; exit}')
[ -n "$CON" ] || exit 0
nmcli -g ipv4.dns connection show "$CON" 2>/dev/null | tr ',' ' '
`]
        stdout: StdioCollector {
            onStreamFinished: root.dnsServers = text.trim()
        }
    }

    Process {
        id: dnsApplyProc

        stdout: StdioCollector {
        }

        onExited: code => {
            root.dnsBusy = false;
            root.setStatus(code === 0 ? "DNS applied" : "Could not set DNS", code !== 0);
            Runner.restart(dnsReadProc);
            root.refreshInfo();
        }
    }

    Process {
        id: qrProc

        command: ["bash", "-c", `
IFACE=$(ip route show default 2>/dev/null | awk '{ for (i=1;i<=NF;i++) if ($i=="dev") { print $(i+1); exit } }')
[ -n "$IFACE" ] || exit 1
CON=$(nmcli -t -f NAME,TYPE,DEVICE connection show --active 2>/dev/null | awk -F: -v d="$IFACE" '$2 ~ /wireless/ && $3==d{print $1; exit}')
[ -n "$CON" ] || CON=$(nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | awk -F: '$2 ~ /wireless/{print $1; exit}')
[ -n "$CON" ] || exit 1
SSID=$(nmcli -g 802-11-wireless.ssid connection show "$CON" 2>/dev/null || true)
PSK=$(nmcli -s -g 802-11-wireless-security.psk connection show "$CON" 2>/dev/null || true)
SEC="nopass"
KM=$(nmcli -g 802-11-wireless-security.key-mgmt connection show "$CON" 2>/dev/null || true)
case "$KM" in sae*) SEC="WPA";; esac
[ -n "$PSK" ] && SEC="WPA"
PAYLOAD="WIFI:T:\${SEC};S:\${SSID};"
[ -n "$PSK" ] && PAYLOAD="\${PAYLOAD}P:\${PSK};"
PAYLOAD="\${PAYLOAD};;"
printf 'meta\t%s\t%s\n' "$SEC" "$SSID"
qrencode -t PNG -s 6 -m 2 -o - "$PAYLOAD" 2>/dev/null | base64 -w 0
exit 0
`]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(line => line !== "");
                if (lines.length < 2 || lines[0].indexOf("meta\t") !== 0) {
                    root.setStatus("Could not read connection credentials", true);
                    return;
                }
                const meta = lines.shift().split("\t");
                root.qrSecurity = meta[1] ?? "";
                root.qrSsid = meta.slice(2).join("\t");
                const b64 = lines.join("").trim();
                if (b64.length === 0) {
                    root.setStatus("Could not render QR code", true);
                    return;
                }
                root.qrDataUrl = "data:image/png;base64," + b64;
            }
        }
    }

    Process {
        id: connectProc

        stdout: StdioCollector {
        }

        onExited: code => {
            const ssid = root.actionSsid;
            root.actionKind = "";
            root.actionSsid = "";
            if (code === 0) {
                root.setStatus("Connected to " + ssid, false);
                root.password = "";
                root.refreshAll();
                root.refreshInfo();
            } else {
                root.failureSsid = ssid;
                root.setStatus("Connection failed", true);
                root.refreshAll();
                failureTimer.restart();
            }
        }
    }

    Process {
        id: disconnectProc

        command: ["bash", "-c", "DEV=$(nmcli -t -f DEVICE,TYPE,STATE device status 2>/dev/null | awk -F: '$2==\"wifi\" && $3==\"connected\"{print $1; exit}'); [ -n \"$DEV\" ] && nmcli device disconnect \"$DEV\""]
        stdout: StdioCollector {
        }

        onExited: code => {
            root.actionKind = "";
            root.actionSsid = "";
            root.setStatus(code === 0 ? "Disconnected" : "Disconnect failed", code !== 0);
            root.refreshAll();
            root.refreshInfo();
        }
    }

    Process {
        id: forgetProc

        command: ["nmcli", "connection", "delete", ""]
        stdout: StdioCollector {
        }

        onExited: code => {
            const ssid = root.actionSsid;
            root.actionKind = "";
            root.actionSsid = "";
            root.setStatus(code === 0 ? "Forgot " + ssid : "Could not forget " + ssid, code !== 0);
            root.refreshAll();
        }
    }

    Process {
        id: toggleProc

        stdout: StdioCollector {
        }

        onExited: code => {
            if (code !== 0)
                root.setStatus("Failed to change Wi-Fi state", true);
            toggleDelay.restart();
        }
    }
}
