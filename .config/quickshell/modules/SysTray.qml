import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import ".."

Row {
    id: root

    spacing: Theme.moduleSpacing
    layoutDirection: Qt.RightToLeft

    Repeater {
        model: SystemTray.items

        Tip {
            id: itemRoot

            required property var modelData

            readonly property string tipText: {
                const title = modelData.tooltipTitle;
                const desc = modelData.tooltipDescription;
                if (title.length > 0 && desc.length > 0)
                    return title + "\n" + desc;
                return title.length > 0 ? title : desc;
            }

            implicitWidth: icon.implicitSize
            implicitHeight: icon.implicitSize
            tip: itemRoot.tipText

            onActivated: button => {
                if (button === Qt.LeftButton) {
                    if (modelData.onlyMenu)
                        menuAnchor.open();
                    else
                        modelData.activate();
                } else if (button === Qt.MiddleButton) {
                    modelData.secondaryActivate();
                } else if (modelData.hasMenu) {
                    menuAnchor.open();
                }
            }

            onWheeled: up => modelData.scroll(up ? 1 : -1)

            IconImage {
                id: icon

                source: itemRoot.modelData.icon
                implicitSize: 15
                anchors.centerIn: parent
            }

            QsMenuAnchor {
                id: menuAnchor

                menu: itemRoot.modelData.menu
                anchor.window: itemRoot.QsWindow.window
                anchor.item: itemRoot
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom
            }
        }
    }
}
