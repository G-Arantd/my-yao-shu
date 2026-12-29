import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Window
import QtQml
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.private.battery as BatteryControl
import org.kde.plasma.private.volume as PlasmaVolume
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.bluezqt as BluezQt
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.private.brightnesscontrolplugin as Brightness
import org.kde.plasma.private.mpris as Mpris
import "i18n.js" as I18n
import "ThemeTokens.js" as ThemeTokens

PlasmoidItem {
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
    readonly property color cAccentHover: themePalette.accentHover
    readonly property color cAccentSoft: rgbaHex(themePalette.accent, 0.22)
    readonly property color cAccentBorder: rgbaHex(themePalette.accentBorder, 0.45)
    readonly property color cAccentBorderStrong: themePalette.accentBorder
    readonly property color cTextPrimary: themePalette.textPrimary
    readonly property color cTextSecondary: themePalette.textSecondary
    readonly property color cTextMuted: themePalette.textMuted
    readonly property color cTextOnAccent: themePalette.textOnAccent
    readonly property color cFooterBg: rgbaHex(themePalette.footerBg, themePalette.isLight ? 0.78 : 0.62)
    readonly property color cTileBg: rgbaHex(themePalette.tile, themePalette.tileAlpha)
    readonly property color cTileHover: rgbaHex(themePalette.tile, themePalette.tileHoverAlpha)
    readonly property color cTrackBg: rgbaHex(themePalette.tile, themePalette.isLight ? 0.18 : 0.22)
    readonly property color cBorder: rgbaHex(themePalette.border, 0.18)
    readonly property color cBorderSubtle: rgbaHex(themePalette.border, 0.12)
    readonly property color cStatusOk: themePalette.ok
    readonly property color cDanger: themePalette.danger
    readonly property int rCard: 16
    readonly property int rTile: 11

    readonly property int normalVolume: 65536
    readonly property int maxRows: 3
    readonly property int maxPerRow: 3

    readonly property var allTileIds: [
        "network", "bluetooth", "notif",
        "screenshot", "record", "mic",
        "nightlight", "airplane", "settings"
    ]
    readonly property var defaultTileRows: [
        ["network", "bluetooth", "notif"],
        ["screenshot", "record", "mic"],
        ["nightlight", "airplane", "settings"]
    ]

    property var tileRows: [
        ["network", "bluetooth", "notif"],
        ["screenshot", "record", "mic"],
        ["nightlight", "airplane", "settings"]
    ]

    // Inline component for strongly-typed screen brightness display entry
    component DisplayEntry : QtObject {
        required property string displayName
        required property string label
        required property int brightness
        required property int maxBrightness
    }

    // Account name (e.g. Grantd) & conditional laptop battery
    KCoreAddons.KUser {
        id: currentUser
    }

    readonly property string accountDisplayName: {
        const raw = (currentUser.fullName && currentUser.fullName.length > 0)
            ? currentUser.fullName
            : (currentUser.loginName || root.t("common.user"));
        return raw.length > 0 ? (raw.charAt(0).toUpperCase() + raw.slice(1)) : root.t("common.user");
    }

    BatteryControl.BatteryControlModel {
        id: batteryModel
    }

    readonly property bool hasLaptopBattery: batteryModel.hasInternalBatteries
    readonly property int laptopBatteryPercent: batteryModel.percent

    // Audio state (master sink + microphone source)
    readonly property var defaultSink: PlasmaVolume.PreferredDevice.sink
    readonly property bool isMuted: defaultSink ? Boolean(defaultSink.muted) : true
    readonly property int volumePercent: defaultSink
        ? Math.round((defaultSink.volume / normalVolume) * 100)
        : 0
    readonly property int displayVolumePercent: isMuted ? 0 : Math.max(0, Math.min(100, volumePercent))
    readonly property string volumeIconName: defaultSink === null
        ? "audio-volume-muted"
        : PlasmaVolume.AudioIcon.forVolume(volumePercent, isMuted, "audio-volume")
    readonly property string defaultSinkLabel: (defaultSink && defaultSink.description)
        ? defaultSink.description
        : root.t("audio.noOutput")

    readonly property var defaultSource: PlasmaVolume.PreferredDevice.source
    readonly property bool hasMicrophone: defaultSource !== null
    readonly property bool isMicMuted: defaultSource ? Boolean(defaultSource.muted) : false

    // Network state (exact rule: active/purple ONLY when Wi-Fi is enabled; Ethernet icon if wired, Wi-Fi icon otherwise)
    property bool ethernetConnected: false
    property string wifiConnectedName: ""
    readonly property bool isWifiEnabled: availDevObj.wirelessDeviceAvailable && enabledConnObj.wirelessEnabled
    readonly property bool isNetworkTileActive: isWifiEnabled
    readonly property string networkIconName: {
        if (ethernetConnected) {
            return "network-wired-activated";
        }
        if (isWifiEnabled) {
            const ci = connectionIcon.connectionIcon || "";
            if (ci.indexOf("wireless") >= 0) {
                return ci;
            }
            return wifiConnectedName.length > 0
                ? "network-wireless-signal-excellent"
                : "network-wireless-disconnected";
        }
        return "network-wireless-disconnected";
    }
    readonly property string networkSubtitle: {
        if (ethernetConnected) {
            return root.t("net.connectedEthernet");
        }
        if (wifiConnectedName.length > 0) {
            return wifiConnectedName;
        }
        if (connectionIcon.connecting) {
            return root.t("net.connecting");
        }
        if (!enabledConnObj.networkingEnabled) {
            return root.t("net.disabled");
        }
        if (isWifiEnabled) {
            return root.t("net.wifiOn");
        }
        return root.t("net.wifiOff");
    }
    readonly property string networkHoverSummary: {
        const parts = [];
        if (ethernetConnected) {
            parts.push(root.t("net.ethernet"));
        }
        if (wifiConnectedName.length > 0) {
            parts.push(root.t("net.wifiNamed", { name: wifiConnectedName }));
        } else if (isWifiEnabled) {
            parts.push(root.t("net.wifiOn"));
        }
        return parts.length > 0
            ? root.t("net.connectedSummary", { list: parts.join(" · ") })
            : root.t("common.disconnected");
    }

    // Bluetooth state + Bluetooth battery lookup for footer & taskbar hovercard
    readonly property var btAdapters: BluezQt.Manager.adapters
    readonly property BluezQt.Adapter btAdapter: BluezQt.Manager.usableAdapter
        ? BluezQt.Manager.usableAdapter
        : (btAdapters && btAdapters.length > 0 ? btAdapters[0] : null)
    readonly property bool hasBluetoothAdapter: btAdapter !== null
        || (btAdapters !== undefined && btAdapters !== null && btAdapters.length > 0)
    readonly property bool bluetoothPowered: BluezQt.Manager.usableAdapter !== null
        && BluezQt.Manager.usableAdapter.powered
        && !BluezQt.Manager.bluetoothBlocked
    readonly property string bluetoothSubtitle: {
        if (!hasBluetoothAdapter) {
            return root.t("common.unavailable");
        }
        if (!bluetoothPowered) {
            return root.t("common.off");
        }
        const connected = BluezQt.Manager.connectedDevices;
        if (connected && connected.length > 0 && connected[0]) {
            return connected[0].friendlyName || connected[0].name || root.t("common.connected");
        }
        return root.t("common.on");
    }
    readonly property string bluetoothHoverSummary: {
        if (!hasBluetoothAdapter) {
            return root.t("bt.adapterUnavailable");
        }
        if (!bluetoothPowered) {
            return root.t("common.off");
        }
        const connected = BluezQt.Manager.connectedDevices;
        if (!connected || connected.length === 0) {
            return root.t("bt.onNoDevices");
        }
        const labels = [];
        for (let i = 0; i < connected.length; ++i) {
            const dev = connected[i];
            if (!dev) {
                continue;
            }
            const nm = dev.friendlyName || dev.name || root.t("bt.deviceFallback");
            if (dev.battery && dev.battery.percentage >= 0) {
                labels.push(nm + " (" + dev.battery.percentage + "%)");
            } else {
                labels.push(nm);
            }
        }
        return labels.length > 0 ? labels.join(", ") : root.t("common.on");
    }
    readonly property int activeAudioBatteryPercent: {
        if (!defaultSink || !bluetoothPowered) {
            return -1;
        }
        const connected = BluezQt.Manager.connectedDevices;
        if (!connected || connected.length === 0) {
            return -1;
        }
        const sinkName = String(defaultSink.name || "").toLowerCase();
        const sinkDesc = String(defaultSink.description || "").toLowerCase();
        const isBluezSink = sinkName.indexOf("bluez") >= 0;
        let fallbackPct = -1;
        for (let i = 0; i < connected.length; ++i) {
            const dev = connected[i];
            if (!dev || !dev.battery || dev.battery.percentage < 0) {
                continue;
            }
            const devName = String(dev.friendlyName || dev.name || "").toLowerCase();
            if (devName.length > 0 && sinkDesc.indexOf(devName) >= 0) {
                return dev.battery.percentage;
            }
            if (isBluezSink && fallbackPct < 0) {
                fallbackPct = dev.battery.percentage;
            }
        }
        return fallbackPct;
    }

    // Notifications & Do Not Disturb state
    property int dndRevision: 0
    readonly property bool isDndUntilActive: {
        const rev = dndRevision;
        if (rev < 0) {
            return false;
        }
        const until = notifSettingsObj.notificationsInhibitedUntil;
        return until !== undefined && until !== null && !isNaN(until.getTime()) && until > new Date();
    }
    readonly property bool isDndActive: isDndUntilActive || NotificationManager.Server.inhibited
    readonly property int notifCount: notificationsModel.count
    readonly property int unreadNotifCount: notificationsModel.unreadNotificationsCount
    readonly property string notifHoverSummary: {
        if (isDndActive) {
            return root.t("notif.dndEnabled");
        }
        if (notifCount === 0) {
            return root.t("notif.none");
        }
        return notifCount === 1
            ? root.t("notif.countOne", { count: notifCount })
            : root.t("notif.countMany", { count: notifCount });
    }

    // Airplane mode & Night Light state
    readonly property bool isAirplaneMode: PlasmaNM.Configuration.airplaneModeEnabled
    property bool nightLightActive: false

    // Brightness state
    property DisplayEntry primaryDisplay: null
    readonly property bool brightnessReady: brightnessControl.isBrightnessAvailable
        && primaryDisplay !== null
        && primaryDisplay.displayName.length > 0
        && primaryDisplay.maxBrightness > 0
    readonly property int brightnessPercent: brightnessReady
        ? Math.max(0, Math.min(100, Math.round((primaryDisplay.brightness / primaryDisplay.maxBrightness) * 100)))
        : 0

    // MPRIS state (show card only when a player is Playing or Paused; hide when Stopped/idle)
    readonly property Mpris.PlayerContainer currentPlayer: mprisModel.currentPlayer
    readonly property bool hasActiveMedia: currentPlayer !== null
        && (currentPlayer.playbackStatus === Mpris.PlaybackStatus.Playing
            || currentPlayer.playbackStatus === Mpris.PlaybackStatus.Paused)
    readonly property bool isMediaPlaying: currentPlayer !== null
        && currentPlayer.playbackStatus === Mpris.PlaybackStatus.Playing

    // Configurable app commands & layout (from Plasmoid.configuration)
    readonly property string cfgRowsRaw: String(Plasmoid.configuration.rowsLayout || "")
    onCfgRowsRawChanged: loadRowsFromConfig()

    readonly property string configuredScreenshotCmd: {
        const raw = String(Plasmoid.configuration.screenshotCommand || "").trim();
        return raw.length > 0 ? raw : "spectacle -r";
    }
    readonly property string configuredScreenshotLabel: {
        const lbl = String(Plasmoid.configuration.screenshotLabel || "").trim();
        if (lbl.length > 0) {
            return lbl;
        }
        const first = configuredScreenshotCmd.split(/\s+/)[0] || configuredScreenshotCmd;
        const slash = first.lastIndexOf("/");
        return slash >= 0 ? first.slice(slash + 1) : first;
    }
    readonly property string configuredRecordCmd: {
        const raw = String(Plasmoid.configuration.recordCommand || "").trim();
        return raw.length > 0 ? raw : "spectacle -R r";
    }
    readonly property string configuredRecordLabel: {
        const lbl = String(Plasmoid.configuration.recordLabel || "").trim();
        if (lbl.length > 0) {
            return lbl;
        }
        const first = configuredRecordCmd.split(/\s+/)[0] || configuredRecordCmd;
        const slash = first.lastIndexOf("/");
        return slash >= 0 ? first.slice(slash + 1) : first;
    }

    signal resetPopupStateRequested()

    switchWidth: Kirigami.Units.gridUnit * 16
    switchHeight: Kirigami.Units.gridUnit * 16
    hideOnWindowDeactivate: true
    activationTogglesExpanded: true

    Plasmoid.title: root.t("app.title")
    toolTipMainText: ""
    toolTipSubText: ""

    Component.onCompleted: {
        loadRowsFromConfig();
        activeNetworkModel = networkModelComp.createObject(root);
        netProxyModel.sourceModel = activeNetworkModel;
        refreshActiveNetworkName();
        queryNightLightState();
    }

    onExpandedChanged: {
        if (root.expanded) {
            dndRevision++;
            refreshActiveNetworkName();
            queryNightLightState();
        } else {
            resetPopupStateRequested();
        }
    }

    function loadRowsFromConfig() {
        const raw = cfgRowsRaw.trim();
        if (raw.length === 0) {
            tileRows = cloneRows(defaultTileRows);
            return;
        }
        try {
            const parsed = JSON.parse(raw);
            if (!Array.isArray(parsed) || parsed.length === 0) {
                tileRows = cloneRows(defaultTileRows);
                return;
            }
            const seen = {};
            const cleaned = [];
            for (let r = 0; r < parsed.length && cleaned.length < maxRows; ++r) {
                if (!Array.isArray(parsed[r])) {
                    continue;
                }
                const row = [];
                for (let c = 0; c < parsed[r].length && row.length < maxPerRow; ++c) {
                    const tid = String(parsed[r][c]);
                    if (allTileIds.indexOf(tid) >= 0 && !seen[tid]) {
                        seen[tid] = true;
                        row.push(tid);
                    }
                }
                if (row.length > 0) {
                    cleaned.push(row);
                }
            }
            tileRows = cleaned.length > 0 ? cleaned : cloneRows(defaultTileRows);
        } catch (e) {
            tileRows = cloneRows(defaultTileRows);
        }
    }

    function cloneRows(src) {
        const copy = [];
        for (let i = 0; i < src.length; ++i) {
            copy.push(src[i].slice());
        }
        return copy;
    }

    function persistRows(newRows) {
        const cleaned = [];
        for (let i = 0; i < newRows.length && cleaned.length < maxRows; ++i) {
            if (newRows[i] && newRows[i].length > 0) {
                cleaned.push(newRows[i].slice(0, maxPerRow));
            }
        }
        if (cleaned.length === 0) {
            return;
        }
        tileRows = cleaned;
        Plasmoid.configuration.rowsLayout = JSON.stringify(cleaned);
    }

    function resetDefaultRows() {
        persistRows(cloneRows(defaultTileRows));
    }

    function totalActiveTiles(): int {
        let count = 0;
        for (let i = 0; i < tileRows.length; ++i) {
            count += tileRows[i].length;
        }
        return count;
    }

    function getInactiveTileIds() {
        const activeMap = {};
        for (let r = 0; r < tileRows.length; ++r) {
            for (let c = 0; c < tileRows[r].length; ++c) {
                activeMap[tileRows[r][c]] = true;
            }
        }
        const out = [];
        for (let i = 0; i < allTileIds.length; ++i) {
            if (!activeMap[allTileIds[i]]) {
                out.push(allTileIds[i]);
            }
        }
        return out;
    }

    function moveTileToRow(tileId: string, targetRowIdx: int, insertIdx: int, createNewRow: bool): bool {
        const next = cloneRows(tileRows);
        let srcRow = -1;
        let srcCol = -1;
        for (let r = 0; r < next.length; ++r) {
            const idx = next[r].indexOf(tileId);
            if (idx >= 0) {
                srcRow = r;
                srcCol = idx;
                break;
            }
        }

        if (createNewRow) {
            const freesSrcRow = (srcRow >= 0 && next[srcRow].length === 1);
            if (!freesSrcRow && next.length >= maxRows) {
                return false;
            }
            if (srcRow >= 0) {
                next[srcRow].splice(srcCol, 1);
            }
            next.push([tileId]);
            persistRows(next);
            return true;
        }

        if (targetRowIdx < 0 || targetRowIdx >= next.length) {
            return false;
        }
        if (srcRow !== targetRowIdx && next[targetRowIdx].length >= maxPerRow) {
            return false;
        }
        if (srcRow >= 0) {
            next[srcRow].splice(srcCol, 1);
            if (srcRow === targetRowIdx && insertIdx >= 0 && srcCol < insertIdx) {
                insertIdx--;
            }
        }
        const row = next[targetRowIdx];
        if (insertIdx < 0 || insertIdx > row.length) {
            row.push(tileId);
        } else {
            row.splice(insertIdx, 0, tileId);
        }
        persistRows(next);
        return true;
    }

    function swapOrReplaceTile(tileId: string, targetRowIdx: int, targetColIdx: int): bool {
        if (targetRowIdx < 0 || targetRowIdx >= tileRows.length) {
            return false;
        }
        if (targetColIdx < 0 || targetColIdx >= tileRows[targetRowIdx].length) {
            return false;
        }
        const targetId = tileRows[targetRowIdx][targetColIdx];
        if (targetId === tileId) {
            return false;
        }
        const next = cloneRows(tileRows);
        let srcRow = -1;
        let srcCol = -1;
        for (let r = 0; r < next.length; ++r) {
            const idx = next[r].indexOf(tileId);
            if (idx >= 0) {
                srcRow = r;
                srcCol = idx;
                break;
            }
        }
        next[targetRowIdx][targetColIdx] = tileId;
        if (srcRow >= 0) {
            next[srcRow][srcCol] = targetId;
        }
        persistRows(next);
        return true;
    }

    function removeTile(tileId: string): bool {
        if (totalActiveTiles() <= 1) {
            return false;
        }
        const next = cloneRows(tileRows);
        for (let r = 0; r < next.length; ++r) {
            const idx = next[r].indexOf(tileId);
            if (idx >= 0) {
                next[r].splice(idx, 1);
                break;
            }
        }
        persistRows(next);
        return true;
    }

    function quickAddTile(tileId: string): bool {
        for (let r = tileRows.length - 1; r >= 0; --r) {
            if (tileRows[r].length < maxPerRow) {
                return moveTileToRow(tileId, r, -1, false);
            }
        }
        if (tileRows.length < maxRows) {
            return moveTileToRow(tileId, -1, -1, true);
        }
        return false;
    }

    // Tile metadata helpers (keeps UI code compact and single-source-of-truth)
    function tileTitle(tid: string): string {
        switch (tid) {
            case "network": return root.t("tile.network");
            case "bluetooth": return root.t("tile.bluetooth");
            case "notif": return root.t("tile.notif");
            case "screenshot": return root.t("tile.screenshot");
            case "record": return root.t("tile.record");
            case "mic": return root.t("tile.mic");
            case "nightlight": return root.t("tile.nightlight");
            case "airplane": return root.t("tile.airplane");
            case "settings": return root.t("tile.settings");
            default: return tid;
        }
    }

    function tileSubtitle(tid: string): string {
        switch (tid) {
            case "network": return networkSubtitle;
            case "bluetooth": return bluetoothSubtitle;
            case "notif": return isDndActive ? root.t("notif.dnd") : root.t("notif.active");
            case "screenshot": return configuredScreenshotLabel;
            case "record": return configuredRecordLabel;
            case "mic": return !hasMicrophone ? root.t("common.unavailable") : (isMicMuted ? root.t("common.muted") : root.t("mic.active"));
            case "nightlight": return nightLightActive ? root.t("common.onFem") : root.t("common.offFem");
            case "airplane": return isAirplaneMode ? root.t("common.on") : root.t("common.disabled");
            case "settings": return root.t("settings.subtitle");
            default: return "";
        }
    }

    function tileIcon(tid: string): string {
        switch (tid) {
            case "network": return networkIconName;
            case "bluetooth": return bluetoothPowered ? "network-bluetooth-activated" : "network-bluetooth-inactive-symbolic";
            case "notif": return isDndActive ? "notifications-disabled" : "notifications";
            case "screenshot": return "transform-crop-symbolic";
            case "record": return "camera-video-symbolic";
            case "mic": return isMicMuted ? "microphone-sensitivity-muted-symbolic" : "microphone-sensitivity-high-symbolic";
            case "nightlight": return "weather-clear-night-symbolic";
            case "airplane": return "network-flightmode-on";
            case "settings": return "configure";
            default: return "configure";
        }
    }

    function tileHasSubpage(tid: string): bool {
        return tid === "network" || tid === "bluetooth" || tid === "notif";
    }

    function tileIsActive(tid: string): bool {
        switch (tid) {
            case "network": return isNetworkTileActive;
            case "bluetooth": return bluetoothPowered;
            case "notif": return isDndActive;
            case "mic": return isMicMuted;
            case "nightlight": return nightLightActive;
            case "airplane": return isAirplaneMode;
            default: return false;
        }
    }

    function tileIsEnabled(tid: string): bool {
        if (tid === "bluetooth") {
            return hasBluetoothAdapter;
        }
        if (tid === "mic") {
            return hasMicrophone;
        }
        return true;
    }

    function tileTooltip(tid: string): string {
        switch (tid) {
            case "network":
                return availDevObj.wirelessDeviceAvailable
                    ? (enabledConnObj.wirelessEnabled ? root.t("tip.wifiOff") : root.t("tip.wifiOn"))
                    : root.t("tip.openNetworks");
            case "bluetooth":
                return !hasBluetoothAdapter
                    ? root.t("tip.btUnavailable")
                    : (bluetoothPowered ? root.t("tip.btOff") : root.t("tip.btOn"));
            case "notif":
                return isDndActive ? root.t("tip.dndOff") : root.t("tip.dndOn");
            case "screenshot":
                return root.t("tip.screenshot", { app: configuredScreenshotLabel });
            case "record":
                return root.t("tip.record", { app: configuredRecordLabel });
            case "mic":
                return !hasMicrophone
                    ? root.t("tip.micUnavailable")
                    : (isMicMuted ? root.t("tip.micUnmute") : root.t("tip.micMute"));
            case "nightlight":
                return nightLightActive ? root.t("tip.nightlightOff") : root.t("tip.nightlightOn");
            case "airplane":
                return isAirplaneMode ? root.t("tip.airplaneOff") : root.t("tip.airplaneOn");
            case "settings":
                return root.t("tip.settings");
            default:
                return tileTitle(tid);
        }
    }

    function triggerTilePrimary(tid: string) {
        switch (tid) {
            case "network":
                if (availDevObj.wirelessDeviceAvailable && enabledConnObj.wirelessHwEnabled) {
                    nmHandlerObj.enableWireless(!enabledConnObj.wirelessEnabled);
                } else {
                    fullRoot.openSubpage("network");
                }
                break;
            case "bluetooth":
                if (hasBluetoothAdapter) {
                    toggleBluetooth();
                }
                break;
            case "notif":
                toggleDnd();
                break;
            case "screenshot":
                launchDetachedCommand(configuredScreenshotCmd);
                root.expanded = false;
                break;
            case "record":
                launchDetachedCommand(configuredRecordCmd);
                root.expanded = false;
                break;
            case "mic":
                toggleMicMute();
                break;
            case "nightlight":
                toggleNightLight();
                break;
            case "airplane":
                toggleAirplaneMode();
                break;
            case "settings":
                KCM.KCMLauncher.openSystemSettings("");
                root.expanded = false;
                break;
        }
    }

    function refreshNetworkModel() {
        const oldModel = activeNetworkModel;
        const fresh = networkModelComp.createObject(root);
        activeNetworkModel = fresh;
        netProxyModel.sourceModel = fresh;
        if (oldModel) {
            oldModel.destroy();
        }
        if (availDevObj.wirelessDeviceAvailable && enabledConnObj.wirelessEnabled) {
            nmHandlerObj.requestScan();
        }
        refreshActiveNetworkName();
    }

    function refreshActiveNetworkName() {
        let foundWired = false;
        let foundWifi = "";
        const count = netProxyModel.rowCount();
        for (let i = 0; i < count; ++i) {
            const idx = netProxyModel.index(i, 0);
            const state = netProxyModel.data(idx, PlasmaNM.NetworkModel.ConnectionStateRole);
            if (state === PlasmaNM.Enums.Activated) {
                const name = netProxyModel.data(idx, PlasmaNM.NetworkModel.ItemUniqueNameRole);
                const cType = netProxyModel.data(idx, PlasmaNM.NetworkModel.TypeRole);
                if (cType === PlasmaNM.Enums.Wired) {
                    foundWired = true;
                } else if (cType === PlasmaNM.Enums.Wireless && name && String(name).length > 0 && foundWifi.length === 0) {
                    foundWifi = String(name);
                }
            }
        }
        ethernetConnected = foundWired;
        wifiConnectedName = foundWifi;
    }

    function toggleBluetooth() {
        const list = BluezQt.Manager.adapters;
        const targetOn = !bluetoothPowered;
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
            } else if (btAdapter) {
                btAdapter.powered = true;
            }
        } else {
            if (list && list.length > 0) {
                for (let i = 0; i < list.length; ++i) {
                    if (list[i]) {
                        list[i].powered = false;
                    }
                }
            } else if (btAdapter) {
                btAdapter.powered = false;
            }
        }
    }

    function toggleDnd() {
        if (isDndActive) {
            notifSettingsObj.notificationsInhibitedUntil = new Date(0);
            if (NotificationManager.Server.inhibited) {
                NotificationManager.Server.inhibited = false;
            }
            notifSettingsObj.save();
        } else {
            const future = new Date();
            future.setFullYear(future.getFullYear() + 1);
            notifSettingsObj.notificationsInhibitedUntil = future;
            notifSettingsObj.save();
        }
        dndRevision++;
    }

    function toggleMicMute() {
        if (!defaultSource) {
            return;
        }
        defaultSource.muted = !defaultSource.muted;
    }

    function toggleAirplaneMode() {
        const next = !PlasmaNM.Configuration.airplaneModeEnabled;
        nmHandlerObj.enableAirplaneMode(next);
        PlasmaNM.Configuration.airplaneModeEnabled = next;
    }

    function runShellCmd(cmd: string) {
        execEngine.disconnectSource(cmd);
        execEngine.connectSource(cmd);
    }

    function launchDetachedCommand(cmd: string) {
        const trimmed = (cmd || "").trim();
        if (trimmed.length === 0) {
            return;
        }
        const escaped = trimmed.replace(/'/g, "'\\''");
        runShellCmd("setsid -f sh -c '" + escaped + "' >/dev/null 2>&1");
    }

    function queryNightLightState() {
        runShellCmd(execEngine.cmdNightLightCheck);
    }

    function toggleNightLight() {
        const nextOn = !nightLightActive;
        nightLightActive = nextOn;
        runShellCmd(nextOn ? execEngine.cmdNightLightOn : execEngine.cmdNightLightOff);
    }

    function setMasterVolumePercent(pct: int) {
        if (!defaultSink) {
            return;
        }
        const clamped = Math.max(0, Math.min(100, pct));
        const targetRaw = Math.round((clamped / 100) * normalVolume);
        if (defaultSink.muted && clamped > 0) {
            defaultSink.muted = false;
        }
        if (defaultSink.volume !== targetRaw) {
            defaultSink.volume = targetRaw;
        }
    }

    function toggleMute() {
        if (!defaultSink) {
            return;
        }
        defaultSink.muted = !defaultSink.muted;
    }

    function setBrightnessPercent(pct: int) {
        if (!brightnessReady) {
            return;
        }
        const clamped = Math.max(0, Math.min(100, pct));
        const rawVal = Math.round((clamped / 100) * primaryDisplay.maxBrightness);
        brightnessControl.setBrightness(primaryDisplay.displayName, rawVal);
    }

    // Backend models & controllers (distinct IDs prevent QML shadowing in subpages)
    PlasmaNM.Handler {
        id: nmHandlerObj
    }

    PlasmaNM.EnabledConnections {
        id: enabledConnObj
        onWirelessEnabledChanged: root.refreshActiveNetworkName()
        onNetworkingEnabledChanged: root.refreshActiveNetworkName()
    }

    PlasmaNM.AvailableDevices {
        id: availDevObj
    }

    PlasmaNM.ConnectionIcon {
        id: connectionIcon
    }

    PlasmaNM.NetworkStatus {
        id: networkStatus
        onActiveConnectionsChanged: root.refreshActiveNetworkName()
    }

    Component {
        id: networkModelComp
        PlasmaNM.NetworkModel {}
    }

    property PlasmaNM.NetworkModel activeNetworkModel: null

    PlasmaNM.AppletProxyModel {
        id: netProxyModel
        sourceModel: root.activeNetworkModel
    }

    Connections {
        target: netProxyModel
        function onRowsInserted() { root.refreshActiveNetworkName(); }
        function onRowsRemoved() { root.refreshActiveNetworkName(); }
        function onDataChanged() { root.refreshActiveNetworkName(); }
        function onModelReset() { root.refreshActiveNetworkName(); }
        function onLayoutChanged() { root.refreshActiveNetworkName(); }
    }

    NotificationManager.Notifications {
        id: notificationsModel
        showExpired: true
        showDismissed: false
        showNotifications: true
        showJobs: false
        groupMode: NotificationManager.Notifications.GroupDisabled
        sortMode: NotificationManager.Notifications.SortByDate
    }

    NotificationManager.Settings {
        id: notifSettingsObj
        live: true
    }

    Brightness.ScreenBrightnessControl {
        id: brightnessControl
        isSilent: false
    }

    Instantiator {
        id: displayInstantiator
        model: brightnessControl.displays
        delegate: DisplayEntry {}
        onObjectAdded: function(index, object) {
            if (index === 0 || root.primaryDisplay === null) {
                root.primaryDisplay = displayInstantiator.objectAt(0) as DisplayEntry;
            }
        }
        onObjectRemoved: function(index, object) {
            root.primaryDisplay = displayInstantiator.count > 0
                ? (displayInstantiator.objectAt(0) as DisplayEntry)
                : null;
        }
        onCountChanged: {
            root.primaryDisplay = count > 0 ? (objectAt(0) as DisplayEntry) : null;
        }
    }

    Mpris.Mpris2Model {
        id: mprisModel
    }

    Plasma5Support.DataSource {
        id: execEngine
        readonly property string cmdNightLightCheck: "kreadconfig6 --file kwinrc --group NightColor --key Active --default false"
        readonly property string cmdNightLightOn: "kwriteconfig6 --file kwinrc --group NightColor --key Active true && kwriteconfig6 --file kwinrc --group NightColor --key Mode Constant && qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1"
        readonly property string cmdNightLightOff: "kwriteconfig6 --file kwinrc --group NightColor --key Active false && qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1"

        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            if (sourceName === cmdNightLightCheck) {
                const out = data && data["stdout"] ? String(data["stdout"]).trim().toLowerCase() : "";
                root.nightLightActive = (out === "true");
            }
            execEngine.disconnectSource(sourceName);
        }
    }

    // =========================================================================
    // COMPACT REPRESENTATION (Taskbar Pill + Dynamic Per-Icon Hovercard)
    // =========================================================================
    compactRepresentation: Item {
        id: compactRoot

        readonly property bool verticalPanel: Plasmoid.formFactor === PlasmaCore.Types.Vertical

        Layout.minimumWidth: verticalPanel ? Kirigami.Units.iconSizes.small + 10 : pillBg.implicitWidth
        Layout.preferredWidth: verticalPanel ? Kirigami.Units.iconSizes.small + 12 : pillBg.implicitWidth
        Layout.minimumHeight: verticalPanel ? pillBg.implicitHeight : Kirigami.Units.iconSizes.small + 8
        Layout.preferredHeight: verticalPanel ? pillBg.implicitHeight : 34
        Layout.fillHeight: !verticalPanel

        Kirigami.Theme.inherit: false
        Kirigami.Theme.textColor: root.cTextPrimary

        Rectangle {
            id: pillBg
            anchors.centerIn: parent
            width: compactRoot.verticalPanel ? Math.min(parent.width, 34) : implicitWidth
            height: compactRoot.verticalPanel ? implicitHeight : Math.min(parent.height - 2, 34)
            implicitWidth: pillGrid.implicitWidth + 10
            implicitHeight: pillGrid.implicitHeight + 4
            radius: 9
            color: (root.expanded || pillHover.hovered) ? root.cAccentSoft : root.cTileBg
            border.width: 1
            border.color: (root.expanded || pillHover.hovered) ? root.cAccentBorder : root.cBorder

            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on border.color { ColorAnimation { duration: 150 } }

            HoverHandler {
                id: pillHover
                cursorShape: Qt.PointingHandCursor
            }

            MouseArea {
                id: compactMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.expanded = !root.expanded
            }

            GridLayout {
                id: pillGrid
                anchors.centerIn: parent
                columns: compactRoot.verticalPanel ? 1 : 4
                rowSpacing: 0
                columnSpacing: 0

                // 1. Network icon
                PlasmaCore.ToolTipArea {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 30
                    location: Plasmoid.location
                    active: !root.expanded
                    mainText: root.t("tile.network")
                    subText: root.networkHoverSummary
                    icon: root.networkIconName

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 17
                        height: 17
                        roundToIconSize: false
                        smooth: true
                        source: root.networkIconName
                        color: root.cTextPrimary
                    }
                }

                // 2. Bluetooth icon
                PlasmaCore.ToolTipArea {
                    visible: root.hasBluetoothAdapter
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 30
                    location: Plasmoid.location
                    active: !root.expanded
                    mainText: root.t("tile.bluetooth")
                    subText: root.bluetoothHoverSummary
                    icon: root.bluetoothPowered ? "network-bluetooth-activated" : "network-bluetooth-inactive-symbolic"

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 17
                        height: 17
                        roundToIconSize: false
                        smooth: true
                        source: root.bluetoothPowered ? "network-bluetooth-activated" : "network-bluetooth-inactive-symbolic"
                        color: root.cTextPrimary
                        opacity: root.bluetoothPowered ? 1.0 : 0.48
                    }
                }

                // 3. Volume icon
                PlasmaCore.ToolTipArea {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 30
                    location: Plasmoid.location
                    active: !root.expanded
                    mainText: root.t("bar.volume")
                    subText: root.isMuted
                        ? root.t("bar.volumeMuted", { device: root.defaultSinkLabel })
                        : root.t("bar.volumeLevel", { pct: root.displayVolumePercent, device: root.defaultSinkLabel })
                    icon: root.volumeIconName

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 17
                        height: 17
                        roundToIconSize: false
                        smooth: true
                        source: root.volumeIconName
                        color: root.cTextPrimary
                    }
                }

                // 4. Notifications icon (keeps unread dot in taskbar pill)
                PlasmaCore.ToolTipArea {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 30
                    location: Plasmoid.location
                    active: !root.expanded
                    mainText: root.t("tile.notif")
                    subText: root.notifHoverSummary
                    icon: root.isDndActive ? "notifications-disabled" : "notifications"

                    Item {
                        anchors.centerIn: parent
                        width: 17
                        height: 17

                        Kirigami.Icon {
                            anchors.fill: parent
                            roundToIconSize: false
                            smooth: true
                            source: root.isDndActive ? "notifications-disabled" : "notifications"
                            color: root.cTextPrimary
                        }

                        Rectangle {
                            visible: !root.isDndActive && root.unreadNotifCount > 0
                            width: 6
                            height: 6
                            radius: 3
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: -1
                            anchors.rightMargin: -1
                            color: root.cAccent
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // FULL REPRESENTATION (Control Center v2 — Stable Height + Inline Drag & Drop)
    // =========================================================================
    fullRepresentation: Item {
        id: fullRoot

        property string activeSubpage: ""
        property bool editMode: false
        property bool pagesWarmed: false

        // Internal QML Drag & Drop state (zero Wayland focus loss)
        property string draggingTileId: ""
        property int draggingFromRow: -1
        property int draggingFromCol: -1
        property bool isDragging: false
        property real dragGhostX: 0
        property real dragGhostY: 0
        property int dropTargetRow: -1          // 0..2 existing row, -2 = new row, -3 = available pool (remove), -1 = none
        property int dropTargetInsertIdx: -1
        property int dropSwapRow: -1
        property int dropSwapCol: -1
        property string dropSwapTileId: ""
        property bool dropTargetBlocked: false

        readonly property int popupWidth: 348
        readonly property int mprisBlockHeight: 78

        // Exact dynamic height matching active rows (never changes while in subpages or edit mode!)
        readonly property int rowsBlockHeight: {
            const rows = root.tileRows;
            let h = 0;
            for (let i = 0; i < rows.length; ++i) {
                h += (rows[i].length === 3 ? 64 : 52);
                if (i > 0) {
                    h += 10;
                }
            }
            return h;
        }
        readonly property int slidersBlockHeight: root.brightnessReady ? 70 : 30
        readonly property int computedNormalHeight: 38 + 10 + rowsBlockHeight + 13 + slidersBlockHeight + 10 + 38 + (root.hasActiveMedia ? mprisBlockHeight : 0)

        property int lockedPopupHeight: computedNormalHeight
        readonly property int effectivePopupHeight: (editMode || activeSubpage !== "") ? lockedPopupHeight : computedNormalHeight

        function applyFloatingPopup() {
            const win = fullRoot.Window.window as PlasmaCore.PopupPlasmaWindow;
            if (!win) {
                return;
            }
            win.floating = true;
            win.margin = 8;
            win.removeBorderStrategy = PlasmaCore.PopupPlasmaWindow.Never;
        }

        function enterEditMode() {
            lockedPopupHeight = computedNormalHeight;
            activeSubpage = "";
            editMode = true;
        }

        function exitEditMode() {
            clearDragState();
            editMode = false;
            lockedPopupHeight = computedNormalHeight;
        }

        function openSubpage(name: string) {
            if (editMode) {
                return;
            }
            if (activeSubpage === "") {
                lockedPopupHeight = computedNormalHeight;
            }
            pagesWarmed = true;
            activeSubpage = name;
            if (name === "notif") {
                notificationsModel.lastRead = new Date();
            } else if (name === "network" && availDevObj.wirelessDeviceAvailable && enabledConnObj.wirelessEnabled) {
                nmHandlerObj.requestScan();
            } else if (name === "theme" && themePageLoader.item) {
                (themePageLoader.item as ThemePage).refreshStatus();
            }
        }

        function closeSubpage() {
            activeSubpage = "";
        }

        function clearDragState() {
            draggingTileId = "";
            draggingFromRow = -1;
            draggingFromCol = -1;
            isDragging = false;
            dropTargetRow = -1;
            dropTargetInsertIdx = -1;
            dropSwapRow = -1;
            dropSwapCol = -1;
            dropSwapTileId = "";
            dropTargetBlocked = false;
        }

        function updateDropTarget(px: real, py: real) {
            dropTargetRow = -1;
            dropTargetInsertIdx = -1;
            dropSwapRow = -1;
            dropSwapCol = -1;
            dropSwapTileId = "";
            dropTargetBlocked = false;

            // 1. Check active rows (insert if space or same row; SWAP directly if target row is full 3/3!)
            for (let i = 0; i < rowsRepeater.count; ++i) {
                const rowItem = rowsRepeater.itemAt(i);
                if (!rowItem) {
                    continue;
                }
                const pt = fullRoot.mapToItem(rowItem, px, py);
                if (pt.x >= 0 && pt.x <= rowItem.width && pt.y >= 0 && pt.y <= rowItem.height) {
                    const rowLen = (i < root.tileRows.length) ? root.tileRows[i].length : 0;
                    dropTargetRow = i;
                    if (rowLen <= 0) {
                        return;
                    }
                    const slotW = rowItem.width / rowLen;
                    const colIdx = Math.max(0, Math.min(rowLen - 1, Math.floor(pt.x / slotW)));

                    if (draggingFromRow !== i && rowLen >= root.maxPerRow) {
                        // Row is full (3/3): highlight exact target tile to SWAP positions!
                        dropSwapRow = i;
                        dropSwapCol = colIdx;
                        dropSwapTileId = root.tileRows[i][colIdx];
                        dropTargetBlocked = false;
                    } else {
                        // Insert / reorder with exact slot indicator bar
                        const within = pt.x - colIdx * slotW;
                        const ins = within > (slotW * 0.5) ? (colIdx + 1) : colIdx;
                        if (draggingFromRow === i && (ins === draggingFromCol || ins === draggingFromCol + 1)) {
                            dropTargetInsertIdx = -1;
                        } else {
                            dropTargetInsertIdx = ins;
                        }
                    }
                    return;
                }
            }

            // 2. Check "+ Nova linha" zone
            if (newRowDropZone.visible) {
                const ptNew = fullRoot.mapToItem(newRowDropZone, px, py);
                if (ptNew.x >= 0 && ptNew.x <= newRowDropZone.width && ptNew.y >= 0 && ptNew.y <= newRowDropZone.height) {
                    dropTargetRow = -2;
                    return;
                }
            }

            // 3. Check "Disponíveis" pool (drop to remove active tile)
            if (availDropPool.visible && draggingFromRow >= 0) {
                const ptPool = fullRoot.mapToItem(availDropPool, px, py);
                if (ptPool.x >= 0 && ptPool.x <= availDropPool.width && ptPool.y >= 0 && ptPool.y <= availDropPool.height) {
                    dropTargetRow = -3;
                    return;
                }
            }
        }

        function commitDrop() {
            if (!isDragging || draggingTileId.length === 0) {
                clearDragState();
                return;
            }
            const tid = draggingTileId;
            const target = dropTargetRow;
            const insertAt = dropTargetInsertIdx;
            const swapR = dropSwapRow;
            const swapC = dropSwapCol;
            const blocked = dropTargetBlocked;
            clearDragState();

            if (blocked) {
                return;
            }
            if (swapR >= 0 && swapC >= 0) {
                root.swapOrReplaceTile(tid, swapR, swapC);
            } else if (target >= 0 && insertAt >= 0) {
                root.moveTileToRow(tid, target, insertAt, false);
            } else if (target === -2) {
                root.moveTileToRow(tid, -1, -1, true);
            } else if (target === -3) {
                root.removeTile(tid);
            }
        }

        Layout.minimumWidth: popupWidth
        Layout.preferredWidth: popupWidth
        Layout.maximumWidth: popupWidth
        Layout.minimumHeight: effectivePopupHeight
        Layout.preferredHeight: effectivePopupHeight
        Layout.maximumHeight: effectivePopupHeight

        implicitWidth: popupWidth
        implicitHeight: effectivePopupHeight

        Kirigami.Theme.inherit: false
        Kirigami.Theme.textColor: root.cTextPrimary

        Component.onCompleted: fullRoot.applyFloatingPopup()
        Window.onWindowChanged: fullRoot.applyFloatingPopup()

        Connections {
            target: fullRoot.Window.window
            ignoreUnknownSignals: true
            function onVisibleChanged() {
                fullRoot.applyFloatingPopup();
            }
        }

        Timer {
            id: warmPagesTimer
            interval: 60
            repeat: false
            onTriggered: fullRoot.pagesWarmed = true
        }

        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded && !fullRoot.pagesWarmed) {
                    warmPagesTimer.start();
                }
            }
            function onResetPopupStateRequested() {
                fullRoot.clearDragState();
                fullRoot.editMode = false;
                fullRoot.activeSubpage = "";
            }
        }

        // ---------------------------------------------------------------------
        // 1. VIEWPORT DE PÁGINAS (GPU SLIDE + FADE SEM REDIMENSIONAR JANELA)
        // ---------------------------------------------------------------------
        Item {
            id: pageViewport
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: (root.hasActiveMedia && fullRoot.activeSubpage === "" && !fullRoot.editMode)
                ? mprisCard.top
                : parent.bottom
            anchors.bottomMargin: (root.hasActiveMedia && fullRoot.activeSubpage === "" && !fullRoot.editMode) ? 6 : 0
            clip: true

            // === VIEW 0: MAIN PAGE + INLINE EDIT MODE ===
            Item {
                id: mainPageWrapper
                width: pageViewport.width
                height: pageViewport.height
                x: fullRoot.activeSubpage === "" ? 0 : -22
                opacity: fullRoot.activeSubpage === "" ? 1.0 : 0.0
                visible: opacity > 0.01
                enabled: fullRoot.activeSubpage === ""
                layer.enabled: mainXAnim.running || mainOpAnim.running

                Behavior on x {
                    NumberAnimation { id: mainXAnim; duration: 170; easing.type: Easing.OutCubic }
                }
                Behavior on opacity {
                    NumberAnimation { id: mainOpAnim; duration: 150; easing.type: Easing.OutCubic }
                }

                ColumnLayout {
                    id: mainPageCol
                    anchors.fill: parent
                    spacing: 0

                    // --- CABEÇALHO (Conta Grantd + Bateria Notebook condicional + Editar) ---
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 38

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 13
                            anchors.rightMargin: 12
                            anchors.topMargin: 6
                            spacing: 7

                            // Normal mode: Account name + optional notebook battery
                            RowLayout {
                                visible: !fullRoot.editMode
                                Layout.fillWidth: true
                                spacing: 7

                                Kirigami.Icon {
                                    Layout.preferredWidth: 14
                                    Layout.preferredHeight: 14
                                    roundToIconSize: false
                                    smooth: true
                                    source: "user-identity"
                                    color: root.cTextSecondary
                                }

                                QQC2.Label {
                                    text: root.accountDisplayName
                                    color: root.cTextPrimary
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                }

                                Rectangle {
                                    visible: root.hasLaptopBattery
                                    implicitWidth: battRow.implicitWidth + 12
                                    implicitHeight: 20
                                    radius: 10
                                    color: root.cTileBg
                                    border.width: 1
                                    border.color: root.cBorderSubtle

                                    RowLayout {
                                        id: battRow
                                        anchors.centerIn: parent
                                        spacing: 4

                                        Kirigami.Icon {
                                            Layout.preferredWidth: 12
                                            Layout.preferredHeight: 12
                                            roundToIconSize: false
                                            smooth: true
                                            source: "battery-good-symbolic"
                                            color: root.cStatusOk
                                        }

                                        QQC2.Label {
                                            text: root.laptopBatteryPercent + "%"
                                            color: root.cStatusOk
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }
                            }

                            // Edit mode indicator
                            RowLayout {
                                visible: fullRoot.editMode
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    Layout.preferredWidth: 7
                                    Layout.preferredHeight: 7
                                    radius: 4
                                    color: root.cAccent
                                }

                                QQC2.Label {
                                    text: root.t("edit.header")
                                    color: root.cTextPrimary
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                }

                                Item { Layout.fillWidth: true }
                            }

                            // Theme palette button (normal mode)
                            Rectangle {
                                visible: !fullRoot.editMode
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                                radius: 8
                                color: themeBtnMouse.containsMouse ? root.cTileHover : "transparent"

                                Kirigami.Icon {
                                    anchors.centerIn: parent
                                    width: 15
                                    height: 15
                                    roundToIconSize: false
                                    smooth: true
                                    isMask: true
                                    source: Qt.resolvedUrl("../icons/palette.svg")
                                    color: themeBtnMouse.containsMouse ? root.cTextPrimary : root.cTextSecondary
                                }

                                MouseArea {
                                    id: themeBtnMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: fullRoot.openSubpage("theme")
                                }

                                QQC2.ToolTip.visible: themeBtnMouse.containsMouse
                                QQC2.ToolTip.delay: 450
                                QQC2.ToolTip.text: root.t("theme.tooltip")
                            }

                            // Edit pencil button (normal mode)
                            Rectangle {
                                visible: !fullRoot.editMode
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                                radius: 8
                                color: editBtnMouse.containsMouse ? root.cTileHover : "transparent"

                                Kirigami.Icon {
                                    anchors.centerIn: parent
                                    width: 14
                                    height: 14
                                    roundToIconSize: false
                                    smooth: true
                                    source: "document-edit"
                                    color: editBtnMouse.containsMouse ? root.cTextPrimary : root.cTextSecondary
                                }

                                MouseArea {
                                    id: editBtnMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: fullRoot.enterEditMode()
                                }

                                QQC2.ToolTip.visible: editBtnMouse.containsMouse
                                QQC2.ToolTip.delay: 450
                                QQC2.ToolTip.text: root.t("edit.tooltip")
                            }

                            // Reset + Done buttons (edit mode)
                            RowLayout {
                                visible: fullRoot.editMode
                                spacing: 5

                                Rectangle {
                                    implicitWidth: resetLbl.implicitWidth + 14
                                    implicitHeight: 24
                                    radius: 7
                                    color: resetMouse.containsMouse ? root.cTileHover : root.cTileBg
                                    border.width: 1
                                    border.color: root.cBorder

                                    QQC2.Label {
                                        id: resetLbl
                                        anchors.centerIn: parent
                                        text: root.t("edit.reset")
                                        color: resetMouse.containsMouse ? root.cTextPrimary : root.cTextSecondary
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                    }

                                    MouseArea {
                                        id: resetMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.resetDefaultRows()
                                    }
                                }

                                Rectangle {
                                    implicitWidth: doneLbl.implicitWidth + 18
                                    implicitHeight: 24
                                    radius: 7
                                    color: doneMouse.containsMouse ? root.cAccentHover : root.cAccent
                                    border.width: 1
                                    border.color: root.cAccentBorder

                                    QQC2.Label {
                                        id: doneLbl
                                        anchors.centerIn: parent
                                        text: root.t("edit.done")
                                        color: root.cTextOnAccent
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                    }

                                    MouseArea {
                                        id: doneMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: fullRoot.exitEditMode()
                                    }
                                }
                            }
                        }
                    }

                    // --- CORPO (Scrollável no modo edição; fixo sem scroll no modo normal) ---
                    Flickable {
                        id: mainBodyFlick
                        readonly property int scrollReserve: (fullRoot.editMode && mainBodyScroll.size < 1.0) ? 8 : 0

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        interactive: fullRoot.editMode && !fullRoot.isDragging
                        contentWidth: width
                        contentHeight: mainBodyCol.implicitHeight + 18
                        boundsBehavior: Flickable.StopAtBounds

                        QQC2.ScrollBar.vertical: QQC2.ScrollBar {
                            id: mainBodyScroll
                            policy: fullRoot.editMode ? QQC2.ScrollBar.AsNeeded : QQC2.ScrollBar.AlwaysOff
                            width: 6
                            background: Item {}
                            contentItem: Rectangle {
                                implicitWidth: 4
                                radius: 2
                                color: root.rgbaHex(root.themePalette.border,
                                    mainBodyScroll.pressed ? 0.55 : (mainBodyScroll.hovered ? 0.38 : 0.22))
                            }
                        }

                        ColumnLayout {
                            id: mainBodyCol
                            x: 12
                            y: 10
                            width: mainBodyFlick.width - 24 - mainBodyFlick.scrollReserve
                            spacing: fullRoot.editMode ? 10 : 13

                            // --- LINHAS ADAPTATIVAS (ATÉ 3 LINHAS × 3 BOTÕES) ---
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Repeater {
                                    id: rowsRepeater
                                    model: root.tileRows

                                    delegate: Rectangle {
                                        id: rowFrame

                                        required property int index
                                        required property var modelData

                                        readonly property int rowIndex: index
                                        readonly property var rowIds: modelData
                                        readonly property bool isCompactRow: rowIds.length === 3
                                        readonly property bool isDropHovered: fullRoot.isDragging && fullRoot.dropTargetRow === rowIndex

                                        Layout.fillWidth: true
                                        implicitHeight: rowLayout.implicitHeight + (fullRoot.editMode ? 10 : 0)
                                        radius: 13
                                        color: isDropHovered
                                            ? (fullRoot.dropTargetBlocked
                                                ? root.rgbaHex(root.themePalette.danger, 0.14)
                                                : root.rgbaHex(root.themePalette.accent, 0.18))
                                            : (fullRoot.editMode ? root.rgbaHex(root.themePalette.tile, 0.04) : "transparent")
                                        border.width: fullRoot.editMode ? 1 : 0
                                        border.color: isDropHovered
                                            ? (fullRoot.dropTargetBlocked ? root.cDanger : root.cAccent)
                                            : root.cBorder

                                        RowLayout {
                                            id: rowLayout
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: fullRoot.editMode ? 5 : 0
                                            anchors.rightMargin: fullRoot.editMode ? 5 : 0
                                            spacing: 8

                                            Repeater {
                                                model: rowFrame.rowIds

                                                delegate: Item {
                                                    id: tileSlot

                                                    required property int index
                                                    required property string modelData

                                                    readonly property string tid: modelData
                                                    readonly property bool isActive: root.tileIsActive(tid)
                                                    readonly property bool isEnabled: root.tileIsEnabled(tid)
                                                    readonly property bool isSplit: root.tileHasSubpage(tid)
                                                    readonly property bool beingDragged: fullRoot.isDragging && fullRoot.draggingTileId === tid

                                                    Layout.fillWidth: true
                                                    Layout.preferredWidth: 1
                                                    implicitHeight: rowFrame.isCompactRow ? 64 : 52
                                                    opacity: beingDragged ? 0.30 : (isEnabled ? 1.0 : 0.55)

                                                    // A) COMPACT 3-COLUMN TILE (Figma style)
                                                    ColumnLayout {
                                                        visible: rowFrame.isCompactRow
                                                        anchors.fill: parent
                                                        spacing: 5

                                                        Rectangle {
                                                            Layout.fillWidth: true
                                                            implicitHeight: 44
                                                            radius: root.rTile
                                                            color: tileSlot.isActive ? root.cAccent : root.cTileBg
                                                            border.width: 1
                                                            border.color: tileSlot.isActive
                                                                ? root.cAccentBorder
                                                                : root.cBorder

                                                            Behavior on color { ColorAnimation { duration: 140 } }

                                                            // Split 50/50 tile (Network, Bluetooth, Notif)
                                                            RowLayout {
                                                                visible: tileSlot.isSplit
                                                                anchors.fill: parent
                                                                spacing: 0

                                                                Kirigami.ShadowedRectangle {
                                                                    Layout.fillWidth: true
                                                                    Layout.preferredWidth: 1
                                                                    Layout.fillHeight: true
                                                                    color: (!fullRoot.editMode && cLeftMouse.containsMouse && tileSlot.isEnabled)
                                                                        ? (tileSlot.isActive ? root.rgbaHex(root.themePalette.textOnAccent, 0.16) : root.cTileHover)
                                                                        : "transparent"
                                                                    corners.topLeftRadius: root.rTile
                                                                    corners.bottomLeftRadius: root.rTile
                                                                    corners.topRightRadius: 0
                                                                    corners.bottomRightRadius: 0

                                                                    Kirigami.Icon {
                                                                        anchors.centerIn: parent
                                                                        width: 18
                                                                        height: 18
                                                                        roundToIconSize: false
                                                                        smooth: true
                                                                        source: root.tileIcon(tileSlot.tid)
                                                                        color: tileSlot.isActive ? root.cTextOnAccent : root.cTextPrimary
                                                                    }

                                                                    MouseArea {
                                                                        id: cLeftMouse
                                                                        anchors.fill: parent
                                                                        hoverEnabled: true
                                                                        enabled: !fullRoot.editMode && tileSlot.isEnabled
                                                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                                        onClicked: root.triggerTilePrimary(tileSlot.tid)
                                                                    }

                                                                    QQC2.ToolTip.visible: !fullRoot.editMode && cLeftMouse.containsMouse
                                                                    QQC2.ToolTip.delay: 450
                                                                    QQC2.ToolTip.text: root.tileTooltip(tileSlot.tid)
                                                                }

                                                                Rectangle {
                                                                    Layout.fillHeight: true
                                                                    Layout.preferredWidth: 1
                                                                    color: tileSlot.isActive
                                                                        ? root.rgbaHex(root.themePalette.textOnAccent, 0.24)
                                                                        : root.cBorderSubtle
                                                                }

                                                                Kirigami.ShadowedRectangle {
                                                                    Layout.fillWidth: true
                                                                    Layout.preferredWidth: 1
                                                                    Layout.fillHeight: true
                                                                    color: (!fullRoot.editMode && cRightMouse.containsMouse)
                                                                        ? (tileSlot.isActive ? root.rgbaHex(root.themePalette.textOnAccent, 0.16) : root.cTileHover)
                                                                        : "transparent"
                                                                    corners.topLeftRadius: 0
                                                                    corners.bottomLeftRadius: 0
                                                                    corners.topRightRadius: root.rTile
                                                                    corners.bottomRightRadius: root.rTile

                                                                    Kirigami.Icon {
                                                                        anchors.centerIn: parent
                                                                        width: 13
                                                                        height: 13
                                                                        source: "go-next-symbolic"
                                                                        color: tileSlot.isActive ? root.cTextOnAccent : root.cTextPrimary
                                                                    }

                                                                    MouseArea {
                                                                        id: cRightMouse
                                                                        anchors.fill: parent
                                                                        hoverEnabled: true
                                                                        enabled: !fullRoot.editMode
                                                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                                        onClicked: fullRoot.openSubpage(tileSlot.tid)
                                                                    }

                                                                    QQC2.ToolTip.visible: !fullRoot.editMode && cRightMouse.containsMouse
                                                                    QQC2.ToolTip.delay: 450
                                                                    QQC2.ToolTip.text: root.t("tip.openTile", { name: root.tileTitle(tileSlot.tid) })
                                                                }
                                                            }

                                                            // Whole compact tile (Screenshot, Record, Mic, NightLight, Airplane, Settings)
                                                            Item {
                                                                visible: !tileSlot.isSplit
                                                                anchors.fill: parent

                                                                Rectangle {
                                                                    anchors.fill: parent
                                                                    radius: root.rTile
                                                                    color: (!fullRoot.editMode && cFullMouse.containsMouse && tileSlot.isEnabled)
                                                                        ? (tileSlot.isActive ? root.rgbaHex(root.themePalette.textOnAccent, 0.14) : root.cTileHover)
                                                                        : "transparent"
                                                                }

                                                                Kirigami.Icon {
                                                                    anchors.centerIn: parent
                                                                    width: 18
                                                                    height: 18
                                                                    roundToIconSize: false
                                                                    smooth: true
                                                                    source: root.tileIcon(tileSlot.tid)
                                                                    color: tileSlot.isActive ? root.cTextOnAccent : root.cTextPrimary
                                                                }

                                                                MouseArea {
                                                                    id: cFullMouse
                                                                    anchors.fill: parent
                                                                    hoverEnabled: true
                                                                    enabled: !fullRoot.editMode && tileSlot.isEnabled
                                                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                                    onClicked: root.triggerTilePrimary(tileSlot.tid)
                                                                }

                                                                QQC2.ToolTip.visible: !fullRoot.editMode && cFullMouse.containsMouse
                                                                QQC2.ToolTip.delay: 450
                                                                QQC2.ToolTip.text: root.tileTooltip(tileSlot.tid)
                                                            }
                                                        }

                                                        QQC2.Label {
                                                            Layout.fillWidth: true
                                                            horizontalAlignment: Text.AlignHCenter
                                                            text: root.tileTitle(tileSlot.tid)
                                                            color: root.cTextPrimary
                                                            font.pixelSize: 11
                                                            font.weight: Font.Medium
                                                            elide: Text.ElideRight
                                                            textFormat: Text.PlainText
                                                        }
                                                    }

                                                    // B) WIDE 1- OR 2-COLUMN TILE (same 11px border radius + icon box 8px + title & subtitle)
                                                    Rectangle {
                                                        visible: !rowFrame.isCompactRow
                                                        anchors.fill: parent
                                                        radius: root.rTile
                                                        color: tileSlot.isActive
                                                            ? root.cAccentSoft
                                                            : ((!fullRoot.editMode && (wLeftMouse.containsMouse || wRightMouse.containsMouse))
                                                                ? root.cTileHover
                                                                : root.cTileBg)
                                                        border.width: 1
                                                        border.color: tileSlot.isActive ? root.cAccentBorder : root.cBorder

                                                        Behavior on color { ColorAnimation { duration: 140 } }

                                                        RowLayout {
                                                            anchors.fill: parent
                                                            anchors.leftMargin: 8
                                                            anchors.rightMargin: 10
                                                            spacing: 9

                                                            Rectangle {
                                                                Layout.preferredWidth: 36
                                                                Layout.preferredHeight: 36
                                                                radius: 8
                                                                color: tileSlot.isActive
                                                                    ? ((!fullRoot.editMode && wLeftMouse.containsMouse) ? root.cAccentHover : root.cAccent)
                                                                    : ((!fullRoot.editMode && wLeftMouse.containsMouse) ? root.cTrackBg : root.cTileHover)

                                                                Behavior on color { ColorAnimation { duration: 140 } }

                                                                Kirigami.Icon {
                                                                    anchors.centerIn: parent
                                                                    width: 18
                                                                    height: 18
                                                                    roundToIconSize: false
                                                                    smooth: true
                                                                    source: root.tileIcon(tileSlot.tid)
                                                                    color: tileSlot.isActive ? root.cTextOnAccent : root.cTextPrimary
                                                                }

                                                                MouseArea {
                                                                    id: wLeftMouse
                                                                    anchors.fill: parent
                                                                    hoverEnabled: true
                                                                    enabled: !fullRoot.editMode && tileSlot.isEnabled
                                                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                                    onClicked: root.triggerTilePrimary(tileSlot.tid)
                                                                }

                                                                QQC2.ToolTip.visible: !fullRoot.editMode && wLeftMouse.containsMouse
                                                                QQC2.ToolTip.delay: 450
                                                                QQC2.ToolTip.text: root.tileTooltip(tileSlot.tid)
                                                            }

                                                            Item {
                                                                Layout.fillWidth: true
                                                                Layout.fillHeight: true

                                                                ColumnLayout {
                                                                    anchors.left: parent.left
                                                                    anchors.right: parent.right
                                                                    anchors.verticalCenter: parent.verticalCenter
                                                                    spacing: 1

                                                                    QQC2.Label {
                                                                        Layout.fillWidth: true
                                                                        text: root.tileTitle(tileSlot.tid)
                                                                        color: root.cTextPrimary
                                                                        font.pixelSize: 12
                                                                        font.weight: Font.DemiBold
                                                                        elide: Text.ElideRight
                                                                        textFormat: Text.PlainText
                                                                    }

                                                                    QQC2.Label {
                                                                        Layout.fillWidth: true
                                                                        text: root.tileSubtitle(tileSlot.tid)
                                                                        color: root.cTextSecondary
                                                                        font.pixelSize: 10
                                                                        elide: Text.ElideRight
                                                                        textFormat: Text.PlainText
                                                                    }
                                                                }

                                                                MouseArea {
                                                                    id: wRightMouse
                                                                    anchors.fill: parent
                                                                    hoverEnabled: true
                                                                    enabled: !fullRoot.editMode && (tileSlot.isSplit || tileSlot.isEnabled)
                                                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                                    onClicked: {
                                                                        if (tileSlot.isSplit) {
                                                                            fullRoot.openSubpage(tileSlot.tid);
                                                                        } else {
                                                                            root.triggerTilePrimary(tileSlot.tid);
                                                                        }
                                                                    }
                                                                }
                                                            }
                                                        }
                                                    }

                                                    // C) VISUAL DROP / SWAP PREVIEW INDICATORS
                                                    // Left insertion bar (shows exact landing slot before this tile)
                                                    Rectangle {
                                                        visible: fullRoot.isDragging
                                                            && fullRoot.dropTargetRow === rowFrame.rowIndex
                                                            && fullRoot.dropSwapRow < 0
                                                            && fullRoot.dropTargetInsertIdx === tileSlot.index
                                                        anchors.left: parent.left
                                                        anchors.leftMargin: -6
                                                        anchors.top: parent.top
                                                        height: rowFrame.isCompactRow ? 44 : parent.height
                                                        width: 4
                                                        radius: 2
                                                        color: root.cAccentBorderStrong
                                                        z: 6
                                                    }

                                                    // Right insertion bar (shows exact landing slot after last tile)
                                                    Rectangle {
                                                        visible: fullRoot.isDragging
                                                            && fullRoot.dropTargetRow === rowFrame.rowIndex
                                                            && fullRoot.dropSwapRow < 0
                                                            && tileSlot.index === rowFrame.rowIds.length - 1
                                                            && fullRoot.dropTargetInsertIdx === rowFrame.rowIds.length
                                                        anchors.right: parent.right
                                                        anchors.rightMargin: -6
                                                        anchors.top: parent.top
                                                        height: rowFrame.isCompactRow ? 44 : parent.height
                                                        width: 4
                                                        radius: 2
                                                        color: root.cAccentBorderStrong
                                                        z: 6
                                                    }

                                                    // Direct SWAP highlight overlay (when dragging onto a tile in a full 3/3 row)
                                                    Rectangle {
                                                        visible: fullRoot.isDragging
                                                            && fullRoot.dropSwapRow === rowFrame.rowIndex
                                                            && fullRoot.dropSwapCol === tileSlot.index
                                                        anchors.left: parent.left
                                                        anchors.right: parent.right
                                                        anchors.top: parent.top
                                                        height: rowFrame.isCompactRow ? 44 : parent.height
                                                        radius: root.rTile
                                                        color: root.rgbaHex(root.themePalette.accent, 0.34)
                                                        border.width: 2
                                                        border.color: root.cAccentBorderStrong
                                                        z: 5

                                                        Rectangle {
                                                            anchors.centerIn: parent
                                                            width: 24
                                                            height: 24
                                                            radius: 12
                                                            color: root.cAccent
                                                            border.width: 1
                                                            border.color: root.cTextOnAccent

                                                            QQC2.Label {
                                                                anchors.centerIn: parent
                                                                text: "⇄"
                                                                color: root.cTextOnAccent
                                                                font.pixelSize: 13
                                                                font.weight: Font.Bold
                                                            }
                                                        }
                                                    }

                                                    // D) EDIT MODE DRAG OVERLAY + REMOVE BADGE
                                                    MouseArea {
                                                        id: tileDragMouse
                                                        property real startX: 0
                                                        property real startY: 0

                                                        visible: fullRoot.editMode
                                                        anchors.fill: parent
                                                        cursorShape: fullRoot.isDragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                                        preventStealing: true

                                                        onPressed: function(mouse) {
                                                            startX = mouse.x;
                                                            startY = mouse.y;
                                                            fullRoot.draggingTileId = tileSlot.tid;
                                                            fullRoot.draggingFromRow = rowFrame.rowIndex;
                                                            fullRoot.draggingFromCol = tileSlot.index;
                                                        }
                                                        onPositionChanged: function(mouse) {
                                                            if (!pressed) {
                                                                return;
                                                            }
                                                            if (!fullRoot.isDragging && (Math.abs(mouse.x - startX) > 4 || Math.abs(mouse.y - startY) > 4)) {
                                                                fullRoot.isDragging = true;
                                                            }
                                                            if (fullRoot.isDragging) {
                                                                const pt = tileDragMouse.mapToItem(fullRoot, mouse.x, mouse.y);
                                                                fullRoot.dragGhostX = pt.x;
                                                                fullRoot.dragGhostY = pt.y;
                                                                fullRoot.updateDropTarget(pt.x, pt.y);
                                                            }
                                                        }
                                                        onReleased: fullRoot.commitDrop()
                                                        onCanceled: fullRoot.clearDragState()
                                                    }

                                                    Rectangle {
                                                        visible: fullRoot.editMode && !tileSlot.beingDragged
                                                        anchors.top: parent.top
                                                        anchors.right: parent.right
                                                        anchors.topMargin: -4
                                                        anchors.rightMargin: -4
                                                        width: 18
                                                        height: 18
                                                        radius: 9
                                                        color: rmTileMouse.containsMouse ? root.cDanger : root.cSurface
                                                        border.width: 1
                                                        border.color: root.cBorder
                                                        z: 4

                                                        QQC2.Label {
                                                            anchors.centerIn: parent
                                                            text: "×"
                                                            color: rmTileMouse.containsMouse ? root.cTextOnAccent : root.cTextPrimary
                                                            font.pixelSize: 12
                                                            font.weight: Font.Bold
                                                        }

                                                        MouseArea {
                                                            id: rmTileMouse
                                                            anchors.fill: parent
                                                            hoverEnabled: true
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: root.removeTile(tileSlot.tid)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // --- EDIT MODE EXTRAS: "+ Nova linha" (se < 3 linhas) + "Disponíveis" ---
                            ColumnLayout {
                                visible: fullRoot.editMode
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    id: newRowDropZone
                                    visible: fullRoot.editMode && root.tileRows.length < root.maxRows
                                    Layout.fillWidth: true
                                    implicitHeight: 34
                                    radius: 10
                                    color: (fullRoot.isDragging && fullRoot.dropTargetRow === -2)
                                        ? root.cAccentSoft
                                        : root.rgbaHex(root.themePalette.tile, 0.04)
                                    border.width: 1
                                    border.color: (fullRoot.isDragging && fullRoot.dropTargetRow === -2)
                                        ? root.cAccent
                                        : root.cBorder

                                    QQC2.Label {
                                        anchors.centerIn: parent
                                        text: root.t("edit.newRowZone", { cur: root.tileRows.length, max: root.maxRows })
                                        color: (fullRoot.isDragging && fullRoot.dropTargetRow === -2)
                                            ? root.cTextPrimary
                                            : root.cTextMuted
                                        font.pixelSize: 11
                                    }
                                }

                                QQC2.Label {
                                    Layout.fillWidth: true
                                    text: root.t("edit.availableHeader")
                                    color: root.cTextMuted
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 0.5
                                }

                                Rectangle {
                                    id: availDropPool
                                    readonly property var inactiveIds: root.getInactiveTileIds()

                                    Layout.fillWidth: true
                                    implicitHeight: Math.max(46, availFlow.implicitHeight + 14)
                                    radius: 11
                                    color: (fullRoot.isDragging && fullRoot.dropTargetRow === -3)
                                        ? root.rgbaHex(root.themePalette.danger, 0.14)
                                        : root.rgbaHex(root.themePalette.tile, 0.04)
                                    border.width: 1
                                    border.color: (fullRoot.isDragging && fullRoot.dropTargetRow === -3)
                                        ? root.cDanger
                                        : root.cBorderSubtle

                                    QQC2.Label {
                                        visible: availDropPool.inactiveIds.length === 0
                                        anchors.centerIn: parent
                                        text: root.t("edit.allActive")
                                        color: root.cTextMuted
                                        font.pixelSize: 11
                                    }

                                    Flow {
                                        id: availFlow
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 7
                                        spacing: 6

                                        Repeater {
                                            model: availDropPool.inactiveIds

                                            delegate: Rectangle {
                                                id: availChip

                                                required property string modelData
                                                readonly property string tid: modelData

                                                implicitWidth: availChipRow.implicitWidth + 14
                                                implicitHeight: 30
                                                radius: 8
                                                color: root.cTileBg
                                                border.width: 1
                                                border.color: root.cBorder
                                                opacity: (fullRoot.isDragging && fullRoot.draggingTileId === tid) ? 0.35 : 1.0

                                                RowLayout {
                                                    id: availChipRow
                                                    anchors.centerIn: parent
                                                    spacing: 6

                                                    Kirigami.Icon {
                                                        Layout.preferredWidth: 17
                                                        Layout.preferredHeight: 17
                                                        roundToIconSize: false
                                                        smooth: true
                                                        source: root.tileIcon(availChip.tid)
                                                        color: root.cTextPrimary
                                                    }

                                                    QQC2.Label {
                                                        text: root.tileTitle(availChip.tid)
                                                        color: root.cTextPrimary
                                                        font.pixelSize: 11
                                                        font.weight: Font.Medium
                                                    }

                                                    Rectangle {
                                                        Layout.preferredWidth: 18
                                                        Layout.preferredHeight: 18
                                                        radius: 5
                                                        color: addBtnMouse.containsMouse ? root.cAccent : root.cAccentSoft

                                                        QQC2.Label {
                                                            anchors.centerIn: parent
                                                            text: "+"
                                                            color: addBtnMouse.containsMouse ? root.cTextOnAccent : root.cTextPrimary
                                                            font.pixelSize: 12
                                                            font.weight: Font.Bold
                                                        }

                                                        MouseArea {
                                                            id: addBtnMouse
                                                            anchors.fill: parent
                                                            hoverEnabled: true
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: root.quickAddTile(availChip.tid)
                                                        }
                                                    }
                                                }

                                                MouseArea {
                                                    id: availDragMouse
                                                    property real startX: 0
                                                    property real startY: 0

                                                    anchors.left: parent.left
                                                    anchors.top: parent.top
                                                    anchors.bottom: parent.bottom
                                                    anchors.right: parent.right
                                                    anchors.rightMargin: 24
                                                    cursorShape: fullRoot.isDragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                                    preventStealing: true

                                                    onPressed: function(mouse) {
                                                        startX = mouse.x;
                                                        startY = mouse.y;
                                                        fullRoot.draggingTileId = availChip.tid;
                                                        fullRoot.draggingFromRow = -1;
                                                    }
                                                    onPositionChanged: function(mouse) {
                                                        if (!pressed) {
                                                            return;
                                                        }
                                                        if (!fullRoot.isDragging && (Math.abs(mouse.x - startX) > 4 || Math.abs(mouse.y - startY) > 4)) {
                                                            fullRoot.isDragging = true;
                                                        }
                                                        if (fullRoot.isDragging) {
                                                            const pt = availDragMouse.mapToItem(fullRoot, mouse.x, mouse.y);
                                                            fullRoot.dragGhostX = pt.x;
                                                            fullRoot.dragGhostY = pt.y;
                                                            fullRoot.updateDropTarget(pt.x, pt.y);
                                                        }
                                                    }
                                                    onReleased: fullRoot.commitDrop()
                                                    onCanceled: fullRoot.clearDragState()
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // --- SLIDERS (Ocultos no modo edição) ---
                            ColumnLayout {
                                visible: !fullRoot.editMode
                                Layout.fillWidth: true
                                spacing: 10

                                // SLIDER 1: BRILHO (Condicional) + Botão Luz Noturna
                                RowLayout {
                                    id: brightnessRow
                                    visible: root.brightnessReady
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        Layout.preferredWidth: 28
                                        Layout.preferredHeight: 28
                                        radius: 8
                                        color: brightIconMouse.containsMouse && root.brightnessReady
                                            ? root.cTileHover
                                            : "transparent"

                                        Kirigami.Icon {
                                            anchors.centerIn: parent
                                            width: 17
                                            height: 17
                                            source: "brightness-high"
                                            color: root.cTextPrimary
                                        }

                                        MouseArea {
                                            id: brightIconMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: root.brightnessReady
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.setBrightnessPercent(root.brightnessPercent >= 95 ? 60 : 100)
                                        }

                                        QQC2.ToolTip.visible: brightIconMouse.containsMouse
                                        QQC2.ToolTip.delay: 400
                                        QQC2.ToolTip.text: root.t("slider.brightnessTip", {
                                            display: root.primaryDisplay ? root.primaryDisplay.label : root.t("slider.displayFallback")
                                        })
                                    }

                                    QQC2.Slider {
                                        id: brightnessSlider
                                        Layout.fillWidth: true
                                        implicitHeight: 24
                                        from: 0
                                        to: 100
                                        stepSize: 1
                                        live: true
                                        wheelEnabled: true
                                        enabled: root.brightnessReady

                                        Binding {
                                            target: brightnessSlider
                                            property: "value"
                                            value: root.brightnessPercent
                                            when: !brightnessSlider.pressed
                                        }

                                        onMoved: root.setBrightnessPercent(Math.round(value))

                                        background: Rectangle {
                                            x: brightnessSlider.leftPadding
                                            y: brightnessSlider.topPadding + brightnessSlider.availableHeight / 2 - height / 2
                                            width: brightnessSlider.availableWidth
                                            height: 4
                                            radius: 2
                                            color: root.cTrackBg

                                            Rectangle {
                                                width: root.brightnessReady ? (brightnessSlider.visualPosition * parent.width) : 0
                                                height: parent.height
                                                radius: 2
                                                color: root.cAccent
                                            }
                                        }

                                        handle: Rectangle {
                                            visible: root.brightnessReady
                                            x: brightnessSlider.leftPadding + brightnessSlider.visualPosition * (brightnessSlider.availableWidth - width)
                                            y: brightnessSlider.topPadding + brightnessSlider.availableHeight / 2 - height / 2
                                            width: 16
                                            height: 16
                                            radius: 8
                                            color: root.cAccent
                                            border.width: 3
                                            border.color: root.cTextOnAccent
                                            scale: brightnessSlider.pressed ? 1.12 : (brightnessSlider.hovered ? 1.06 : 1.0)

                                            Behavior on scale { NumberAnimation { duration: 100 } }
                                        }
                                    }

                                    QQC2.Label {
                                        Layout.preferredWidth: 34
                                        horizontalAlignment: Text.AlignRight
                                        text: (brightnessSlider.pressed ? Math.round(brightnessSlider.value) : root.brightnessPercent) + "%"
                                        color: root.cTextSecondary
                                        font.pixelSize: 12
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: 28
                                        Layout.preferredHeight: 28
                                        radius: 8
                                        color: nightCfgMouse.containsMouse ? root.cTileHover : "transparent"

                                        Kirigami.Icon {
                                            anchors.centerIn: parent
                                            width: 15
                                            height: 15
                                            roundToIconSize: false
                                            smooth: true
                                            source: "weather-clear-night-symbolic"
                                            color: nightCfgMouse.containsMouse ? root.cTextPrimary : root.cTextSecondary
                                        }

                                        MouseArea {
                                            id: nightCfgMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                KCM.KCMLauncher.openSystemSettings("kcm_nightlight");
                                                root.expanded = false;
                                            }
                                        }

                                        QQC2.ToolTip.visible: nightCfgMouse.containsMouse
                                        QQC2.ToolTip.delay: 450
                                        QQC2.ToolTip.text: root.t("slider.nightLightSettings")
                                    }
                                }

                                // SLIDER 2: VOLUME (com throttle 30ms + > para AudioPage)
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        Layout.preferredWidth: 28
                                        Layout.preferredHeight: 28
                                        radius: 8
                                        color: muteMouse.containsMouse && root.defaultSink !== null
                                            ? root.cTileHover
                                            : "transparent"

                                        Kirigami.Icon {
                                            anchors.centerIn: parent
                                            width: 17
                                            height: 17
                                            source: root.volumeIconName
                                            color: root.cTextPrimary
                                        }

                                        MouseArea {
                                            id: muteMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: root.defaultSink !== null
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.toggleMute()
                                        }

                                        QQC2.ToolTip.visible: muteMouse.containsMouse
                                        QQC2.ToolTip.delay: 450
                                        QQC2.ToolTip.text: root.isMuted ? root.t("slider.unmute") : root.t("slider.mute")
                                    }

                                    QQC2.Slider {
                                        id: volumeSlider
                                        property int pendingVolume: -1
                                        property int lastSentVolume: -1

                                        Layout.fillWidth: true
                                        implicitHeight: 24
                                        from: 0
                                        to: 100
                                        stepSize: 1
                                        live: true
                                        wheelEnabled: true
                                        enabled: root.defaultSink !== null

                                        function flushVolume() {
                                            if (pendingVolume < 0) {
                                                return;
                                            }
                                            const target = pendingVolume;
                                            pendingVolume = -1;
                                            if (target !== lastSentVolume) {
                                                lastSentVolume = target;
                                                root.setMasterVolumePercent(target);
                                            }
                                        }

                                        Timer {
                                            id: volumeThrottleTimer
                                            interval: 30
                                            repeat: false
                                            onTriggered: volumeSlider.flushVolume()
                                        }

                                        Binding {
                                            target: volumeSlider
                                            property: "value"
                                            value: root.displayVolumePercent
                                            when: !volumeSlider.pressed && !volumeThrottleTimer.running
                                        }

                                        onMoved: {
                                            const target = Math.max(0, Math.min(100, Math.round(value)));
                                            pendingVolume = target;
                                            if (!volumeThrottleTimer.running) {
                                                flushVolume();
                                                volumeThrottleTimer.start();
                                            }
                                        }

                                        onPressedChanged: {
                                            if (!pressed) {
                                                flushVolume();
                                                volumeThrottleTimer.restart();
                                                lastSentVolume = -1;
                                            } else {
                                                lastSentVolume = root.displayVolumePercent;
                                            }
                                        }

                                        background: Rectangle {
                                            x: volumeSlider.leftPadding
                                            y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                                            width: volumeSlider.availableWidth
                                            height: 4
                                            radius: 2
                                            color: root.cTrackBg

                                            Rectangle {
                                                width: volumeSlider.visualPosition * parent.width
                                                height: parent.height
                                                radius: 2
                                                color: root.cAccent
                                            }
                                        }

                                        handle: Rectangle {
                                            x: volumeSlider.leftPadding + volumeSlider.visualPosition * (volumeSlider.availableWidth - width)
                                            y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                                            width: 16
                                            height: 16
                                            radius: 8
                                            color: root.cAccent
                                            border.width: 3
                                            border.color: root.cTextOnAccent
                                            scale: volumeSlider.pressed ? 1.12 : (volumeSlider.hovered ? 1.06 : 1.0)

                                            Behavior on scale { NumberAnimation { duration: 100 } }
                                        }
                                    }

                                    QQC2.Label {
                                        Layout.preferredWidth: 34
                                        horizontalAlignment: Text.AlignRight
                                        text: ((volumeSlider.pressed || volumeThrottleTimer.running)
                                            ? Math.round(volumeSlider.value)
                                            : root.displayVolumePercent) + "%"
                                        color: root.cTextSecondary
                                        font.pixelSize: 12
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: 28
                                        Layout.preferredHeight: 28
                                        radius: 8
                                        color: audioExpandMouse.containsMouse ? root.cTileHover : "transparent"

                                        Kirigami.Icon {
                                            anchors.centerIn: parent
                                            width: 14
                                            height: 14
                                            source: "go-next-symbolic"
                                            color: audioExpandMouse.containsMouse ? root.cTextPrimary : root.cTextSecondary
                                        }

                                        MouseArea {
                                            id: audioExpandMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: fullRoot.openSubpage("audio")
                                        }

                                        QQC2.ToolTip.visible: audioExpandMouse.containsMouse
                                        QQC2.ToolTip.delay: 450
                                        QQC2.ToolTip.text: root.t("slider.audioMixer")
                                    }
                                }
                            }
                        }
                    }

                    // --- RODAPÉ INFORMATIVO CENTRALIZADO (SEM BOTÃO; + BATERIA BT EM VERDE) ---
                    Rectangle {
                        visible: !fullRoot.editMode
                        Layout.fillWidth: true
                        implicitHeight: 38
                        color: "transparent"

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            height: 1
                            color: root.cBorderSubtle
                        }

                        RowLayout {
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, parent.width - 28)
                            spacing: 7

                            Kirigami.Icon {
                                Layout.preferredWidth: 14
                                Layout.preferredHeight: 14
                                roundToIconSize: false
                                smooth: true
                                source: (root.defaultSink && root.defaultSink.iconName)
                                    ? root.defaultSink.iconName
                                    : "audio-headphones"
                                color: root.cTextSecondary
                            }

                            QQC2.Label {
                                Layout.fillWidth: true
                                text: root.defaultSinkLabel
                                color: root.cTextSecondary
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                            }

                            QQC2.Label {
                                visible: root.activeAudioBatteryPercent >= 0
                                text: "- " + root.t("footer.batteryPct", { pct: root.activeAudioBatteryPercent })
                                color: root.cStatusOk
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                textFormat: Text.PlainText
                            }
                        }
                    }
                }
            }

            // === VIEW 1: NETWORK SUBPAGE ===
            Item {
                id: networkWrap
                width: pageViewport.width
                height: pageViewport.height
                x: fullRoot.activeSubpage === "network" ? 0 : 24
                opacity: fullRoot.activeSubpage === "network" ? 1.0 : 0.0
                visible: opacity > 0.01
                enabled: fullRoot.activeSubpage === "network"
                layer.enabled: netXAnim.running || netOpAnim.running

                Behavior on x { NumberAnimation { id: netXAnim; duration: 170; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { id: netOpAnim; duration: 150; easing.type: Easing.OutCubic } }

                Loader {
                    anchors.fill: parent
                    active: fullRoot.pagesWarmed || fullRoot.activeSubpage === "network"
                    sourceComponent: networkPageComp
                }
            }

            // === VIEW 2: BLUETOOTH SUBPAGE ===
            Item {
                id: bluetoothWrap
                width: pageViewport.width
                height: pageViewport.height
                x: fullRoot.activeSubpage === "bluetooth" ? 0 : 24
                opacity: fullRoot.activeSubpage === "bluetooth" ? 1.0 : 0.0
                visible: opacity > 0.01
                enabled: fullRoot.activeSubpage === "bluetooth"
                layer.enabled: btXAnim.running || btOpAnim.running

                Behavior on x { NumberAnimation { id: btXAnim; duration: 170; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { id: btOpAnim; duration: 150; easing.type: Easing.OutCubic } }

                Loader {
                    anchors.fill: parent
                    active: fullRoot.pagesWarmed || fullRoot.activeSubpage === "bluetooth"
                    sourceComponent: bluetoothPageComp
                }
            }

            // === VIEW 3: AUDIO SUBPAGE ===
            Item {
                id: audioWrap
                width: pageViewport.width
                height: pageViewport.height
                x: fullRoot.activeSubpage === "audio" ? 0 : 24
                opacity: fullRoot.activeSubpage === "audio" ? 1.0 : 0.0
                visible: opacity > 0.01
                enabled: fullRoot.activeSubpage === "audio"
                layer.enabled: audXAnim.running || audOpAnim.running

                Behavior on x { NumberAnimation { id: audXAnim; duration: 170; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { id: audOpAnim; duration: 150; easing.type: Easing.OutCubic } }

                Loader {
                    anchors.fill: parent
                    active: fullRoot.pagesWarmed || fullRoot.activeSubpage === "audio"
                    sourceComponent: audioPageComp
                }
            }

            // === VIEW 4: NOTIFICATIONS SUBPAGE ===
            Item {
                id: notifWrap
                width: pageViewport.width
                height: pageViewport.height
                x: fullRoot.activeSubpage === "notif" ? 0 : 24
                opacity: fullRoot.activeSubpage === "notif" ? 1.0 : 0.0
                visible: opacity > 0.01
                enabled: fullRoot.activeSubpage === "notif"
                layer.enabled: ntfXAnim.running || ntfOpAnim.running

                Behavior on x { NumberAnimation { id: ntfXAnim; duration: 170; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { id: ntfOpAnim; duration: 150; easing.type: Easing.OutCubic } }

                Loader {
                    anchors.fill: parent
                    active: fullRoot.pagesWarmed || fullRoot.activeSubpage === "notif"
                    sourceComponent: notifPageComp
                }
            }

            // === VIEW 5: THEME SUBPAGE ===
            Item {
                id: themeWrap
                width: pageViewport.width
                height: pageViewport.height
                x: fullRoot.activeSubpage === "theme" ? 0 : 24
                opacity: fullRoot.activeSubpage === "theme" ? 1.0 : 0.0
                visible: opacity > 0.01
                enabled: fullRoot.activeSubpage === "theme"
                layer.enabled: thmXAnim.running || thmOpAnim.running

                Behavior on x { NumberAnimation { id: thmXAnim; duration: 170; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { id: thmOpAnim; duration: 150; easing.type: Easing.OutCubic } }

                Loader {
                    id: themePageLoader
                    anchors.fill: parent
                    active: fullRoot.pagesWarmed || fullRoot.activeSubpage === "theme"
                    sourceComponent: themePageComp
                    onLoaded: {
                        if (fullRoot.activeSubpage === "theme" && item) {
                            (item as ThemePage).refreshStatus();
                        }
                    }
                }
            }
        }

        // ---------------------------------------------------------------------
        // 2. CARD MULTIMÍDIA MPRIS (EMBAIXO; OCULTO EM SUBPÁGINAS E NO MODO EDITAR)
        // ---------------------------------------------------------------------
        Rectangle {
            id: mprisCard
            visible: root.hasActiveMedia && fullRoot.activeSubpage === "" && !fullRoot.editMode
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            anchors.bottomMargin: 6
            height: 66
            radius: 12
            color: root.cTileBg
            border.width: 1
            border.color: root.cBorderSubtle

            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 44
                    radius: 10
                    border.width: 1
                    border.color: root.cBorder
                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0.0; color: root.cAccent }
                        GradientStop { position: 0.6; color: root.cAccentHover }
                        GradientStop { position: 1.0; color: root.cSurface }
                    }

                    Kirigami.ShadowedImage {
                        id: artCover
                        anchors.fill: parent
                        radius: 10
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        source: root.currentPlayer ? root.currentPlayer.artUrl : ""
                        visible: status === Image.Ready
                    }

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: 22
                        height: 22
                        visible: artCover.status !== Image.Ready
                        source: (root.currentPlayer && root.currentPlayer.iconName)
                            ? root.currentPlayer.iconName
                            : "media-playback-start"
                        color: root.cTextOnAccent
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    QQC2.Label {
                        visible: text.length > 0
                        Layout.fillWidth: true
                        text: (root.currentPlayer && root.currentPlayer.identity)
                            ? root.currentPlayer.identity.toUpperCase()
                            : ""
                        color: root.cTextMuted
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.6
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }

                    QQC2.Label {
                        Layout.fillWidth: true
                        text: (root.currentPlayer && root.currentPlayer.track)
                            ? root.currentPlayer.track
                            : ((root.currentPlayer && root.currentPlayer.identity) ? root.currentPlayer.identity : root.t("media.fallback"))
                        color: root.cTextPrimary
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }

                    QQC2.Label {
                        visible: text.length > 0
                        Layout.fillWidth: true
                        text: {
                            if (!root.currentPlayer) {
                                return "";
                            }
                            if (root.currentPlayer.artist && root.currentPlayer.artist.length > 0) {
                                return root.currentPlayer.artist;
                            }
                            if (root.currentPlayer.album && root.currentPlayer.album.length > 0) {
                                return root.currentPlayer.album;
                            }
                            return root.currentPlayer.identity || "";
                        }
                        color: root.cTextSecondary
                        font.pixelSize: 12
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                }

                RowLayout {
                    spacing: 4

                    Rectangle {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        radius: 8
                        color: prevMouse.containsMouse && prevMouse.enabled ? root.cTileHover : "transparent"
                        opacity: prevMouse.enabled ? 1.0 : 0.35

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 15
                            height: 15
                            source: "media-skip-backward"
                            color: root.cTextPrimary
                        }

                        MouseArea {
                            id: prevMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: root.currentPlayer !== null && root.currentPlayer.canGoPrevious
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (root.currentPlayer) {
                                    root.currentPlayer.Previous();
                                }
                            }
                        }

                        QQC2.ToolTip.visible: prevMouse.containsMouse && prevMouse.enabled
                        QQC2.ToolTip.delay: 450
                        QQC2.ToolTip.text: root.t("media.previous")
                    }

                    Rectangle {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        radius: 8
                        color: playMouse.containsMouse && playMouse.enabled ? root.cAccentHover : root.cAccent
                        opacity: playMouse.enabled ? 1.0 : 0.45

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 15
                            height: 15
                            source: root.isMediaPlaying ? "media-playback-pause" : "media-playback-start"
                            color: root.cTextOnAccent
                        }

                        MouseArea {
                            id: playMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: root.currentPlayer !== null
                                && (root.isMediaPlaying ? root.currentPlayer.canPause : root.currentPlayer.canPlay)
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (root.currentPlayer) {
                                    root.currentPlayer.PlayPause();
                                }
                            }
                        }

                        QQC2.ToolTip.visible: playMouse.containsMouse && playMouse.enabled
                        QQC2.ToolTip.delay: 450
                        QQC2.ToolTip.text: root.isMediaPlaying ? root.t("media.pause") : root.t("media.play")
                    }

                    Rectangle {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        radius: 8
                        color: nextMouse.containsMouse && nextMouse.enabled ? root.cTileHover : "transparent"
                        opacity: nextMouse.enabled ? 1.0 : 0.35

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 15
                            height: 15
                            source: "media-skip-forward"
                            color: root.cTextPrimary
                        }

                        MouseArea {
                            id: nextMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: root.currentPlayer !== null && root.currentPlayer.canGoNext
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (root.currentPlayer) {
                                    root.currentPlayer.Next();
                                }
                            }
                        }

                        QQC2.ToolTip.visible: nextMouse.containsMouse && nextMouse.enabled
                        QQC2.ToolTip.delay: 450
                        QQC2.ToolTip.text: root.t("media.next")
                    }
                }
            }
        }

        // ---------------------------------------------------------------------
        // 3. FLOATING DRAG GHOST (Internal QML Drag & Drop feedback + live action hint)
        // ---------------------------------------------------------------------
        Rectangle {
            id: dragGhost
            readonly property string actionHint: {
                if (fullRoot.dropTargetBlocked) {
                    return root.t("edit.hintRowFull");
                }
                if (fullRoot.dropSwapTileId.length > 0) {
                    return root.t("edit.hintSwap", { name: root.tileTitle(fullRoot.dropSwapTileId) });
                }
                if (fullRoot.dropTargetRow >= 0 && fullRoot.dropTargetInsertIdx >= 0) {
                    return root.t("edit.hintMoveRow", { row: fullRoot.dropTargetRow + 1 });
                }
                if (fullRoot.dropTargetRow === -2) {
                    return root.t("edit.hintNewRow");
                }
                if (fullRoot.dropTargetRow === -3) {
                    return root.t("edit.hintHide");
                }
                return "";
            }

            visible: fullRoot.isDragging && fullRoot.draggingTileId.length > 0
            x: Math.max(4, Math.min(fullRoot.width - width - 4, fullRoot.dragGhostX - width / 2))
            y: Math.max(4, Math.min(fullRoot.height - height - 4, fullRoot.dragGhostY - height / 2))
            width: Math.min(fullRoot.width - 12, ghostCol.implicitWidth + 22)
            height: actionHint.length > 0 ? 48 : 36
            radius: 10
            color: root.cSurface
            border.width: 1
            border.color: (fullRoot.dropTargetBlocked || fullRoot.dropTargetRow === -3) ? root.cDanger : root.cAccent
            opacity: 0.96
            z: 99

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: (fullRoot.dropTargetBlocked || fullRoot.dropTargetRow === -3)
                    ? root.rgbaHex(root.themePalette.danger, 0.18)
                    : root.cAccentSoft
            }

            ColumnLayout {
                id: ghostCol
                anchors.centerIn: parent
                spacing: 1

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 7

                    Kirigami.Icon {
                        Layout.preferredWidth: 17
                        Layout.preferredHeight: 17
                        roundToIconSize: false
                        smooth: true
                        source: root.tileIcon(fullRoot.draggingTileId)
                        color: root.cTextPrimary
                    }

                    QQC2.Label {
                        text: root.tileTitle(fullRoot.draggingTileId)
                        color: root.cTextPrimary
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }

                QQC2.Label {
                    visible: dragGhost.actionHint.length > 0
                    Layout.alignment: Qt.AlignHCenter
                    text: dragGhost.actionHint
                    color: fullRoot.dropTargetRow === -3 ? root.cDanger : root.cTextSecondary
                    font.pixelSize: 10
                    font.weight: Font.Medium
                }
            }
        }

        // =====================================================================
        // SUBPAGE COMPONENTS (pre-warmed inside Loaders)
        // =====================================================================
        Component {
            id: networkPageComp

            NetworkPage {
                lang: root.lang
                nmHandler: nmHandlerObj
                enabledConnections: enabledConnObj
                availableDevices: availDevObj
                appletProxyModel: netProxyModel
                accentColor: root.cAccent
                accentHoverColor: root.cAccentHover
                accentSoftColor: root.cAccentSoft
                accentBorderColor: root.cAccentBorder
                textPrimaryColor: root.cTextPrimary
                textSecondaryColor: root.cTextSecondary
                textMutedColor: root.cTextMuted
                textOnAccentColor: root.cTextOnAccent
                tileBgColor: root.cTileBg
                tileHoverColor: root.cTileHover
                trackBgColor: root.cTrackBg
                borderColor: root.cBorder
                borderSubtleColor: root.cBorderSubtle
                footerBgColor: root.cFooterBg
                statusOkColor: root.cStatusOk
                dangerColor: root.cDanger
                onBackRequested: fullRoot.closeSubpage()
                onClosePopupRequested: root.expanded = false
                onRefreshRequested: root.refreshNetworkModel()
            }
        }

        Component {
            id: bluetoothPageComp

            BluetoothPage {
                lang: root.lang
                accentColor: root.cAccent
                accentHoverColor: root.cAccentHover
                accentSoftColor: root.cAccentSoft
                accentBorderColor: root.cAccentBorder
                textPrimaryColor: root.cTextPrimary
                textSecondaryColor: root.cTextSecondary
                textMutedColor: root.cTextMuted
                textOnAccentColor: root.cTextOnAccent
                tileBgColor: root.cTileBg
                tileHoverColor: root.cTileHover
                trackBgColor: root.cTrackBg
                borderColor: root.cBorder
                borderSubtleColor: root.cBorderSubtle
                footerBgColor: root.cFooterBg
                statusOkColor: root.cStatusOk
                dangerColor: root.cDanger
                onBackRequested: fullRoot.closeSubpage()
                onClosePopupRequested: root.expanded = false
            }
        }

        Component {
            id: audioPageComp

            AudioPage {
                lang: root.lang
                accentColor: root.cAccent
                accentHoverColor: root.cAccentHover
                accentSoftColor: root.cAccentSoft
                accentBorderColor: root.cAccentBorder
                textPrimaryColor: root.cTextPrimary
                textSecondaryColor: root.cTextSecondary
                textMutedColor: root.cTextMuted
                textOnAccentColor: root.cTextOnAccent
                tileBgColor: root.cTileBg
                tileHoverColor: root.cTileHover
                trackBgColor: root.cTrackBg
                borderColor: root.cBorder
                borderSubtleColor: root.cBorderSubtle
                footerBgColor: root.cFooterBg
                statusOkColor: root.cStatusOk
                dangerColor: root.cDanger
                onBackRequested: fullRoot.closeSubpage()
                onClosePopupRequested: root.expanded = false
            }
        }

        Component {
            id: notifPageComp

            NotifPage {
                lang: root.lang
                notifModel: notificationsModel
                isDndActive: root.isDndActive
                accentColor: root.cAccent
                accentHoverColor: root.cAccentHover
                accentSoftColor: root.cAccentSoft
                accentBorderColor: root.cAccentBorder
                textPrimaryColor: root.cTextPrimary
                textSecondaryColor: root.cTextSecondary
                textMutedColor: root.cTextMuted
                textOnAccentColor: root.cTextOnAccent
                tileBgColor: root.cTileBg
                tileHoverColor: root.cTileHover
                trackBgColor: root.cTrackBg
                borderColor: root.cBorder
                borderSubtleColor: root.cBorderSubtle
                footerBgColor: root.cFooterBg
                statusOkColor: root.cStatusOk
                dangerColor: root.cDanger
                onBackRequested: fullRoot.closeSubpage()
                onClosePopupRequested: root.expanded = false
                onToggleDndRequested: root.toggleDnd()
            }
        }

        Component {
            id: themePageComp

            ThemePage {
                lang: root.lang
                activeThemeId: root.activeThemeId
                accentColor: root.cAccent
                accentHoverColor: root.cAccentHover
                accentSoftColor: root.cAccentSoft
                accentBorderColor: root.cAccentBorder
                textPrimaryColor: root.cTextPrimary
                textSecondaryColor: root.cTextSecondary
                textMutedColor: root.cTextMuted
                textOnAccentColor: root.cTextOnAccent
                tileBgColor: root.cTileBg
                tileHoverColor: root.cTileHover
                trackBgColor: root.cTrackBg
                borderColor: root.cBorder
                borderSubtleColor: root.cBorderSubtle
                footerBgColor: root.cFooterBg
                statusOkColor: root.cStatusOk
                dangerColor: root.cDanger
                onBackRequested: fullRoot.closeSubpage()
                onClosePopupRequested: root.expanded = false
            }
        }
    }
}
