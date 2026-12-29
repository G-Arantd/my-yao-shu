import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.bluezqt as BluezQt
import "i18n.js" as I18n

Item {
    id: page

    property string lang: "en"
    function t(key, params) { return I18n.tr(lang, key, params); }

    property color accentColor: "#785AC4"
    property color accentHoverColor: "#7F6DB0"
    property color accentSoftColor: Qt.rgba(120 / 255, 90 / 255, 196 / 255, 0.22)
    property color accentBorderColor: Qt.rgba(178 / 255, 148 / 255, 255 / 255, 0.45)
    property color textPrimaryColor: "#F6F2FF"
    property color textSecondaryColor: "#E1D0FB"
    property color textMutedColor: "#9B7CCB"
    property color textOnAccentColor: "#E1D0FB"
    property color tileBgColor: Qt.rgba(123 / 255, 106 / 255, 169 / 255, 0.12)
    property color tileHoverColor: Qt.rgba(123 / 255, 106 / 255, 169 / 255, 0.18)
    property color trackBgColor: Qt.rgba(123 / 255, 106 / 255, 169 / 255, 0.22)
    property color borderColor: Qt.rgba(207 / 255, 189 / 255, 255 / 255, 0.18)
    property color borderSubtleColor: Qt.rgba(207 / 255, 189 / 255, 255 / 255, 0.12)
    property color footerBgColor: Qt.rgba(36 / 255, 29 / 255, 53 / 255, 0.62)
    property color statusOkColor: "#A6E3A1"
    property color dangerColor: "#F38BA8"

    readonly property var btAdapters: BluezQt.Manager.adapters
    readonly property BluezQt.Adapter adapter: BluezQt.Manager.usableAdapter
        ? BluezQt.Manager.usableAdapter
        : (btAdapters && btAdapters.length > 0 ? btAdapters[0] : null)
    readonly property bool hasAdapter: adapter !== null
        || (btAdapters !== undefined && btAdapters !== null && btAdapters.length > 0)
    readonly property bool btPowered: BluezQt.Manager.usableAdapter !== null
        && BluezQt.Manager.usableAdapter.powered
        && !BluezQt.Manager.bluetoothBlocked
    property bool discoveryStartedHere: false

    readonly property int pairedCount: {
        const list = BluezQt.Manager.devices;
        if (!list) {
            return 0;
        }
        let count = 0;
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].paired) {
                count++;
            }
        }
        return count;
    }

    signal backRequested()
    signal closePopupRequested()

    implicitWidth: 348
    implicitHeight: pageLayout.implicitHeight

    Component.onDestruction: {
        if (discoveryStartedHere && adapter && adapter.discovering) {
            adapter.stopDiscovery();
        }
    }

    function toggleBluetoothPower() {
        const list = BluezQt.Manager.adapters;
        const targetOn = !btPowered;
        if (targetOn) {
            if (BluezQt.Manager.bluetoothBlocked) {
                BluezQt.Manager.bluetoothBlocked = false;
            }
            if (list && list.length > 0) {
                for (let i = 0; i < list.length; ++i) {
                    if (list[i]) {
                        list[i].powered = true;
                    }
                }
            } else if (adapter) {
                adapter.powered = true;
            }
        } else {
            if (discoveryStartedHere && adapter && adapter.discovering) {
                adapter.stopDiscovery();
                discoveryStartedHere = false;
            }
            if (list && list.length > 0) {
                for (let i = 0; i < list.length; ++i) {
                    if (list[i]) {
                        list[i].powered = false;
                    }
                }
            } else if (adapter) {
                adapter.powered = false;
            }
        }
    }

    function toggleDiscovery() {
        if (!adapter || !btPowered) {
            return;
        }
        if (adapter.discovering) {
            adapter.stopDiscovery();
            discoveryStartedHere = false;
        } else {
            adapter.startDiscovery();
            discoveryStartedHere = true;
        }
    }

    BluezQt.DevicesModel {
        id: btDevicesModel
    }

    ColumnLayout {
        id: pageLayout
        anchors.fill: parent
        spacing: 0

        // Header
        Item {
            Layout.fillWidth: true
            implicitHeight: 50

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 14
                spacing: 8

                Rectangle {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    radius: 8
                    color: backMouse.containsMouse ? page.tileHoverColor : "transparent"

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        source: "go-previous-symbolic"
                        color: page.textPrimaryColor
                    }

                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.backRequested()
                    }
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    text: page.t("bt.pageTitle")
                    color: page.textPrimaryColor
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                // Discovery button
                Rectangle {
                    visible: page.btPowered
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 8
                    color: (page.adapter && page.adapter.discovering)
                        ? page.accentSoftColor
                        : (discMouse.containsMouse ? page.tileHoverColor : "transparent")
                    border.width: (page.adapter && page.adapter.discovering) ? 1 : 0
                    border.color: page.accentBorderColor

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 15
                        height: 15
                        source: "view-refresh"
                        color: (page.adapter && page.adapter.discovering) ? page.textPrimaryColor : page.textSecondaryColor
                    }

                    MouseArea {
                        id: discMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.toggleDiscovery()
                    }

                    QQC2.ToolTip.visible: discMouse.containsMouse
                    QQC2.ToolTip.delay: 450
                    QQC2.ToolTip.text: (page.adapter && page.adapter.discovering) ? page.t("bt.stopDiscovery") : page.t("bt.scanDevices")
                }

                // Power toggle switch
                Rectangle {
                    visible: page.hasAdapter
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 20
                    radius: 10
                    color: page.btPowered ? page.accentColor : page.trackBgColor
                    border.width: 1
                    border.color: page.btPowered ? page.accentBorderColor : page.borderColor

                    Behavior on color { ColorAnimation { duration: 150 } }

                    Rectangle {
                        width: 14
                        height: 14
                        radius: 7
                        y: 3
                        x: page.btPowered ? 21 : 3
                        color: page.btPowered ? page.textOnAccentColor : page.textPrimaryColor

                        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.toggleBluetoothPower()
                    }
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: page.borderSubtleColor
            }
        }

        // Paired devices list
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: (page.btPowered && page.pairedCount > 0)
                ? Math.min(286, Math.max(92, btListCol.implicitHeight + 20))
                : 112

            Flickable {
                id: btFlickable
                readonly property int scrollReserve: btScrollBar.size < 1.0 ? 10 : 0

                anchors.fill: parent
                anchors.margins: 10
                visible: page.btPowered && page.pairedCount > 0
                clip: true
                contentWidth: width
                contentHeight: btListCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                QQC2.ScrollBar.vertical: QQC2.ScrollBar {
                    id: btScrollBar
                    policy: QQC2.ScrollBar.AsNeeded
                    width: 6
                    background: Item {}
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: Qt.rgba(page.borderColor.r, page.borderColor.g, page.borderColor.b,
                            btScrollBar.pressed ? 0.55 : (btScrollBar.hovered ? 0.38 : 0.22))
                    }
                }

                ColumnLayout {
                    id: btListCol
                    width: btFlickable.width - btFlickable.scrollReserve
                    spacing: 6

                    Repeater {
                        model: btDevicesModel

                        delegate: Rectangle {
                            id: devCard

                            required property var model

                            readonly property BluezQt.Device btDevice: model.Device
                            readonly property bool isPaired: btDevice !== null && btDevice.paired
                            readonly property bool isConnected: btDevice !== null && btDevice.connected
                            readonly property string devName: btDevice
                                ? (btDevice.friendlyName || btDevice.name || btDevice.address || page.t("bt.deviceFallback"))
                                : ""
                            readonly property string devIcon: (btDevice && btDevice.icon)
                                ? btDevice.icon
                                : "network-bluetooth-activated"
                            readonly property string devMeta: {
                                if (!btDevice) {
                                    return "";
                                }
                                if (isConnected) {
                                    if (btDevice.battery) {
                                        return page.t("bt.connectedBattery", { pct: btDevice.battery.percentage });
                                    }
                                    return page.t("common.connected");
                                }
                                return page.t("bt.pairedDisconnected");
                            }

                            visible: isPaired
                            Layout.fillWidth: true
                            implicitHeight: devRow.implicitHeight + 18
                            radius: 10
                            color: isConnected
                                ? page.accentSoftColor
                                : (devHover.containsMouse ? page.tileHoverColor : page.tileBgColor)
                            border.width: 1
                            border.color: isConnected ? page.accentBorderColor : "transparent"

                            Behavior on color { ColorAnimation { duration: 140 } }

                            MouseArea {
                                id: devHover
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.NoButton
                            }

                            RowLayout {
                                id: devRow
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 11
                                anchors.rightMargin: 11
                                spacing: 10

                                Kirigami.Icon {
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    source: devCard.devIcon
                                    color: page.textPrimaryColor
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: devCard.devName
                                        color: page.textPrimaryColor
                                        font.pixelSize: 13
                                        font.weight: devCard.isConnected ? Font.DemiBold : Font.Medium
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }

                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: devCard.devMeta
                                        color: page.textSecondaryColor
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }
                                }

                                Rectangle {
                                    implicitWidth: btActLbl.implicitWidth + 18
                                    implicitHeight: 26
                                    radius: 7
                                    color: devCard.isConnected
                                        ? (btActMouse.containsMouse ? page.accentHoverColor : page.accentColor)
                                        : (btActMouse.containsMouse ? page.tileHoverColor : page.tileBgColor)
                                    border.width: devCard.isConnected ? 0 : 1
                                    border.color: page.borderColor

                                    QQC2.Label {
                                        id: btActLbl
                                        anchors.centerIn: parent
                                        text: devCard.isConnected ? page.t("common.disconnect") : page.t("common.connect")
                                        color: devCard.isConnected ? page.textOnAccentColor : page.textPrimaryColor
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                    }

                                    MouseArea {
                                        id: btActMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (!devCard.btDevice) {
                                                return;
                                            }
                                            if (devCard.isConnected) {
                                                devCard.btDevice.disconnectFromDevice();
                                            } else {
                                                devCard.btDevice.connectToDevice();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Empty / off / unavailable state
            QQC2.Label {
                anchors.centerIn: parent
                width: parent.width - 36
                visible: !page.btPowered || page.pairedCount === 0
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                color: page.textMutedColor
                font.pixelSize: 12
                text: !page.hasAdapter
                    ? page.t("bt.emptyNoAdapter")
                    : (!page.btPowered
                        ? page.t("bt.emptyOff")
                        : page.t("bt.emptyNoPaired"))
            }
        }

        // Footer KCM link
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            Layout.bottomMargin: 4
            implicitHeight: 38
            radius: 10
            color: footerMouse.containsMouse ? page.tileBgColor : "transparent"

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 4
                anchors.rightMargin: 4
                height: 1
                color: page.borderSubtleColor
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14

                QQC2.Label {
                    Layout.fillWidth: true
                    text: page.t("bt.footerSettings")
                    color: footerMouse.containsMouse ? page.textPrimaryColor : page.textSecondaryColor
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }

                Kirigami.Icon {
                    Layout.preferredWidth: 14
                    Layout.preferredHeight: 14
                    source: "go-next-symbolic"
                    color: footerMouse.containsMouse ? page.textPrimaryColor : page.textSecondaryColor
                }
            }

            MouseArea {
                id: footerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    KCM.KCMLauncher.openSystemSettings("kcm_bluetooth");
                    page.closePopupRequested();
                }
            }
        }
    }
}
