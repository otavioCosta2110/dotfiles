import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: root

    required property Item anchorItem
    property bool open: false
    property real popupWidth: 380
    property real marginSize: 8
    property real gapSize: 8
    property real paddingSize: 14
    default property alias content: contentColumn.data
    signal keyPressed(var event)

    readonly property var anchorWindow: anchorItem ? anchorItem.QsWindow.window : null
    property bool focusPrimed: false

    function close() {
        open = false;
    }

    function toggle() {
        open = !open;
    }

    screen: anchorWindow ? anchorWindow.screen : null
    visible: open || card.opacity > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    WlrLayershell.namespace: "otashell-flyout"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? (focusPrimed ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive) : WlrKeyboardFocus.None

    onBackingWindowVisibleChanged: {
        if (open && backingWindowVisible)
            focusPrimeTimer.restart();
    }

    onOpenChanged: {
        if (open) {
            focusPrimed = false;
            if (backingWindowVisible)
                focusPrimeTimer.restart();
            Qt.callLater(keyCatch.forceActiveFocus);
        } else {
            focusPrimeTimer.stop();
            focusPrimed = false;
        }
    }

    Timer {
        id: focusPrimeTimer

        interval: 75
        onTriggered: {
            if (root.open)
                root.focusPrimed = true;
        }
    }

    TransformWatcher {
        id: anchorWatcher

        a: anchorWindow ? anchorWindow.contentItem : null
        b: root.anchorItem
    }

    readonly property point anchorPos: {
        anchorWatcher.transform;
        if (!anchorItem || !anchorWindow)
            return Qt.point(0, 0);
        return anchorItem.mapToItem(anchorWindow.contentItem, 0, 0);
    }
    readonly property real anchorW: anchorItem ? anchorItem.width : 0
    readonly property real screenW: screen ? screen.width : 0
    readonly property real screenH: screen ? screen.height : 0
    readonly property real barH: anchorWindow ? anchorWindow.height : 25

    readonly property point cardOrigin: {
        if (!anchorItem || !anchorWindow)
            return Qt.point(marginSize, marginSize);
        let x = anchorPos.x + anchorW / 2 - popupWidth / 2;
        const y = barH + gapSize;
        x = Math.max(marginSize, Math.min(x, screenW - popupWidth - marginSize));
        return Qt.point(Math.round(x), Math.round(y));
    }

    MouseArea {
        id: dismissArea

        anchors.fill: parent
        enabled: root.open
        onClicked: root.close()
        onWheel: root.close()
    }

    Rectangle {
        id: card

        x: root.cardOrigin.x
        y: root.cardOrigin.y
        width: root.popupWidth
        height: contentColumn.implicitHeight + root.paddingSize * 2
        radius: Theme.popupRadius
        color: Theme.popupBackground
        border.color: Qt.alpha(Theme.popupText, 0.35)
        border.width: 1
        opacity: root.open ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        Item {
            id: keyCatch

            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    root.close();
                    event.accepted = true;
                } else {
                    root.keyPressed(event);
                }
            }
        }

        ColumnLayout {
            id: contentColumn

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: root.paddingSize
            spacing: 10
        }
    }
}
