import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import ".."

Flyout {
    id: root

    popupWidth: 400

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property var nodes: Pipewire.nodes ? Pipewire.nodes.values : []
    readonly property var mprisPlayers: Mpris.players ? Mpris.players.values : []

    readonly property var activeMediaPlayer: {
        const playing = mprisPlayers.filter(p => p && p.isPlaying && !mprisPlayerIsProxy(p));
        if (playing.length > 0)
            return playing[0];
        const playingProxy = mprisPlayers.filter(p => p && p.isPlaying);
        if (playingProxy.length > 0)
            return playingProxy[0];
        return null;
    }

    readonly property var candidateSinks: {
        const list = [];
        for (const n of nodes) {
            if (n && n.isSink && !n.isStream)
                list.push(n);
        }
        return list;
    }

    readonly property var candidateSources: {
        const list = [];
        for (const n of nodes) {
            if (n && !n.isSink && !n.isStream && isAudioSource(n)) {
                if ((n.name ?? "") === "quickshell")
                    continue;
                list.push(n);
            }
        }
        return list;
    }

    readonly property var candidateStreams: {
        const list = [];
        for (const n of nodes) {
            if (!n || !n.isStream || !isPlaybackStream(n))
                continue;
            if (String(n.name ?? "").indexOf("qshell_speaker_tuning") === 0)
                continue;
            list.push(n);
        }
        return list;
    }

    function isPlaybackStream(node) {
        if (!node || !node.isStream)
            return false;
        if (node.isSink === true)
            return true;
        const mediaClass = String(node.type ?? "");
        return mediaClass.includes("Stream/Output/Audio") || mediaClass.includes("AudioOutStream") || mediaClass.includes("Output");
    }

    function isAudioSource(node) {
        if (!node)
            return false;
        if (node.audio)
            return true;
        const mediaClass = String(node.type ?? "");
        return mediaClass.includes("Audio/Source") || mediaClass.includes("AudioSource") || mediaClass.includes("Source");
    }

    property var cachedAudioSinks: []
    property var cachedAudioSources: []

    readonly property var rawAudioSinks: {
        const list = [];
        for (const n of candidateSinks) {
            if (!isDspNode(n))
                list.push(n);
        }
        if (volumeSink && list.indexOf(volumeSink) < 0)
            list.unshift(volumeSink);
        return list;
    }

    readonly property var rawAudioSources: {
        const list = candidateSources.slice();
        if (source && list.indexOf(source) < 0)
            list.unshift(source);
        return list;
    }

    readonly property var audioSinks: rawAudioSinks.length > 0 ? rawAudioSinks : cachedAudioSinks
    readonly property var audioSources: rawAudioSources.length > 0 ? rawAudioSources : cachedAudioSources
    readonly property var audioStreams: candidateStreams.filter(n => n.audio)

    property var displayAudioSinks: []
    property var displayAudioSources: []
    property var displayAudioStreams: []

    function isDspNode(node) {
        const blob = String([node.name ?? "", node.description ?? ""].join(" ")).toLowerCase();
        return blob.includes("easy effects") || blob.includes("easyeffects") || blob.startsWith("qshell_speaker_tuning");
    }

    readonly property var volumeSink: {
        if (sink && !isDspNode(sink))
            return sink;
        const physical = candidateSinks.filter(n => !isDspNode(n) && n.audio);
        return physical.length > 0 ? physical[0] : sink;
    }

    readonly property real outputVolume: volumeSink && volumeSink.audio ? volumeSink.audio.volume : 0
    readonly property bool outputMuted: volumeSink && volumeSink.audio ? volumeSink.audio.muted : false
    readonly property real inputVolume: source && source.audio ? source.audio.volume : 0
    readonly property bool inputMuted: source && source.audio ? source.audio.muted : false

    readonly property bool hasOutput: !!(volumeSink && volumeSink.audio)
    readonly property bool hasInput: !!(source && source.audio)
    readonly property bool anyAudible: (hasOutput && !outputMuted) || (hasInput && !inputMuted)

    property string focusSection: "output"
    property int selectedIndex: -1
    property bool cursorActive: false

    readonly property bool headerHasCursor: cursorActive && focusSection === "header"

    onRawAudioSinksChanged: if (rawAudioSinks.length > 0)
        cachedAudioSinks = rawAudioSinks
    onRawAudioSourcesChanged: if (rawAudioSources.length > 0)
        cachedAudioSources = rawAudioSources

    onAudioSinksChanged: scheduleDisplayRefresh()
    onAudioSourcesChanged: scheduleDisplayRefresh()
    onAudioStreamsChanged: scheduleDisplayRefresh()

    function sectionCount(section) {
        if (section === "output")
            return displayAudioSinks.length;
        if (section === "input")
            return displayAudioSources.length;
        if (section === "streams")
            return displayAudioStreams.length;
        return 0;
    }

    function sectionVisible(section) {
        if (section === "output")
            return true;
        if (section === "input")
            return displayAudioSources.length > 0 || !!source;
        if (section === "streams")
            return displayAudioStreams.length > 0;
        return false;
    }

    function sectionHasSlider(section) {
        if (section === "output")
            return true;
        if (section === "input")
            return !!source;
        return false;
    }

    readonly property var visibleSections: {
        const list = [];
        if (sectionVisible("output"))
            list.push("output");
        if (sectionVisible("input"))
            list.push("input");
        if (sectionVisible("streams"))
            list.push("streams");
        return list;
    }

    function clampCursor() {
        const sections = visibleSections;
        if (!sections || !sections.length)
            return;
        if (focusSection === "header")
            return;
        if (sections.indexOf(focusSection) < 0) {
            focusSection = sections[0];
            selectedIndex = sectionHasSlider(focusSection) ? -1 : 0;
            return;
        }
        const count = sectionCount(focusSection);
        const floor = sectionHasSlider(focusSection) ? -1 : 0;
        if (selectedIndex > count - 1)
            selectedIndex = Math.max(floor, count - 1);
        if (selectedIndex < floor)
            selectedIndex = floor;
    }

    function moveCursor(delta) {
        const sections = visibleSections;
        if (!sections.length)
            return;
        if (!cursorActive) {
            cursorActive = true;
            return;
        }
        if (focusSection === "header") {
            if (delta > 0) {
                focusSection = sections[0];
                selectedIndex = sectionHasSlider(sections[0]) ? -1 : 0;
            }
            return;
        }
        let sIdx = sections.indexOf(focusSection);
        if (sIdx < 0) {
            focusSection = sections[0];
            selectedIndex = sectionHasSlider(focusSection) ? -1 : 0;
            return;
        }
        const floor = sectionHasSlider(focusSection) ? -1 : 0;
        if (delta > 0) {
            if (selectedIndex < sectionCount(focusSection) - 1) {
                selectedIndex = selectedIndex + 1;
                return;
            }
            if (sIdx < sections.length - 1) {
                focusSection = sections[sIdx + 1];
                selectedIndex = sectionHasSlider(focusSection) ? -1 : 0;
            }
        } else {
            if (selectedIndex > floor) {
                selectedIndex = selectedIndex - 1;
                return;
            }
            if (sIdx > 0) {
                focusSection = sections[sIdx - 1];
                const prevMax = sectionCount(focusSection) - 1;
                selectedIndex = prevMax >= 0 ? prevMax : (sectionHasSlider(focusSection) ? -1 : 0);
            } else {
                focusSection = "header";
            }
        }
    }

    function adjustVolume(delta) {
        if (focusSection === "output" && selectedIndex === -1) {
            setOutputVolume(outputVolume + delta);
            return;
        }
        if (focusSection === "input" && selectedIndex === -1) {
            setInputVolume(inputVolume + delta);
            return;
        }
        if (focusSection === "streams" && selectedIndex >= 0 && selectedIndex < displayAudioStreams.length) {
            const s = displayAudioStreams[selectedIndex];
            if (s && s.audio)
                s.audio.volume = Math.max(0, Math.min(1.5, s.audio.volume + delta));
        }
    }

    function activateCursor() {
        if (focusSection === "header") {
            toggleAllMuted();
            return;
        }
        if (focusSection === "output") {
            if (selectedIndex === -1) {
                toggleOutputMute();
                return;
            }
            const sk = displayAudioSinks[selectedIndex];
            if (sk)
                Pipewire.preferredDefaultAudioSink = sk;
            return;
        }
        if (focusSection === "input") {
            if (selectedIndex === -1) {
                toggleInputMute();
                return;
            }
            const src = displayAudioSources[selectedIndex];
            if (src)
                Pipewire.preferredDefaultAudioSource = src;
            return;
        }
        if (focusSection === "streams" && selectedIndex >= 0) {
            const st = displayAudioStreams[selectedIndex];
            if (st && st.audio)
                st.audio.muted = !st.audio.muted;
        }
    }

    function refreshDisplayModels() {
        if (!open)
            return;
        displayAudioSinks = audioSinks.slice();
        displayAudioSources = audioSources.slice();
        displayAudioStreams = audioStreams.slice();
        clampCursor();
    }

    function scheduleDisplayRefresh() {
        if (!open)
            return;
        displayRefreshTimer.restart();
    }

    Timer {
        id: displayRefreshTimer

        interval: 75
        onTriggered: root.refreshDisplayModels()
    }

    onOpenChanged: {
        if (open) {
            refreshDisplayModels();
            focusSection = "output";
            selectedIndex = -1;
            cursorActive = false;
        } else {
            displayRefreshTimer.stop();
            displayAudioSinks = [];
            displayAudioSources = [];
            displayAudioStreams = [];
        }
    }

    Component.onCompleted: refreshDisplayModels()

    function setOutputVolume(v) {
        if (!volumeSink || !volumeSink.audio)
            return outputVolume;
        const volume = Math.max(0, Math.min(1, v));
        volumeSink.audio.volume = volume;
        return volume;
    }

    function setInputVolume(v) {
        if (!source || !source.audio)
            return;
        source.audio.volume = Math.max(0, Math.min(1, v));
    }

    function toggleOutputMute() {
        if (volumeSink && volumeSink.audio)
            volumeSink.audio.muted = !volumeSink.audio.muted;
    }

    function toggleInputMute() {
        if (source && source.audio)
            source.audio.muted = !source.audio.muted;
    }

    function toggleAllMuted() {
        const mute = anyAudible;
        if (hasOutput)
            volumeSink.audio.muted = mute;
        if (hasInput)
            source.audio.muted = mute;
    }

    function outputIcon(volume) {
        if (!hasOutput)
            return "";
        if (isHeadphones(volumeSink))
            return Icons.headphones;
        if (outputMuted)
            return Icons.volumeMute;
        const v = volume === undefined ? outputVolume : volume;
        if (v >= 0.67)
            return Icons.volumeHigh;
        if (v >= 0.34)
            return Icons.volumeMedium;
        if (v > 0)
            return Icons.volumeLow;
        return Icons.volumeMute;
    }

    function volumeName(volume, muted) {
        if (muted)
            return "Muted";
        const p = Math.round(volume * 100);
        if (p === 0)
            return "Silenced";
        if (p >= 100)
            return "Concert hall";
        if (p >= 85)
            return "Party mode";
        if (p >= 70)
            return "Cranked up";
        if (p >= 50)
            return "Steady groove";
        if (p >= 30)
            return "Easy listening";
        if (p >= 15)
            return "Murmur";
        return "Whisper";
    }

    function nodeProps(node) {
        return node && node.ready && node.properties ? node.properties : {};
    }

    function friendlyDeviceLabel(text) {
        let label = String(text ?? "").trim();
        label = label.replace(/^sof-soundwire\s+/i, "");
        label = label.replace(/^built-?in audio\s+/i, "");
        label = label.replace(/\s+Output$/i, "");
        label = label.replace(/\s+Input$/i, "");
        label = label.replace(/\bMicrophones\b/g, "Microphone");
        return label;
    }

    function nodeLabel(node) {
        if (!node)
            return "Unknown";
        const p = nodeProps(node);
        const nickname = friendlyDeviceLabel(node.nickname || p["node.nick"] || p["device.profile.description"] || "");
        if (nickname)
            return nickname;
        return friendlyDeviceLabel(node.description || p["node.description"] || node.name || "Unknown");
    }

    function isHeadphones(node) {
        if (!node)
            return false;
        const p = nodeProps(node);
        const blob = String([node.name ?? "", node.description ?? "", node.nickname ?? "", p["device.icon-name"] ?? "", p["device.product.name"] ?? "", p["node.description"] ?? "", p["node.nick"] ?? ""].join(" ")).toLowerCase();
        return blob.includes("headphone") || blob.includes("headset") || blob.includes("earbud") || blob.includes("earphone") || blob.includes("airpod");
    }

    function sinkGlyph(node) {
        if (!node)
            return Icons.speaker;
        if (isHeadphones(node))
            return Icons.headphones;
        const p = nodeProps(node);
        const blob = String([node.name ?? "", node.description ?? "", node.nickname ?? "", p["device.icon-name"] ?? "", p["device.product.name"] ?? ""].join(" ")).toLowerCase();
        if (blob.includes("bluetooth"))
            return Icons.bluetooth;
        if (blob.includes("hdmi") || blob.includes("display"))
            return Icons.monitor;
        return Icons.speaker;
    }

    function sourceGlyph(node) {
        if (!node)
            return Icons.microphone;
        const p = nodeProps(node);
        const blob = String([node.name ?? "", node.description ?? "", node.nickname ?? "", p["device.icon-name"] ?? ""].join(" ")).toLowerCase();
        if (blob.includes("headset"))
            return Icons.headset;
        if (blob.includes("bluetooth"))
            return Icons.bluetooth;
        if (blob.includes("webcam") || blob.includes("camera"))
            return Icons.camera;
        return Icons.microphone;
    }

    function rawStreamLabel(node) {
        if (!node)
            return "";
        const p = nodeProps(node);
        return p["application.name"] || node.description || p["media.name"] || p["node.name"] || node.name;
    }

    function friendlyStreamLabel(label) {
        label = String(label ?? "").trim();
        if (!label)
            return "";
        const known = {
            "spotify": "Spotify"
        };
        return known[label.toLowerCase()] || label;
    }

    function streamLabelKey(label) {
        return String(label ?? "").trim().toLowerCase();
    }

    function streamLabelIsGeneric(label) {
        return streamLabelKey(label) === "audio-src";
    }

    function mprisPlayerLabel(player) {
        if (!player)
            return "";
        return friendlyStreamLabel(player.identity || player.desktopEntry || "");
    }

    function mprisPlayerIsProxy(player) {
        const dbusName = String(player?.dbusName ?? "").toLowerCase();
        const desktopEntry = String(player?.desktopEntry ?? "").toLowerCase();
        return dbusName.includes("playerctld") || desktopEntry === "playerctld";
    }

    function streamRepresentsMprisPlayer(label, playerLabel) {
        const streamKey = streamLabelKey(friendlyStreamLabel(label));
        const playerKey = streamLabelKey(playerLabel);
        if (!streamKey || !playerKey)
            return false;
        return streamKey === playerKey || streamKey.includes(playerKey) || playerKey.includes(streamKey);
    }

    function mprisLabelsFor(predicate) {
        let playingCandidates = [];
        let candidates = [];
        let playingProxyCandidates = [];
        let proxyCandidates = [];
        for (const player of mprisPlayers) {
            if (!player)
                continue;
            if (!player.isPlaying && !player.canPlay)
                continue;
            const playerLabel = mprisPlayerLabel(player);
            if (!playerLabel || !predicate(playerLabel))
                continue;
            if (mprisPlayerIsProxy(player)) {
                if (player.isPlaying)
                    playingProxyCandidates.push(playerLabel);
                proxyCandidates.push(playerLabel);
            } else {
                if (player.isPlaying)
                    playingCandidates.push(playerLabel);
                candidates.push(playerLabel);
            }
        }
        if (playingCandidates.length === 1)
            return playingCandidates[0];
        if (playingCandidates.length === 0 && playingProxyCandidates.length === 1)
            return playingProxyCandidates[0];
        if (candidates.length === 1)
            return candidates[0];
        if (candidates.length === 0 && proxyCandidates.length === 1)
            return proxyCandidates[0];
        return "";
    }

    function matchingMprisStreamLabel(label) {
        if (streamLabelIsGeneric(label))
            return "";
        return mprisLabelsFor(playerLabel => streamRepresentsMprisPlayer(label, playerLabel));
    }

    function unmatchedMprisStreamLabel(label) {
        if (!streamLabelIsGeneric(label))
            return "";
        return mprisLabelsFor(playerLabel => {
            for (const stream of displayAudioStreams) {
                const sl = rawStreamLabel(stream);
                if (!streamLabelIsGeneric(sl) && streamRepresentsMprisPlayer(sl, playerLabel))
                    return false;
            }
            return true;
        });
    }

    function streamLabel(node) {
        if (!node)
            return "Stream";
        const label = rawStreamLabel(node);
        return friendlyStreamLabel(matchingMprisStreamLabel(label) || unmatchedMprisStreamLabel(label) || label) || "Stream";
    }

    function streamRepresentsPlayer(node, player) {
        if (!node || !player)
            return false;
        const playerLabel = mprisPlayerLabel(player);
        if (!playerLabel)
            return false;
        const label = rawStreamLabel(node);
        if (!streamLabelIsGeneric(label))
            return streamRepresentsMprisPlayer(label, playerLabel);
        return streamRepresentsMprisPlayer(streamLabel(node), playerLabel);
    }

    function setHover(section, index) {
        cursorActive = true;
        focusSection = section;
        selectedIndex = index;
    }

    onKeyPressed: event => {
        if (event.key === Qt.Key_J)
            moveCursor(1);
        else if (event.key === Qt.Key_K)
            moveCursor(-1);
        else if (event.key === Qt.Key_H)
            adjustVolume(-0.05);
        else if (event.key === Qt.Key_L)
            adjustVolume(0.05);
        else if (event.key === Qt.Key_M) {
            if (!cursorActive)
                return;
            if (focusSection === "streams" && selectedIndex >= 0 && selectedIndex < displayAudioStreams.length) {
                const s = displayAudioStreams[selectedIndex];
                if (s && s.audio)
                    s.audio.muted = !s.audio.muted;
            } else if (focusSection === "input") {
                toggleInputMute();
            } else {
                toggleOutputMute();
            }
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            if (cursorActive)
                activateCursor();
        }
    }

    component SectionHeader: Label {
        color: Theme.popupMuted
        font.pixelSize: 10
        font.bold: true
        font.letterSpacing: 1.2
        topPadding: 2
    }

    RowLayout {
        Layout.fillWidth: true

        Label {
            id: heroIcon

            text: root.outputIcon()
            font.pixelSize: 24
            opacity: root.outputMuted ? 0.5 : 1
        }

        ColumnLayout {
            spacing: 2
            Layout.fillWidth: true

            Label {
                text: "Audio"
                font.pixelSize: 14
                font.bold: true
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Label {
                text: root.volumeName(outputSlider.dragging ? outputSlider.liveValue : root.outputVolume, root.outputMuted).toUpperCase()
                color: Theme.popupMuted
                font.pixelSize: 10
                font.bold: true
                font.letterSpacing: 1.2
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        ToggleSwitch {
            checked: root.anyAudible
            enabled: root.hasOutput || root.hasInput
            onToggled: root.toggleAllMuted()
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Qt.alpha(Theme.popupText, 0.15)
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        Item {
            Layout.fillWidth: true
            implicitHeight: Math.max(outputHeader.implicitHeight, outputPercent.implicitHeight)

            SectionHeader {
                id: outputHeader

                text: "OUTPUT"
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
            }

            Label {
                id: outputPercent

                text: Math.round((outputSlider.dragging ? outputSlider.liveValue : root.outputVolume) * 100) + "%"
                color: Theme.popupMuted
                font.pixelSize: 10
                font.bold: true
                opacity: root.outputMuted ? 0.5 : 1
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Rectangle {
            id: outputSliderRow

            Layout.fillWidth: true
            implicitHeight: outputSlider.implicitHeight + 10
            radius: 5
            color: root.cursorActive && root.focusSection === "output" && root.selectedIndex === -1 ? Qt.alpha(Theme.popupText, 0.07) : "transparent"
            border.color: root.cursorActive && root.focusSection === "output" && root.selectedIndex === -1 ? Qt.alpha(Theme.popupText, 0.25) : "transparent"
            border.width: 1

            PanelSlider {
                id: outputSlider

                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: 6
                value: root.outputVolume
                opacity: root.outputMuted ? 0.5 : 1
                enabled: root.hasOutput

                onMoved: level => root.setOutputVolume(level)
                onRightClicked: root.toggleOutputMute()
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                hoverEnabled: true
                onContainsMouseChanged: if (containsMouse)
                    root.setHover("output", -1)
            }
        }

        Repeater {
            model: root.displayAudioSinks

            DeviceRow {
                entryNode: modelData
                section: "output"
                rowIndex: index
                active: root.volumeSink !== null && modelData.id === root.volumeSink.id
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Qt.alpha(Theme.popupText, 0.15)
        visible: root.sectionVisible("input")
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6
        visible: root.sectionVisible("input")

        Item {
            Layout.fillWidth: true
            implicitHeight: Math.max(inputHeader.implicitHeight, inputPercent.implicitHeight)

            SectionHeader {
                id: inputHeader

                text: "INPUT"
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
            }

            Label {
                id: inputPercent

                text: Math.round((inputSlider.dragging ? inputSlider.liveValue : root.inputVolume) * 100) + "%"
                color: Theme.popupMuted
                font.pixelSize: 10
                font.bold: true
                opacity: root.inputMuted ? 0.5 : 1
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        ColumnLayout {
            id: inputControls

            Layout.fillWidth: true
            spacing: 5
            visible: !!root.source

            PanelSlider {
                id: inputSlider

                Layout.fillWidth: true
                value: root.inputVolume
                opacity: root.inputMuted ? 0.5 : 1
                enabled: root.hasInput

                onMoved: level => root.setInputVolume(level)
                onRightClicked: root.toggleInputMute()
            }

            Rectangle {
                Layout.fillWidth: true
                height: 5
                color: Qt.alpha(Theme.popupText, 0.18)
                opacity: root.inputMuted ? 0.35 : 1

                Rectangle {
                    height: parent.height
                    width: parent.width * Math.max(0, Math.min(1, inputPeakMonitor.peak))
                    color: Theme.popupText
                    Behavior on width {
                        NumberAnimation {
                            duration: 70
                        }
                    }
                }
            }
        }

        Repeater {
            model: root.displayAudioSources

            DeviceRow {
                entryNode: modelData
                section: "input"
                rowIndex: index
                active: root.source !== null && modelData.id === root.source.id
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Qt.alpha(Theme.popupText, 0.15)
        visible: root.displayAudioStreams.length > 0
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 8
        visible: root.displayAudioStreams.length > 0

        SectionHeader {
            text: "SOURCES"
        }

        Repeater {
            model: root.displayAudioStreams

            StreamRow {
                streamNode: modelData
                rowIndex: index
            }
        }
    }

    component DeviceRow: Rectangle {
        id: deviceRow

        required property int index
        required property var modelData
        required property var entryNode
        required property string section
        required property int rowIndex
        required property bool active

        readonly property bool hasCursor: root.cursorActive && root.focusSection === deviceRow.section && root.selectedIndex === deviceRow.rowIndex

        Layout.fillWidth: true
        implicitHeight: 30
        radius: 5
        color: hasCursor ? Qt.alpha(Theme.popupText, 0.07) : "transparent"
        border.color: hasCursor ? Qt.alpha(Theme.popupText, 0.25) : "transparent"
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 10

            Label {
                text: deviceRow.section === "output" ? root.sinkGlyph(deviceRow.entryNode) : root.sourceGlyph(deviceRow.entryNode)
                font.pixelSize: 14
                Layout.preferredWidth: 22
                horizontalAlignment: Text.AlignHCenter
            }

            Label {
                text: root.nodeLabel(deviceRow.entryNode)
                font.pixelSize: 12
                font.bold: deviceRow.active
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Label {
                text: Icons.check
                visible: deviceRow.active
                font.pixelSize: 11
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: if (containsMouse)
                root.setHover(deviceRow.section, deviceRow.rowIndex)
            onClicked: () => {
                if (!deviceRow.entryNode)
                    return;
                if (deviceRow.section === "input")
                    Pipewire.preferredDefaultAudioSource = deviceRow.entryNode;
                else
                    Pipewire.preferredDefaultAudioSink = deviceRow.entryNode;
            }
        }
    }

    component StreamRow: Rectangle {
        id: streamRow

        required property int index
        required property var modelData
        required property var streamNode
        required property int rowIndex

        readonly property bool hasCursor: root.cursorActive && root.focusSection === "streams" && root.selectedIndex === rowIndex
        readonly property real streamVolume: streamNode && streamNode.audio ? streamNode.audio.volume : 0
        readonly property bool streamMuted: streamNode && streamNode.audio ? streamNode.audio.muted : false
        readonly property bool isActive: root.streamRepresentsPlayer(streamNode, root.activeMediaPlayer)

        Layout.fillWidth: true
        implicitHeight: streamColumn.implicitHeight + 10
        radius: 5
        color: hasCursor ? Qt.alpha(Theme.popupText, 0.07) : "transparent"
        border.color: hasCursor ? Qt.alpha(Theme.popupText, 0.25) : "transparent"
        border.width: 1

        ColumnLayout {
            id: streamColumn

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            anchors.topMargin: 5
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Label {
                    id: streamMuteIcon

                    text: streamRow.streamMuted ? Icons.volumeMute : Icons.volumeHigh
                    opacity: streamRow.streamMuted ? 0.5 : 1
                    font.pixelSize: 13
                    Layout.preferredWidth: 22
                    horizontalAlignment: Text.AlignHCenter

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: () => {
                            if (streamRow.streamNode && streamRow.streamNode.audio)
                                streamRow.streamNode.audio.muted = !streamRow.streamNode.audio.muted;
                        }
                    }
                }

                Label {
                    text: root.streamLabel(streamRow.streamNode)
                    font.pixelSize: 12
                    font.bold: streamRow.isActive
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label {
                    text: Math.round(streamRow.streamVolume * 100) + "%"
                    color: Theme.popupMuted
                    font.pixelSize: 10
                    font.bold: true
                    opacity: streamRow.streamMuted ? 0.5 : 1
                }
            }

            PanelSlider {
                Layout.fillWidth: true
                maximum: 1.5
                step: 0.05
                value: streamRow.streamVolume
                opacity: streamRow.streamMuted ? 0.5 : 1

                onMoved: level => {
                    if (streamRow.streamNode && streamRow.streamNode.audio)
                        streamRow.streamNode.audio.volume = level;
                }
                onRightClicked: () => {
                    if (streamRow.streamNode && streamRow.streamNode.audio)
                        streamRow.streamNode.audio.muted = !streamRow.streamNode.audio.muted;
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            hoverEnabled: true
            onContainsMouseChanged: if (containsMouse)
                root.setHover("streams", streamRow.rowIndex)
        }
    }

    PwObjectTracker {
        objects: root.candidateSinks
    }

    PwObjectTracker {
        objects: root.candidateSources
    }

    PwObjectTracker {
        objects: root.audioStreams
    }

    PwNodePeakMonitor {
        id: inputPeakMonitor

        node: root.source
        enabled: root.open && !!root.source
    }
}
