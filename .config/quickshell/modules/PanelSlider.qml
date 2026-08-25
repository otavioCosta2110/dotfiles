import QtQuick
import ".."

Item {
    id: root

    property real value: 0
    property real minimum: 0
    property real maximum: 1
    property real step: 0.05
    property bool integer: false
    property bool dragging: false
    property real trackHeight: Math.max(4, Math.round(5))
    property real knobSize: 14
    property real liveValue: value

    signal moved(real value)
    signal released(real value)
    signal rightClicked()

    onValueChanged: {
        if (!dragging)
            liveValue = value;
    }

    implicitWidth: 200
    implicitHeight: Math.max(24, knobSize + 12)

    readonly property real range: Math.max(0.0001, maximum - minimum)
    readonly property real progress: Math.max(0, Math.min(1, (liveValue - minimum) / range))
    readonly property bool hot: mouseArea.containsMouse || dragging

    Rectangle {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.trackHeight
        radius: height / 2
        color: Qt.alpha(Theme.popupText, 0.18)
    }

    Rectangle {
        id: fill

        anchors.verticalCenter: track.verticalCenter
        anchors.left: track.left
        height: track.height
        radius: track.radius
        color: Theme.popupText
        width: track.width * root.progress

        Behavior on width {
            enabled: !root.dragging
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }
    }

    Rectangle {
        id: knob

        width: root.knobSize
        height: root.knobSize
        radius: root.knobSize / 2
        color: Theme.popupText
        border.color: Theme.popupBackground
        border.width: 2
        anchors.verticalCenter: track.verticalCenter
        x: Math.max(0, Math.min(track.width - width, track.width * root.progress - width / 2))
        scale: root.hot ? 1.15 : 1.0

        Behavior on x {
            enabled: !root.dragging
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: 110
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        function valueFromX(x) {
            const clamped = Math.max(0, Math.min(track.width, x));
            let raw = root.minimum + (clamped / track.width) * root.range;
            if (root.integer)
                raw = Math.round(raw);
            return Math.max(root.minimum, Math.min(root.maximum, raw));
        }

        onPressed: mouse => {
            if (mouse.button !== Qt.LeftButton)
                return;
            root.dragging = true;
            const next = valueFromX(mouse.x);
            root.liveValue = next;
            root.moved(next);
        }
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.rightClicked();
        }
        onPositionChanged: mouse => {
            if (!root.dragging)
                return;
            const next = valueFromX(mouse.x);
            root.liveValue = next;
            root.moved(next);
        }
        onReleased: mouse => {
            if (mouse.button !== Qt.LeftButton)
                return;
            root.dragging = false;
            root.released(root.liveValue);
            root.liveValue = root.value;
        }
        onWheel: wheel => {
            const delta = wheel.angleDelta.y > 0 ? root.step : -root.step;
            let next = Math.max(root.minimum, Math.min(root.maximum, root.liveValue + delta));
            if (root.integer)
                next = Math.round(next);
            root.liveValue = next;
            root.moved(next);
            root.released(next);
        }
    }
}
