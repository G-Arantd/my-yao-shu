import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.notificationmanager as NotificationManager
import "i18n.js" as I18n

Item {
    id: page

    property string lang: "en"
    function t(key, params) { return I18n.tr(lang, key, params); }

    required property NotificationManager.Notifications notifModel
    required property bool isDndActive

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

    signal backRequested()
    signal closePopupRequested()
    signal toggleDndRequested()

    implicitWidth: 348
    implicitHeight: pageLayout.implicitHeight

    Component.onCompleted: {
        if (notifModel) {
            notifModel.lastRead = new Date();
        }
    }

    function stripMarkup(raw: string): string {
        if (!raw) {
            return "";
        }
        return String(raw)
            .replace(/<\?xml[^>]*\?>/gi, "")
            .replace(/<br\s*\/?>/gi, "\n")
            .replace(/<\/p>\s*<p[^>]*>/gi, "\n")
            .replace(/<[^>]+>/g, "")
            .replace(/&nbsp;/gi, " ")
            .replace(/&amp;/gi, "&")
            .replace(/&lt;/gi, "<")
            .replace(/&gt;/gi, ">")
            .replace(/&quot;/gi, "\"")
            .replace(/&#39;|&apos;/gi, "'")
            .replace(/\s+\n/g, "\n")
            .replace(/\n{3,}/g, "\n\n")
            .trim();
    }

    function clearAllNotifications() {
        if (!notifModel) {
            return;
        }
        notifModel.clear(NotificationManager.Notifications.ClearExpired);
        for (let i = notifModel.count - 1; i >= 0; --i) {
            notifModel.close(notifModel.index(i, 0));
        }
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
                    text: page.t("notif.pageTitle")
                    color: page.textPrimaryColor
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Rectangle {
                    implicitWidth: clearLbl.implicitWidth + 18
                    implicitHeight: 26
                    radius: 7
                    color: clearMouse.containsMouse && page.notifModel.count > 0
                        ? page.tileHoverColor
                        : page.tileBgColor
                    border.width: 1
                    border.color: page.borderColor
                    opacity: page.notifModel.count > 0 ? 1.0 : 0.45

                    QQC2.Label {
                        id: clearLbl
                        anchors.centerIn: parent
                        text: page.t("notif.clearAll")
                        color: page.textPrimaryColor
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: page.notifModel.count > 0
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.clearAllNotifications()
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

        // Compact Do Not Disturb toggle row
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 10
            Layout.topMargin: 10
            implicitHeight: 38
            radius: 10
            color: page.isDndActive ? page.accentSoftColor : page.tileBgColor
            border.width: 1
            border.color: page.isDndActive ? page.accentBorderColor : page.borderSubtleColor

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 11
                anchors.rightMargin: 11
                spacing: 8

                Kirigami.Icon {
                    Layout.preferredWidth: 16
                    Layout.preferredHeight: 16
                    source: page.isDndActive ? "notifications-disabled" : "notifications"
                    color: page.textPrimaryColor
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    text: page.t("notif.dnd")
                    color: page.textPrimaryColor
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                Rectangle {
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 20
                    radius: 10
                    color: page.isDndActive ? page.accentColor : page.trackBgColor
                    border.width: 1
                    border.color: page.isDndActive ? page.accentBorderColor : page.borderColor

                    Behavior on color { ColorAnimation { duration: 150 } }

                    Rectangle {
                        width: 14
                        height: 14
                        radius: 7
                        y: 3
                        x: page.isDndActive ? 21 : 3
                        color: page.isDndActive ? page.textOnAccentColor : page.textPrimaryColor

                        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.toggleDndRequested()
                    }
                }
            }
        }

        // Notifications list
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: (page.notifModel && page.notifModel.count > 0)
                ? Math.min(260, Math.max(96, notifListView.contentHeight + 20))
                : 110

            ListView {
                id: notifListView
                readonly property int scrollReserve: notifScrollBar.size < 1.0 ? 10 : 0

                anchors.fill: parent
                anchors.margins: 10
                spacing: 6
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: page.notifModel

                QQC2.ScrollBar.vertical: QQC2.ScrollBar {
                    id: notifScrollBar
                    policy: QQC2.ScrollBar.AsNeeded
                    width: 6
                    background: Item {}
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: Qt.rgba(page.borderColor.r, page.borderColor.g, page.borderColor.b,
                            notifScrollBar.pressed ? 0.55 : (notifScrollBar.hovered ? 0.38 : 0.22))
                    }
                }

                delegate: Rectangle {
                    id: notifCard

                    required property int index
                    required property var summary
                    required property var body
                    required property var applicationName
                    required property var applicationIconName

                    readonly property string appText: applicationName ? String(applicationName) : page.t("notif.systemApp")
                    readonly property string summaryText: summary ? page.stripMarkup(String(summary)) : ""
                    readonly property string bodyText: body ? page.stripMarkup(String(body)) : ""
                    readonly property string appIcon: applicationIconName ? String(applicationIconName) : "notifications"

                    width: notifListView.width - notifListView.scrollReserve
                    implicitHeight: notifRow.implicitHeight + 18
                    height: implicitHeight
                    radius: 10
                    color: page.tileBgColor
                    border.width: 1
                    border.color: page.borderColor

                    RowLayout {
                        id: notifRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 9
                        anchors.leftMargin: 11
                        anchors.rightMargin: 9
                        spacing: 8

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Kirigami.Icon {
                                    Layout.preferredWidth: 14
                                    Layout.preferredHeight: 14
                                    source: notifCard.appIcon
                                    color: page.accentHoverColor
                                }

                                QQC2.Label {
                                    Layout.fillWidth: true
                                    text: notifCard.appText
                                    color: page.accentHoverColor
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                }
                            }

                            QQC2.Label {
                                visible: notifCard.summaryText.length > 0
                                Layout.fillWidth: true
                                text: notifCard.summaryText
                                color: page.textPrimaryColor
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }

                            QQC2.Label {
                                visible: notifCard.bodyText.length > 0
                                Layout.fillWidth: true
                                text: notifCard.bodyText
                                color: page.textSecondaryColor
                                font.pixelSize: 12
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: 26
                            Layout.preferredHeight: 26
                            radius: 7
                            color: dismissMouse.containsMouse ? page.tileHoverColor : "transparent"

                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: 13
                                height: 13
                                source: "window-close"
                                color: page.textSecondaryColor
                            }

                            MouseArea {
                                id: dismissMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: page.notifModel.close(page.notifModel.index(notifCard.index, 0))
                            }

                            QQC2.ToolTip.visible: dismissMouse.containsMouse
                            QQC2.ToolTip.delay: 450
                            QQC2.ToolTip.text: page.t("notif.dismiss")
                        }
                    }
                }
            }

            // Empty state
            QQC2.Label {
                anchors.centerIn: parent
                width: parent.width - 36
                visible: page.notifModel.count === 0
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                color: page.textMutedColor
                font.pixelSize: 12
                text: page.t("notif.empty")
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
                    text: page.t("notif.footerSettings")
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
                    KCM.KCMLauncher.openSystemSettings("kcm_notifications");
                    page.closePopupRequested();
                }
            }
        }
    }
}
