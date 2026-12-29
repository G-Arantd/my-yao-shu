import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQml
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.private.volume as PlasmaVolume
import "i18n.js" as I18n

Item {
    id: page

    property string lang: "en"
    function t(key, params) { return I18n.tr(lang, key, params); }

    readonly property int normalVolume: 65536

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

    implicitWidth: 348
    implicitHeight: pageLayout.implicitHeight

    PlasmaVolume.SinkModel {
        id: rawSinkModel
    }

    PlasmaVolume.PulseObjectFilterModel {
        id: sinkFilterModel
        sourceModel: rawSinkModel
    }

    PlasmaVolume.SinkInputModel {
        id: rawSinkInputModel
    }

    PlasmaVolume.PulseObjectFilterModel {
        id: sinkInputFilterModel
        sourceModel: rawSinkInputModel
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
                    text: page.t("audio.pageTitle")
                    color: page.textPrimaryColor
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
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

        // Scrollable outputs + app mixer
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: Math.min(300, Math.max(120, audioCol.implicitHeight + 20))

            Flickable {
                id: audioFlickable
                readonly property int scrollReserve: audioScrollBar.size < 1.0 ? 10 : 0

                anchors.fill: parent
                anchors.margins: 10
                clip: true
                contentWidth: width
                contentHeight: audioCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                QQC2.ScrollBar.vertical: QQC2.ScrollBar {
                    id: audioScrollBar
                    policy: QQC2.ScrollBar.AsNeeded
                    width: 6
                    background: Item {}
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: Qt.rgba(page.borderColor.r, page.borderColor.g, page.borderColor.b,
                            audioScrollBar.pressed ? 0.55 : (audioScrollBar.hovered ? 0.38 : 0.22))
                    }
                }

                ColumnLayout {
                    id: audioCol
                    width: audioFlickable.width - audioFlickable.scrollReserve
                    spacing: 6

                    // Section: Outputs
                    QQC2.Label {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.topMargin: 2
                        text: page.t("audio.sectionOutputs")
                        color: page.textMutedColor
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.6
                    }

                    Repeater {
                        id: sinkRepeater
                        model: sinkFilterModel

                        delegate: Rectangle {
                            id: sinkCard

                            required property var model

                            readonly property var sinkObj: model.PulseObject
                            readonly property bool isDefaultSink: sinkObj ? Boolean(sinkObj.default) : false
                            readonly property string sinkTitle: sinkObj
                                ? (sinkObj.description || sinkObj.name || page.t("audio.outputFallback"))
                                : page.t("audio.outputFallback")
                            readonly property string sinkIcon: (sinkObj && sinkObj.iconName)
                                ? sinkObj.iconName
                                : "audio-speakers"
                            readonly property int sinkPct: sinkObj
                                ? Math.round((sinkObj.volume / page.normalVolume) * 100)
                                : 0
                            readonly property string sinkMeta: {
                                if (!sinkObj) {
                                    return "";
                                }
                                const base = isDefaultSink ? page.t("audio.defaultOutput") : page.t("audio.available");
                                return sinkObj.muted
                                    ? page.t("audio.metaMuted", { status: base })
                                    : page.t("audio.metaLevel", { status: base, pct: sinkPct });
                            }

                            Layout.fillWidth: true
                            implicitHeight: sinkRow.implicitHeight + 18
                            radius: 10
                            color: isDefaultSink
                                ? page.accentSoftColor
                                : (sinkMouse.containsMouse ? page.tileHoverColor : page.tileBgColor)
                            border.width: 1
                            border.color: isDefaultSink ? page.accentBorderColor : "transparent"

                            Behavior on color { ColorAnimation { duration: 140 } }

                            MouseArea {
                                id: sinkMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (sinkCard.sinkObj && !sinkCard.isDefaultSink) {
                                        sinkCard.sinkObj.default = true;
                                    }
                                }
                            }

                            RowLayout {
                                id: sinkRow
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 11
                                anchors.rightMargin: 11
                                spacing: 10

                                Kirigami.Icon {
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    source: sinkCard.sinkIcon
                                    color: page.textPrimaryColor
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: sinkCard.sinkTitle
                                        color: page.textPrimaryColor
                                        font.pixelSize: 13
                                        font.weight: sinkCard.isDefaultSink ? Font.DemiBold : Font.Medium
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }

                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: sinkCard.sinkMeta
                                        color: page.textSecondaryColor
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }
                                }

                                Rectangle {
                                    implicitWidth: sinkBtnLbl.implicitWidth + 18
                                    implicitHeight: 24
                                    radius: 7
                                    color: sinkCard.isDefaultSink ? page.accentColor : page.tileBgColor
                                    border.width: sinkCard.isDefaultSink ? 0 : 1
                                    border.color: page.borderColor

                                    QQC2.Label {
                                        id: sinkBtnLbl
                                        anchors.centerIn: parent
                                        text: sinkCard.isDefaultSink ? page.t("audio.active") : page.t("audio.use")
                                        color: sinkCard.isDefaultSink ? page.textOnAccentColor : page.textPrimaryColor
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                    }
                                }
                            }
                        }
                    }

                    QQC2.Label {
                        visible: sinkRepeater.count === 0
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        Layout.bottomMargin: 6
                        horizontalAlignment: Text.AlignHCenter
                        text: page.t("audio.emptyOutputs")
                        color: page.textMutedColor
                        font.pixelSize: 12
                    }

                    // Section: Per-app mixer
                    QQC2.Label {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.topMargin: 8
                        text: page.t("audio.sectionApps")
                        color: page.textMutedColor
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.6
                    }

                    Repeater {
                        id: appMixerRepeater
                        model: sinkInputFilterModel

                        delegate: Rectangle {
                            id: appCard

                            required property var model

                            readonly property var streamObj: model.PulseObject
                            readonly property bool isVisibleStream: streamObj !== null && !streamObj.virtualStream
                            readonly property string appName: {
                                if (!streamObj) {
                                    return page.t("audio.appFallback");
                                }
                                if (streamObj.client && streamObj.client.name) {
                                    return streamObj.client.name;
                                }
                                return streamObj.name || page.t("audio.appFallback");
                            }
                            readonly property bool streamMuted: streamObj ? Boolean(streamObj.muted) : false
                            readonly property int streamPercent: streamObj
                                ? Math.round((streamObj.volume / page.normalVolume) * 100)
                                : 0
                            readonly property int displayPercent: streamMuted ? 0 : Math.max(0, Math.min(100, streamPercent))

                            visible: isVisibleStream
                            Layout.fillWidth: true
                            implicitHeight: appCol.implicitHeight + 18
                            radius: 10
                            color: page.tileBgColor
                            border.width: 1
                            border.color: page.borderSubtleColor

                            ColumnLayout {
                                id: appCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 11
                                anchors.rightMargin: 11
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        Layout.preferredWidth: 24
                                        Layout.preferredHeight: 24
                                        radius: 6
                                        color: appMuteMouse.containsMouse ? page.tileHoverColor : "transparent"

                                        Kirigami.Icon {
                                            anchors.centerIn: parent
                                            width: 16
                                            height: 16
                                            source: PlasmaVolume.AudioIcon.forVolume(appCard.streamPercent, appCard.streamMuted, "audio-volume")
                                            color: page.textPrimaryColor
                                        }

                                        MouseArea {
                                            id: appMuteMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (appCard.streamObj) {
                                                    appCard.streamObj.muted = !appCard.streamObj.muted;
                                                }
                                            }
                                        }
                                    }

                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: appCard.appName
                                        color: page.textPrimaryColor
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }

                                    QQC2.Label {
                                        text: ((appSlider.pressed || appVolumeThrottle.running)
                                            ? Math.round(appSlider.value)
                                            : appCard.displayPercent) + "%"
                                        color: page.textSecondaryColor
                                        font.pixelSize: 12
                                    }
                                }

                                QQC2.Slider {
                                    id: appSlider
                                    property int pendingVolume: -1
                                    property int lastSentVolume: -1

                                    Layout.fillWidth: true
                                    implicitHeight: 20
                                    from: 0
                                    to: 100
                                    stepSize: 1
                                    live: true
                                    wheelEnabled: true
                                    enabled: appCard.streamObj !== null && appCard.streamObj.hasVolume

                                    function flushAppVolume() {
                                        if (pendingVolume < 0 || !appCard.streamObj) {
                                            pendingVolume = -1;
                                            return;
                                        }
                                        const pct = pendingVolume;
                                        pendingVolume = -1;
                                        if (pct !== lastSentVolume) {
                                            lastSentVolume = pct;
                                            const targetRaw = Math.round((pct / 100) * page.normalVolume);
                                            if (appCard.streamObj.muted && pct > 0) {
                                                appCard.streamObj.muted = false;
                                            }
                                            if (appCard.streamObj.volume !== targetRaw) {
                                                appCard.streamObj.volume = targetRaw;
                                            }
                                        }
                                    }

                                    Timer {
                                        id: appVolumeThrottle
                                        interval: 30
                                        repeat: false
                                        onTriggered: appSlider.flushAppVolume()
                                    }

                                    Binding {
                                        target: appSlider
                                        property: "value"
                                        value: appCard.displayPercent
                                        when: !appSlider.pressed && !appVolumeThrottle.running
                                    }

                                    onMoved: {
                                        const pct = Math.max(0, Math.min(100, Math.round(value)));
                                        pendingVolume = pct;
                                        if (!appVolumeThrottle.running) {
                                            flushAppVolume();
                                            appVolumeThrottle.start();
                                        }
                                    }

                                    onPressedChanged: {
                                        if (!pressed) {
                                            flushAppVolume();
                                            appVolumeThrottle.restart();
                                            lastSentVolume = -1;
                                        } else {
                                            lastSentVolume = appCard.displayPercent;
                                        }
                                    }

                                    background: Rectangle {
                                        x: appSlider.leftPadding
                                        y: appSlider.topPadding + appSlider.availableHeight / 2 - height / 2
                                        width: appSlider.availableWidth
                                        height: 4
                                        radius: 2
                                        color: page.trackBgColor

                                        Rectangle {
                                            width: appSlider.visualPosition * parent.width
                                            height: parent.height
                                            radius: 2
                                            color: page.accentColor
                                        }
                                    }

                                    handle: Rectangle {
                                        x: appSlider.leftPadding + appSlider.visualPosition * (appSlider.availableWidth - width)
                                        y: appSlider.topPadding + appSlider.availableHeight / 2 - height / 2
                                        width: 16
                                        height: 16
                                        radius: 8
                                        color: page.accentColor
                                        border.width: 3
                                        border.color: page.textOnAccentColor
                                        scale: appSlider.pressed ? 1.12 : (appSlider.hovered ? 1.06 : 1.0)

                                        Behavior on scale { NumberAnimation { duration: 100 } }
                                    }
                                }
                            }
                        }
                    }

                    QQC2.Label {
                        visible: appMixerRepeater.count === 0
                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        Layout.bottomMargin: 8
                        horizontalAlignment: Text.AlignHCenter
                        text: page.t("audio.emptyApps")
                        color: page.textMutedColor
                        font.pixelSize: 12
                    }
                }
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
                    text: page.t("audio.footerSettings")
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
                    KCM.KCMLauncher.openSystemSettings("kcm_pulseaudio");
                    page.closePopupRequested();
                }
            }
        }
    }
}
