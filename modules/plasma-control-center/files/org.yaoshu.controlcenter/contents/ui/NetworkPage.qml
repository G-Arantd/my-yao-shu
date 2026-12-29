import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.networkmanagement as PlasmaNM
import "i18n.js" as I18n

Item {
    id: page

    property string lang: "en"
    function t(key, params) { return I18n.tr(lang, key, params); }

    required property PlasmaNM.Handler nmHandler
    required property PlasmaNM.EnabledConnections enabledConnections
    required property PlasmaNM.AvailableDevices availableDevices
    required property PlasmaNM.AppletProxyModel appletProxyModel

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

    property string passwordPromptKey: ""
    property bool localSpinning: false

    signal backRequested()
    signal closePopupRequested()
    signal refreshRequested()

    implicitWidth: 348
    implicitHeight: pageLayout.implicitHeight

    function triggerRefresh() {
        localSpinning = true;
        spinTimer.restart();
        page.refreshRequested();
        if (nmHandler && availableDevices && enabledConnections
            && availableDevices.wirelessDeviceAvailable
            && enabledConnections.wirelessEnabled) {
            nmHandler.requestScan();
        }
    }

    Timer {
        id: spinTimer
        interval: 900
        repeat: false
        onTriggered: page.localSpinning = false
    }

    Timer {
        id: rescanAfterToggleTimer
        interval: 1600
        repeat: false
        onTriggered: page.triggerRefresh()
    }

    Connections {
        target: page.enabledConnections
        function onWirelessEnabledChanged() {
            page.passwordPromptKey = "";
            page.refreshRequested();
            if (page.enabledConnections && page.enabledConnections.wirelessEnabled) {
                rescanAfterToggleTimer.restart();
            }
        }
        function onNetworkingEnabledChanged() {
            page.passwordPromptKey = "";
            page.refreshRequested();
        }
    }

    Component.onCompleted: {
        if (availableDevices && enabledConnections && nmHandler
            && availableDevices.wirelessDeviceAvailable
            && enabledConnections.wirelessEnabled) {
            nmHandler.requestScan();
        }
    }

    function needsPasswordPrompt(uuid: string, connType: int, secType: int): bool {
        if (uuid && uuid.length > 0) {
            return false;
        }
        if (connType !== PlasmaNM.Enums.Wireless) {
            return false;
        }
        return secType === PlasmaNM.Enums.StaticWep
            || secType === PlasmaNM.Enums.WpaPsk
            || secType === PlasmaNM.Enums.Wpa2Psk
            || secType === PlasmaNM.Enums.SAE;
    }

    function isEnterpriseUnsaved(uuid: string, connType: int, secType: int): bool {
        if (uuid && uuid.length > 0) {
            return false;
        }
        if (connType !== PlasmaNM.Enums.Wireless) {
            return false;
        }
        return secType === PlasmaNM.Enums.WpaEap
            || secType === PlasmaNM.Enums.Wpa2Eap
            || secType === PlasmaNM.Enums.Wpa3SuiteB192
            || secType === PlasmaNM.Enums.Leap
            || secType === PlasmaNM.Enums.DynamicWep;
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
                    text: page.t("net.pageTitle")
                    color: page.textPrimaryColor
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                // Scan / refresh button
                Rectangle {
                    visible: page.enabledConnections && page.enabledConnections.networkingEnabled
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 8
                    color: scanMouse.containsMouse ? page.tileHoverColor : "transparent"

                    Kirigami.Icon {
                        id: scanIcon
                        anchors.centerIn: parent
                        width: 15
                        height: 15
                        source: "view-refresh"
                        color: (page.localSpinning || (page.nmHandler && page.nmHandler.scanning))
                            ? page.accentHoverColor
                            : page.textSecondaryColor

                        RotationAnimation on rotation {
                            from: 0
                            to: 360
                            duration: 700
                            loops: Animation.Infinite
                            running: page.localSpinning || (page.nmHandler !== null && page.nmHandler.scanning)
                            onRunningChanged: {
                                if (!running) {
                                    scanIcon.rotation = 0;
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: scanMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.triggerRefresh()
                    }

                    QQC2.ToolTip.visible: scanMouse.containsMouse
                    QQC2.ToolTip.delay: 450
                    QQC2.ToolTip.text: (page.localSpinning || (page.nmHandler && page.nmHandler.scanning))
                        ? page.t("net.refreshing")
                        : page.t("net.refresh")
                }

                // Wi-Fi toggle switch
                Rectangle {
                    id: wifiSwitch
                    visible: page.availableDevices.wirelessDeviceAvailable
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 20
                    radius: 10
                    color: page.enabledConnections.wirelessEnabled ? page.accentColor : page.trackBgColor
                    border.width: 1
                    border.color: page.enabledConnections.wirelessEnabled ? page.accentBorderColor : page.borderColor
                    opacity: page.enabledConnections.wirelessHwEnabled ? 1.0 : 0.45

                    Behavior on color { ColorAnimation { duration: 150 } }

                    Rectangle {
                        width: 14
                        height: 14
                        radius: 7
                        y: 3
                        x: page.enabledConnections.wirelessEnabled ? 21 : 3
                        color: page.enabledConnections.wirelessEnabled ? page.textOnAccentColor : page.textPrimaryColor

                        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: page.enabledConnections.wirelessHwEnabled
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            page.passwordPromptKey = "";
                            page.nmHandler.enableWireless(!page.enabledConnections.wirelessEnabled);
                        }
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

        // Network list area
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: networkListView.count > 0
                ? Math.min(286, Math.max(92, networkListView.contentHeight + 20))
                : 112

            ListView {
                id: networkListView
                readonly property int scrollReserve: netScrollBar.size < 1.0 ? 10 : 0

                anchors.fill: parent
                anchors.margins: 10
                spacing: 6
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: page.appletProxyModel

                QQC2.ScrollBar.vertical: QQC2.ScrollBar {
                    id: netScrollBar
                    policy: QQC2.ScrollBar.AsNeeded
                    width: 6
                    background: Item {}
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: Qt.rgba(page.borderColor.r, page.borderColor.g, page.borderColor.b,
                            netScrollBar.pressed ? 0.55 : (netScrollBar.hovered ? 0.38 : 0.22))
                    }
                }

                delegate: Rectangle {
                    id: netItem

                    property bool showPassword: false
                    onShowingPasswordChanged: {
                        if (!showingPassword) {
                            showPassword = false;
                        }
                    }

                    readonly property string itemName: model.ItemUniqueName || page.t("net.fallbackName")
                    readonly property string itemIcon: model.ConnectionIcon || (model.Type === PlasmaNM.Enums.Wired ? "network-wired" : "network-wireless")
                    readonly property string connPath: model.ConnectionPath || ""
                    readonly property int connState: model.ConnectionState
                    readonly property string devPath: model.DevicePath || ""
                    readonly property string specPath: model.SpecificPath || ""
                    readonly property int signalStrength: model.Signal !== undefined ? model.Signal : 0
                    readonly property int connType: model.Type
                    readonly property int secType: model.SecurityType
                    readonly property string secString: model.SecurityTypeString || ""
                    readonly property string connUuid: model.Uuid || ""

                    readonly property bool isActivated: connState === PlasmaNM.Enums.Activated
                    readonly property bool isActivating: connState === PlasmaNM.Enums.Activating
                    readonly property string promptKey: devPath + "|" + specPath + "|" + itemName
                    readonly property bool showingPassword: page.passwordPromptKey === promptKey && !isActivated && !isActivating

                    readonly property string metaText: {
                        if (isActivated) {
                            if (connType === PlasmaNM.Enums.Wireless && signalStrength > 0) {
                                return page.t("net.connectedSignal", { pct: signalStrength });
                            }
                            return page.t("common.connected");
                        }
                        if (isActivating) {
                            return page.t("net.connecting");
                        }
                        const parts = [];
                        if (connType === PlasmaNM.Enums.Wired) {
                            parts.push(page.t("net.wired"));
                        } else if (connType === PlasmaNM.Enums.Wireless) {
                            if (signalStrength > 0) {
                                parts.push(page.t("net.signal", { pct: signalStrength }));
                            } else {
                                parts.push(page.t("net.wifi"));
                            }
                        } else if (connType === PlasmaNM.Enums.Vpn) {
                            parts.push(page.t("net.vpn"));
                        } else {
                            parts.push(page.t("net.fallbackName"));
                        }
                        if (connUuid.length > 0) {
                            parts.push(page.t("net.saved"));
                        } else if (secString.length > 0) {
                            parts.push(secString);
                        }
                        return parts.join(" · ");
                    }

                    function triggerAction() {
                        if (isActivated || isActivating) {
                            page.passwordPromptKey = "";
                            page.nmHandler.deactivateConnection(connPath, devPath);
                            return;
                        }
                        if (page.needsPasswordPrompt(connUuid, connType, secType)) {
                            page.passwordPromptKey = showingPassword ? "" : promptKey;
                            if (page.passwordPromptKey === promptKey) {
                                passwordInput.forceActiveFocus();
                            }
                            return;
                        }
                        if (page.isEnterpriseUnsaved(connUuid, connType, secType)) {
                            KCM.KCMLauncher.openSystemSettings("kcm_networkmanagement");
                            page.closePopupRequested();
                            return;
                        }
                        page.passwordPromptKey = "";
                        if (connUuid.length === 0 && connType === PlasmaNM.Enums.Wireless && secType === PlasmaNM.Enums.NoneSecurity) {
                            page.nmHandler.addAndActivateConnection(devPath, specPath);
                        } else {
                            page.nmHandler.activateConnection(connPath, devPath, specPath);
                        }
                    }

                    width: networkListView.width - networkListView.scrollReserve
                    implicitHeight: itemCol.implicitHeight + 18
                    height: implicitHeight
                    radius: 10
                    color: isActivated
                        ? page.accentSoftColor
                        : (rowHover.containsMouse ? page.tileHoverColor : page.tileBgColor)
                    border.width: 1
                    border.color: isActivated ? page.accentBorderColor : "transparent"

                    Behavior on color { ColorAnimation { duration: 140 } }

                    MouseArea {
                        id: rowHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }

                    ColumnLayout {
                        id: itemCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 11
                        anchors.rightMargin: 11
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Item {
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20

                                Kirigami.Icon {
                                    anchors.fill: parent
                                    visible: !netItem.isActivating
                                    source: netItem.itemIcon
                                    color: page.textPrimaryColor
                                }

                                QQC2.BusyIndicator {
                                    anchors.fill: parent
                                    running: netItem.isActivating
                                    visible: netItem.isActivating
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                QQC2.Label {
                                    Layout.fillWidth: true
                                    text: netItem.itemName
                                    color: page.textPrimaryColor
                                    font.pixelSize: 13
                                    font.weight: netItem.isActivated ? Font.DemiBold : Font.Medium
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                }

                                QQC2.Label {
                                    Layout.fillWidth: true
                                    text: netItem.metaText
                                    color: page.textSecondaryColor
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                }
                            }

                            Rectangle {
                                implicitWidth: actionLbl.implicitWidth + 18
                                implicitHeight: 26
                                radius: 7
                                color: (netItem.isActivated || netItem.isActivating)
                                    ? (actionMouse.containsMouse ? page.accentHoverColor : page.accentColor)
                                    : (actionMouse.containsMouse ? page.tileHoverColor : page.tileBgColor)
                                border.width: (netItem.isActivated || netItem.isActivating) ? 0 : 1
                                border.color: page.borderColor

                                QQC2.Label {
                                    id: actionLbl
                                    anchors.centerIn: parent
                                    text: (netItem.isActivated || netItem.isActivating) ? page.t("common.disconnect") : page.t("common.connect")
                                    color: (netItem.isActivated || netItem.isActivating) ? page.textOnAccentColor : page.textPrimaryColor
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    id: actionMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: netItem.triggerAction()
                                }
                            }
                        }

                        // Inline password prompt for unsaved protected Wi-Fi
                        RowLayout {
                            Layout.fillWidth: true
                            visible: netItem.showingPassword
                            spacing: 6

                            QQC2.TextField {
                                id: passwordInput
                                Layout.fillWidth: true
                                implicitHeight: 28
                                placeholderText: page.t("net.passwordPlaceholder")
                                echoMode: netItem.showPassword ? TextInput.Normal : TextInput.Password
                                color: page.textPrimaryColor
                                placeholderTextColor: page.textMutedColor
                                font.pixelSize: 12
                                leftPadding: 8
                                rightPadding: 30
                                background: Rectangle {
                                    radius: 7
                                    color: page.footerBgColor
                                    border.width: 1
                                    border.color: passwordInput.activeFocus ? page.accentColor : page.borderColor
                                }
                                onAccepted: {
                                    if (text.length > 0) {
                                        page.nmHandler.addAndActivateConnection(netItem.devPath, netItem.specPath, text);
                                        text = "";
                                        netItem.showPassword = false;
                                        page.passwordPromptKey = "";
                                    }
                                }

                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.rightMargin: 3
                                    width: 22
                                    height: 22
                                    radius: 6
                                    color: eyeMouse.containsMouse ? page.tileHoverColor : "transparent"

                                    Kirigami.Icon {
                                        anchors.centerIn: parent
                                        width: 15
                                        height: 15
                                        roundToIconSize: false
                                        smooth: true
                                        source: netItem.showPassword ? "password-show-off-symbolic" : "password-show-on-symbolic"
                                        color: eyeMouse.containsMouse ? page.textPrimaryColor : page.textSecondaryColor
                                    }

                                    MouseArea {
                                        id: eyeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: netItem.showPassword = !netItem.showPassword
                                    }

                                    QQC2.ToolTip.visible: eyeMouse.containsMouse
                                    QQC2.ToolTip.delay: 400
                                    QQC2.ToolTip.text: netItem.showPassword ? page.t("net.hidePassword") : page.t("net.showPassword")
                                }
                            }

                            Rectangle {
                                implicitWidth: pwdConfirmLbl.implicitWidth + 16
                                implicitHeight: 28
                                radius: 7
                                color: passwordInput.text.length > 0
                                    ? (pwdConfirmMouse.containsMouse ? page.accentHoverColor : page.accentColor)
                                    : page.tileBgColor
                                opacity: passwordInput.text.length > 0 ? 1.0 : 0.5

                                QQC2.Label {
                                    id: pwdConfirmLbl
                                    anchors.centerIn: parent
                                    text: page.t("net.join")
                                    color: passwordInput.text.length > 0 ? page.textOnAccentColor : page.textPrimaryColor
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    id: pwdConfirmMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: passwordInput.text.length > 0
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        page.nmHandler.addAndActivateConnection(netItem.devPath, netItem.specPath, passwordInput.text);
                                        passwordInput.text = "";
                                        page.passwordPromptKey = "";
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Empty state
            QQC2.Label {
                anchors.centerIn: parent
                width: parent.width - 36
                visible: networkListView.count === 0
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                color: page.textMutedColor
                font.pixelSize: 12
                text: !page.enabledConnections.networkingEnabled
                    ? page.t("net.emptyDisabled")
                    : (page.availableDevices.wirelessDeviceAvailable && !page.enabledConnections.wirelessEnabled
                        ? page.t("net.emptyWifiOff")
                        : page.t("net.emptyNone"))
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
                    text: page.t("net.footerSettings")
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
                    KCM.KCMLauncher.openSystemSettings("kcm_networkmanagement");
                    page.closePopupRequested();
                }
            }
        }
    }
}
