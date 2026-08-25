pragma Singleton
import QtQuick

QtObject {
    readonly property color textColor: "#ffffff"
    readonly property color dimmedColor: "#7a7a7a"
    readonly property color barBackground: Qt.rgba(0, 0, 0, 0.9)
    readonly property color workspaceBackground: "#232323"
    readonly property color borderColor: "#3d3d3d"
    readonly property color criticalColor: "#ff0000"
    readonly property color tooltipBackground: "#101010"
    readonly property color popupBackground: "#101315"
    readonly property color popupText: "#cacccc"
    readonly property color popupMuted: "#707880"
    readonly property int popupRadius: 8
    readonly property string fontFamily: "Inter Regular"
    readonly property string clockFontFamily: "Inter Extra Bold"
    readonly property int fontSize: 12
    readonly property int moduleSpacing: 10
}
