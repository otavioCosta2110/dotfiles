import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "."
import "modules"

PanelWindow {
    id: bar

    required property var modelData

    screen: modelData
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: 25
    color: Theme.barBackground
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "otashell-bar"

    RowLayout {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        spacing: 0

        Item {
            implicitWidth: sysIcon.implicitWidth + 6
            implicitHeight: parent.height

            Label {
                id: sysIcon

                text: Icons.linuxLogo
                font.pixelSize: 14
                anchors.centerIn: parent
            }
        }

        Workspaces {
            screenName: bar.modelData.name
        }

        Item {
            Layout.preferredWidth: 12
        }
    }

    RowLayout {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        spacing: Theme.moduleSpacing

        Item {
            Layout.preferredWidth: 12
        }

        SysTray {
        }

        Weather {
        }

        Resources {
        }

        Backlight {
        }

        Network {
            id: networkModule

            flyout: netDialog
        }

        Volume {
            id: volumeModule

            flyout: audioDialog
        }

        BatteryBar {
        }

        PowerProfile {
        }

        Clock {
        }
    }

    NetworkDialog {
        id: netDialog

        anchorItem: networkModule
    }

    AudioDialog {
        id: audioDialog

        anchorItem: volumeModule
    }
}
