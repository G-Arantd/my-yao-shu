import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Window
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import "i18n.js" as I18n
import "ThemeTokens.js" as ThemeTokens

ContainmentItem {
    id: root

    readonly property string lang: I18n.resolveLang(Plasmoid.configuration.language, Qt.locale().name)
    function t(key, params) {
        return I18n.tr(root.lang, key, params);
    }

    // my-yao-shu dynamic palette (Poison / Herb / Jade) bound live to Kirigami.Theme via D-Bus
    readonly property string activeThemeId: ThemeTokens.detectThemeId(Kirigami.Theme.backgroundColor, Kirigami.Theme.highlightColor)
    readonly property var themePalette: ThemeTokens.getPalette(activeThemeId)

    function rgbaHex(hex: string, alpha: real): color {
        const rgb = ThemeTokens.hexToRgb(hex);
        return Qt.rgba(rgb.r, rgb.g, rgb.b, alpha);
    }

    readonly property color cSurface: themePalette.surface
    readonly property color cAccent: themePalette.accent
    readonly property color cAccentSoft: rgbaHex(themePalette.accent, 0.22)
    readonly property color cAccentBorder: rgbaHex(themePalette.accentBorder, 0.48)
    readonly property color cTextPrimary: themePalette.textPrimary
    readonly property color cTextSecondary: themePalette.textSecondary
    readonly property color cTextMuted: themePalette.textMuted
    readonly property color cTileBg: rgbaHex(themePalette.tile, themePalette.tileAlpha)
    readonly property color cTileHover: rgbaHex(themePalette.tile, themePalette.tileHoverAlpha)
    readonly property color cBorderSubtle: rgbaHex(themePalette.border, 0.14)

    property bool popupOpen: false

    implicitWidth: (Plasmoid.configuration.hideWhenEmpty && Plasmoid.itemCount === 0) ? 0 : 32
    implicitHeight: 34
    Layout.minimumWidth: implicitWidth
    Layout.preferredWidth: implicitWidth
    Layout.maximumWidth: (Plasmoid.configuration.hideWhenEmpty && Plasmoid.itemCount === 0) ? 0 : 34
    Layout.minimumHeight: 32
    Layout.preferredHeight: 34

    Plasmoid.status: (Plasmoid.configuration.hideWhenEmpty && Plasmoid.itemCount === 0)
        ? PlasmaCore.Types.HiddenStatus
        : PlasmaCore.Types.ActiveStatus

    Component.onCompleted: {
        Qt.callLater(function() {
            Plasmoid.attachBackgroundServices(hiddenServicesHost);
        });
    }

    Connections {
        target: Plasmoid
        function onActivated() {
            root.popupOpen = !root.popupOpen;
        }
    }

    // Invisible non-interactive anchor keeping native toast notifications (positioned near this widget)
    // and Klipper (copy/paste + Meta+V) alive without rendering duplicate icons
    Item {
        id: hiddenServicesHost
        anchors.centerIn: parent
        width: 28
        height: 30
        z: -10
        opacity: 0
        enabled: false
        visible: true
    }

    // Taskbar compact '^' button (28x30, matches 06-taskbar-and-tray.svg)
    PlasmaCore.ToolTipArea {
        anchors.fill: parent
        visible: !(Plasmoid.configuration.hideWhenEmpty && Plasmoid.itemCount === 0)
        mainText: root.t("tray.title")
        subText: {
            if (Plasmoid.itemCount === 0) {
                return root.t("tray.empty");
            }
            if (Plasmoid.itemCount === 1) {
                return root.t("tray.tooltipOne");
            }
            return root.t("tray.tooltipMany", { count: Plasmoid.itemCount });
        }

        Rectangle {
            id: arrowPill
            anchors.centerIn: parent
            width: 28
            height: 30
            radius: 8
            color: root.popupOpen
                ? root.cAccentSoft
                : (compactMouse.containsMouse ? root.cTileHover : "transparent")
            border.width: root.popupOpen || compactMouse.containsMouse ? 1 : 0
            border.color: root.popupOpen ? root.cAccentBorder : root.cBorderSubtle

            Behavior on color { ColorAnimation { duration: 120 } }

            Kirigami.Icon {
                anchors.centerIn: parent
                width: 14
                height: 14
                source: "arrow-up"
                isMask: true
                color: root.cTextPrimary
                rotation: root.popupOpen ? 180 : 0

                Behavior on rotation {
                    NumberAnimation {
                        duration: 150
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Rectangle {
                visible: Plasmoid.hasAttention
                width: 5
                height: 5
                radius: 2.5
                color: root.cAccent
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 5
                anchors.rightMargin: 5
            }
        }

        MouseArea {
            id: compactMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.popupOpen = !root.popupOpen
        }
    }

    // Floating compact 4-column popup matching 06-taskbar-and-tray.svg
    PlasmaCore.AppletPopup {
        id: trayPopup

        visualParent: arrowPill
        appletInterface: root
        floating: true
        margin: 8
        removeBorderStrategy: PlasmaCore.AppletPopup.Never
        hideOnWindowDeactivate: true
        visible: root.popupOpen

        onVisibleChanged: {
            if (!visible && root.popupOpen) {
                root.popupOpen = false;
            } else if (visible) {
                trayPopup.requestActivate();
            }
        }

        mainItem: Item {
            id: fullRoot

            readonly property int cols: 4
            readonly property int tileSize: 38
            readonly property int tileGap: 6
            readonly property int sidePad: 13
            readonly property int headerHeight: 32
            readonly property int gridPaddingV: 10
            readonly property int popupWidth: sidePad * 2 + cols * tileSize + (cols - 1) * tileGap

            readonly property int visibleRows: Plasmoid.itemCount > 0
                ? Math.max(1, Math.min(4, Math.ceil(Plasmoid.itemCount / cols)))
                : 0
            readonly property int gridAreaHeight: visibleRows > 0
                ? (visibleRows * tileSize + (visibleRows - 1) * tileGap)
                : 40
            readonly property int popupHeight: headerHeight + 1 + gridPaddingV * 2 + gridAreaHeight

            implicitWidth: popupWidth
            implicitHeight: popupHeight
            Layout.minimumWidth: popupWidth
            Layout.preferredWidth: popupWidth
            Layout.maximumWidth: popupWidth
            Layout.minimumHeight: popupHeight
            Layout.preferredHeight: popupHeight
            Layout.maximumHeight: popupHeight

            Keys.onEscapePressed: root.popupOpen = false

            // Header ("Apps em segundo plano" + live count)
            RowLayout {
                id: headerRow
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: fullRoot.sidePad
                anchors.rightMargin: fullRoot.sidePad
                height: fullRoot.headerHeight
                spacing: 6

                QQC2.Label {
                    Layout.fillWidth: true
                    text: root.t("tray.title")
                    color: root.cTextSecondary
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }

                QQC2.Label {
                    visible: Plasmoid.itemCount > 0
                    text: String(Plasmoid.itemCount)
                    color: root.cTextMuted
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    textFormat: Text.PlainText
                }
            }

            // Subtle divider
            Rectangle {
                id: divider
                anchors.top: headerRow.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: fullRoot.sidePad - 1
                anchors.rightMargin: fullRoot.sidePad - 1
                height: 1
                color: root.cBorderSubtle
            }

            // Empty state
            QQC2.Label {
                visible: Plasmoid.itemCount === 0
                anchors.top: divider.bottom
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: fullRoot.sidePad
                anchors.rightMargin: fullRoot.sidePad
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: root.t("tray.empty")
                color: root.cTextMuted
                font.pixelSize: 11
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            // Compact 4-column background apps grid
            GridView {
                id: trayGrid
                visible: Plasmoid.itemCount > 0
                anchors.top: divider.bottom
                anchors.topMargin: fullRoot.gridPaddingV
                anchors.bottom: parent.bottom
                anchors.bottomMargin: fullRoot.gridPaddingV
                anchors.left: parent.left
                anchors.leftMargin: fullRoot.sidePad
                width: fullRoot.cols * cellWidth
                cellWidth: fullRoot.tileSize + fullRoot.tileGap
                cellHeight: fullRoot.tileSize + fullRoot.tileGap
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: Plasmoid.itemsModel

                delegate: Item {
                    id: tileCell

                    required property string service
                    required property string itemId
                    required property string title
                    required property string toolTipTitle
                    required property string toolTipSubTitle
                    required property var icon
                    required property string iconName
                    required property bool needsAttention
                    required property bool itemIsMenu

                    width: trayGrid.cellWidth
                    height: trayGrid.cellHeight

                    PlasmaCore.ToolTipArea {
                        width: fullRoot.tileSize
                        height: fullRoot.tileSize
                        mainText: tileCell.toolTipTitle || tileCell.title || tileCell.itemId
                        subText: tileCell.toolTipSubTitle || ""
                        icon: tileCell.icon

                        Rectangle {
                            id: tileBox
                            anchors.fill: parent
                            radius: 9
                            color: (tileMouse.containsMouse || tileCell.needsAttention)
                                ? root.cAccentSoft
                                : root.cTileBg
                            border.width: 1
                            border.color: (tileMouse.containsMouse || tileCell.needsAttention)
                                ? root.cAccentBorder
                                : root.cBorderSubtle

                            Behavior on color { ColorAnimation { duration: 100 } }
                            Behavior on border.color { ColorAnimation { duration: 100 } }

                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: 20
                                height: 20
                                source: tileCell.icon
                                isMask: false
                                active: tileMouse.containsMouse
                            }

                            Rectangle {
                                visible: tileCell.needsAttention
                                width: 5
                                height: 5
                                radius: 2.5
                                color: root.cAccent
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.topMargin: 4
                                anchors.rightMargin: 4
                            }

                            MouseArea {
                                id: tileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                                onClicked: function(mouse) {
                                    const g = tileBox.mapToGlobal(mouse.x, mouse.y);
                                    const pos = Qt.point(Math.round(g.x), Math.round(g.y));
                                    if (mouse.button === Qt.RightButton) {
                                        Plasmoid.openContextMenu(tileCell.service, pos, tileBox);
                                    } else if (mouse.button === Qt.MiddleButton) {
                                        Plasmoid.secondaryActivate(tileCell.service, pos);
                                    } else if (tileCell.itemIsMenu) {
                                        Plasmoid.openContextMenu(tileCell.service, pos, tileBox);
                                    } else {
                                        Plasmoid.activate(tileCell.service, pos, tileBox);
                                    }
                                }

                                onWheel: function(wheel) {
                                    if (wheel.angleDelta.y !== 0) {
                                        Plasmoid.scroll(tileCell.service, wheel.angleDelta.y, "vertical");
                                    }
                                    if (wheel.angleDelta.x !== 0) {
                                        Plasmoid.scroll(tileCell.service, wheel.angleDelta.x, "horizontal");
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
