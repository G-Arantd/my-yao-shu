import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as Plasma5Support
import "i18n.js" as I18n
import "ThemeTokens.js" as ThemeTokens

Item {
    id: page

    property string lang: "en"
    function t(key, params) { return I18n.tr(lang, key, params); }

    property string activeThemeId: "poison"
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

    property string selectedTheme: activeThemeId
    property string selectedSurface: "glass"
    property bool applyWallpaper: true
    property string wallpapersDir: ""
    property bool applying: false
    property string statusError: ""
    property string activeApplyCmd: ""
    property int applySeq: 0

    signal backRequested()
    signal closePopupRequested()

    implicitWidth: 348
    implicitHeight: pageLayout.implicitHeight

    onActiveThemeIdChanged: {
        if (!applying) {
            selectedTheme = activeThemeId;
        }
    }

    Component.onCompleted: refreshStatus()

    function parseBoolValue(raw: string, fallback: bool): bool {
        const v = String(raw || "").trim().toLowerCase();
        if (v === "1" || v === "true" || v === "yes" || v === "on") {
            return true;
        }
        if (v === "0" || v === "false" || v === "no" || v === "off") {
            return false;
        }
        return fallback;
    }

    function applyParsedField(key: string, val: string) {
        const k = key.trim().toLowerCase();
        const v = val.trim().replace(/^["']|["']$/g, "");
        if (!v) {
            return;
        }
        if (k === "theme" || k === "id" || k === "palette" || k === "active_theme") {
            const low = v.toLowerCase();
            if (low === "poison" || low === "herb" || low === "jade") {
                selectedTheme = low;
            }
        } else if (k === "surface" || k === "mode" || k === "surface_mode" || k === "surfacemode") {
            const low = v.toLowerCase();
            if (low === "glass" || low === "solid") {
                selectedSurface = low;
            }
        } else if (k === "wallpaper" || k === "apply_wallpaper" || k === "applywallpaper") {
            applyWallpaper = parseBoolValue(v, applyWallpaper);
        } else if (k === "wallpapers_dir" || k === "wallpapersdir" || k === "wallpaper_dir") {
            wallpapersDir = v.replace(/\/+$/, "");
        }
    }

    function parseStatusOutput(raw: string) {
        const marker = "---YAOSHU-META---";
        const idx = raw.indexOf(marker);
        const statusPart = (idx >= 0 ? raw.slice(0, idx) : raw).trim();
        const metaPart = idx >= 0 ? raw.slice(idx + marker.length).trim() : "";

        if (statusPart.length > 0) {
            if (statusPart.charAt(0) === "{") {
                try {
                    const obj = JSON.parse(statusPart);
                    for (const key in obj) {
                        if (Object.prototype.hasOwnProperty.call(obj, key) && obj[key] !== null && obj[key] !== undefined) {
                            applyParsedField(String(key), String(obj[key]));
                        }
                    }
                } catch (e) {
                    // Fallback below if stdout was not strict JSON
                }
            } else {
                const lines = statusPart.split(/\r?\n/);
                for (let i = 0; i < lines.length; ++i) {
                    const line = lines[i].trim();
                    if (!line || line.charAt(0) === "#") {
                        continue;
                    }
                    const eq = line.indexOf("=");
                    const col = line.indexOf(":");
                    const sep = (eq >= 0 && (col < 0 || eq < col)) ? eq : col;
                    if (sep > 0) {
                        applyParsedField(line.slice(0, sep), line.slice(sep + 1));
                    }
                }
            }
        }

        if (wallpapersDir.length === 0 && metaPart.length > 0) {
            const mLines = metaPart.split(/\r?\n/);
            for (let j = 0; j < mLines.length; ++j) {
                const line = mLines[j].trim();
                const eq = line.indexOf("=");
                if (eq > 0 && line.slice(0, eq).trim().toLowerCase() === "wallpapers_dir") {
                    const dir = line.slice(eq + 1).trim();
                    if (dir.length > 0) {
                        wallpapersDir = dir.replace(/\/+$/, "");
                    }
                }
            }
        }
    }

    function refreshStatus() {
        selectedTheme = activeThemeId;
        statusError = "";
        themeExec.disconnectSource(themeExec.cmdStatus);
        themeExec.connectSource(themeExec.cmdStatus);
    }

    function applySelection(themeId: string, surfaceMode: string) {
        if (applying) {
            return;
        }
        const safeTheme = (themeId === "herb" || themeId === "jade") ? themeId : "poison";
        const safeSurface = (surfaceMode === "solid") ? "solid" : "glass";
        selectedTheme = safeTheme;
        selectedSurface = safeSurface;
        statusError = "";
        applying = true;
        applyGuardTimer.restart();

        applySeq++;
        const wpFlag = applyWallpaper ? "" : " --no-wallpaper";
        const cmd = "\"$HOME/.local/bin/yaoshu-apply-theme\" " + safeTheme + " " + safeSurface + wpFlag + " # " + applySeq;
        if (activeApplyCmd.length > 0) {
            themeExec.disconnectSource(activeApplyCmd);
        }
        activeApplyCmd = cmd;
        themeExec.connectSource(cmd);
    }

    Timer {
        id: applyGuardTimer
        interval: 6000
        repeat: false
        onTriggered: {
            if (page.applying) {
                page.applying = false;
                if (page.activeApplyCmd.length > 0) {
                    themeExec.disconnectSource(page.activeApplyCmd);
                    page.activeApplyCmd = "";
                }
            }
        }
    }

    Plasma5Support.DataSource {
        id: themeExec
        readonly property string cmdStatus: "if [ -x \"$HOME/.local/bin/yaoshu-apply-theme\" ]; then \"$HOME/.local/bin/yaoshu-apply-theme\" --status 2>/dev/null || true; fi; printf '\\n---YAOSHU-META---\\n'; for d in \"$HOME/.local/share/wallpapers/my-yao-shu\" \"$HOME/.local/share/wallpapers/yaoshu\" \"$HOME/.local/share/wallpapers/YaoShu\" \"$HOME/.local/share/wallpapers\"; do if [ -f \"$d/QHD-Poison.png\" ]; then printf 'wallpapers_dir=%s\\n' \"$d\"; break; fi; done"

        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            const stdout = data && data["stdout"] ? String(data["stdout"]) : "";
            const exitCode = data && data["exit code"] !== undefined ? Number(data["exit code"]) : 0;
            themeExec.disconnectSource(sourceName);

            if (sourceName === cmdStatus) {
                page.parseStatusOutput(stdout);
                return;
            }
            if (sourceName === page.activeApplyCmd) {
                applyGuardTimer.stop();
                page.activeApplyCmd = "";
                page.applying = false;
                if (exitCode !== 0) {
                    page.statusError = page.t("theme.applyError");
                }
            }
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
                    text: page.t("theme.pageTitle")
                    color: page.textPrimaryColor
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                QQC2.BusyIndicator {
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: 18
                    running: page.applying
                    visible: page.applying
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

        // Scrollable theme cards + surface selector + wallpaper toggle
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: Math.min(310, Math.max(160, themeCol.implicitHeight + 20))

            Flickable {
                id: themeFlickable
                readonly property int scrollReserve: themeScrollBar.size < 1.0 ? 10 : 0

                anchors.fill: parent
                anchors.margins: 10
                clip: true
                contentWidth: width
                contentHeight: themeCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                QQC2.ScrollBar.vertical: QQC2.ScrollBar {
                    id: themeScrollBar
                    policy: QQC2.ScrollBar.AsNeeded
                    width: 6
                    background: Item {}
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: Qt.rgba(page.borderColor.r, page.borderColor.g, page.borderColor.b,
                            themeScrollBar.pressed ? 0.55 : (themeScrollBar.hovered ? 0.38 : 0.22))
                    }
                }

                ColumnLayout {
                    id: themeCol
                    width: themeFlickable.width - themeFlickable.scrollReserve
                    spacing: 7

                    // 3 Theme Cards (Poison, Herb, Jade)
                    Repeater {
                        model: ThemeTokens.THEME_IDS

                        delegate: Rectangle {
                            id: themeCard

                            required property string modelData
                            readonly property string tid: modelData
                            readonly property var pal: ThemeTokens.getPalette(tid)
                            readonly property bool isSelected: page.selectedTheme === tid

                            Layout.fillWidth: true
                            implicitHeight: 56
                            radius: 10
                            color: isSelected
                                ? page.accentSoftColor
                                : (cardMouse.containsMouse ? page.tileHoverColor : page.tileBgColor)
                            border.width: 1
                            border.color: isSelected ? page.accentBorderColor : "transparent"
                            opacity: page.applying && !isSelected ? 0.72 : 1.0

                            Behavior on color { ColorAnimation { duration: 140 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 11
                                spacing: 10

                                // Wallpaper thumbnail (56x38, r=7) with surface/accent fallback
                                Rectangle {
                                    Layout.preferredWidth: 56
                                    Layout.preferredHeight: 38
                                    radius: 7
                                    border.width: 1
                                    border.color: page.borderSubtleColor
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: themeCard.pal.surface }
                                        GradientStop { position: 0.65; color: themeCard.pal.footerBg }
                                        GradientStop { position: 1.0; color: themeCard.pal.accent }
                                    }

                                    Kirigami.ShadowedImage {
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        radius: 6
                                        asynchronous: true
                                        fillMode: Image.PreserveAspectCrop
                                        sourceSize.width: 96
                                        sourceSize.height: 54
                                        source: page.wallpapersDir.length > 0
                                            ? ("file://" + page.wallpapersDir + "/QHD-" + themeCard.pal.wallpaperName + ".png")
                                            : ""
                                        visible: status === Image.Ready
                                    }
                                }

                                // Name + translated subtitle
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: themeCard.pal.name
                                        color: page.textPrimaryColor
                                        font.pixelSize: 13
                                        font.weight: themeCard.isSelected ? Font.DemiBold : Font.Medium
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }

                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: page.t("theme.sub." + themeCard.tid)
                                        color: page.textSecondaryColor
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                    }
                                }

                                // 3 palette preview dots (surface, accent, textPrimary)
                                RowLayout {
                                    spacing: 4

                                    Rectangle {
                                        Layout.preferredWidth: 10
                                        Layout.preferredHeight: 10
                                        radius: 5
                                        color: themeCard.pal.surface
                                        border.width: 1
                                        border.color: page.borderColor
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: 10
                                        Layout.preferredHeight: 10
                                        radius: 5
                                        color: themeCard.pal.accent
                                        border.width: 1
                                        border.color: page.borderColor
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: 10
                                        Layout.preferredHeight: 10
                                        radius: 5
                                        color: themeCard.pal.textPrimary
                                        border.width: 1
                                        border.color: page.borderColor
                                    }
                                }

                                // Active selection check indicator
                                Rectangle {
                                    Layout.preferredWidth: 18
                                    Layout.preferredHeight: 18
                                    radius: 9
                                    color: themeCard.isSelected ? page.accentColor : "transparent"
                                    border.width: themeCard.isSelected ? 0 : 1
                                    border.color: page.borderColor

                                    Kirigami.Icon {
                                        anchors.centerIn: parent
                                        width: 11
                                        height: 11
                                        visible: themeCard.isSelected
                                        roundToIconSize: false
                                        smooth: true
                                        source: "checkmark-symbolic"
                                        color: page.textOnAccentColor
                                    }
                                }
                            }

                            MouseArea {
                                id: cardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: !page.applying
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.BusyCursor
                                onClicked: page.applySelection(themeCard.tid, page.selectedSurface)
                            }
                        }
                    }

                    // Surface Mode segmented pill selector (Glass 75% vs Solid 100%)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: 3
                        implicitHeight: 34
                        radius: 10
                        color: page.tileBgColor
                        border.width: 1
                        border.color: page.borderSubtleColor
                        opacity: page.applying ? 0.72 : 1.0

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 3
                            spacing: 4

                            Rectangle {
                                readonly property bool isGlass: page.selectedSurface === "glass"

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                Layout.fillHeight: true
                                radius: 7
                                color: isGlass
                                    ? page.accentColor
                                    : (glassMouse.containsMouse ? page.tileHoverColor : "transparent")

                                Behavior on color { ColorAnimation { duration: 140 } }

                                QQC2.Label {
                                    anchors.centerIn: parent
                                    text: page.t("theme.surfaceGlass")
                                    color: parent.isGlass ? page.textOnAccentColor : page.textSecondaryColor
                                    font.pixelSize: 11
                                    font.weight: parent.isGlass ? Font.DemiBold : Font.Medium
                                }

                                MouseArea {
                                    id: glassMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !page.applying
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.BusyCursor
                                    onClicked: page.applySelection(page.selectedTheme, "glass")
                                }
                            }

                            Rectangle {
                                readonly property bool isSolid: page.selectedSurface === "solid"

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                Layout.fillHeight: true
                                radius: 7
                                color: isSolid
                                    ? page.accentColor
                                    : (solidMouse.containsMouse ? page.tileHoverColor : "transparent")

                                Behavior on color { ColorAnimation { duration: 140 } }

                                QQC2.Label {
                                    anchors.centerIn: parent
                                    text: page.t("theme.surfaceSolid")
                                    color: parent.isSolid ? page.textOnAccentColor : page.textSecondaryColor
                                    font.pixelSize: 11
                                    font.weight: parent.isSolid ? Font.DemiBold : Font.Medium
                                }

                                MouseArea {
                                    id: solidMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !page.applying
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.BusyCursor
                                    onClicked: page.applySelection(page.selectedTheme, "solid")
                                }
                            }
                        }
                    }

                    // Switch: Apply theme wallpaper
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: 10
                        color: wpRowMouse.containsMouse ? page.tileHoverColor : page.tileBgColor
                        border.width: 1
                        border.color: page.borderSubtleColor

                        Behavior on color { ColorAnimation { duration: 140 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 11
                            anchors.rightMargin: 11
                            spacing: 8

                            Kirigami.Icon {
                                Layout.preferredWidth: 16
                                Layout.preferredHeight: 16
                                source: "preferences-desktop-wallpaper"
                                color: page.textSecondaryColor
                            }

                            QQC2.Label {
                                Layout.fillWidth: true
                                text: page.t("theme.applyWallpaper")
                                color: page.textPrimaryColor
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }

                            Rectangle {
                                Layout.preferredWidth: 38
                                Layout.preferredHeight: 20
                                radius: 10
                                color: page.applyWallpaper ? page.accentColor : page.trackBgColor
                                border.width: 1
                                border.color: page.applyWallpaper ? page.accentBorderColor : page.borderColor

                                Behavior on color { ColorAnimation { duration: 150 } }

                                Rectangle {
                                    width: 14
                                    height: 14
                                    radius: 7
                                    y: 3
                                    x: page.applyWallpaper ? 21 : 3
                                    color: page.applyWallpaper ? page.textOnAccentColor : page.textPrimaryColor

                                    Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                }
                            }
                        }

                        MouseArea {
                            id: wpRowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !page.applying
                            cursorShape: Qt.PointingHandCursor
                            onClicked: page.applyWallpaper = !page.applyWallpaper
                        }
                    }

                    // Subtle status / feedback line
                    QQC2.Label {
                        visible: page.applying || page.statusError.length > 0
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        horizontalAlignment: Text.AlignHCenter
                        text: page.applying ? page.t("theme.applying") : page.statusError
                        color: page.applying ? page.textSecondaryColor : page.dangerColor
                        font.pixelSize: 11
                        elide: Text.ElideRight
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
                    text: page.t("theme.footerSettings")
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
                    KCM.KCMLauncher.openSystemSettings("kcm_lookandfeel");
                    page.closePopupRequested();
                }
            }
        }
    }
}
