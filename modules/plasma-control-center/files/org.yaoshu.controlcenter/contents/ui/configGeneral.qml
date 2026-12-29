import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as Plasma5Support
import "i18n.js" as I18n

KCM.SimpleKCM {
    id: configPage

    readonly property string defaultRowsJson: '[["network","bluetooth","notif"],["screenshot","record","mic"],["nightlight","airplane","settings"]]'

    property string cfg_language: "auto"
    property string cfg_rowsLayout: defaultRowsJson
    property string cfg_screenshotCommand: "spectacle -r"
    property string cfg_screenshotLabel: ""
    property string cfg_recordCommand: "spectacle -R r"
    property string cfg_recordLabel: ""

    readonly property string resolvedLang: I18n.resolveLang(cfg_language, Qt.locale().name)
    readonly property var languageCodes: ["auto", "pt_BR", "en"]

    property bool initialized: false
    property bool userChangedLanguage: false
    property string activeDiscoverCmd: ""
    property bool loadingApps: true
    property var discoveredScreenshot: []
    property var discoveredRecord: []
    property var allInstalledApps: []

    property var screenshotModel: []
    property var recordModel: []

    readonly property string discoverScriptPath: {
        const u = String(Qt.resolvedUrl("../scripts/discover_apps.py"));
        return decodeURIComponent(u.replace(/^file:\/\//, ""));
    }
    readonly property string discoverCmd: "python3 '" + discoverScriptPath.replace(/'/g, "'\\''") + "' --lang " + resolvedLang

    function t(key, params) {
        return I18n.tr(resolvedLang, key, params);
    }

    function languageLabel(code: string): string {
        if (code === "pt_BR") {
            return "Português (Brasil)";
        }
        if (code === "en") {
            return "English";
        }
        return t("cfg.langAuto");
    }

    function indexForLanguage(langPref: string): int {
        const idx = languageCodes.indexOf(langPref);
        return idx >= 0 ? idx : 0;
    }

    function fallbackLabelForCmd(cmd: string): string {
        const trimmed = (cmd || "").trim();
        if (!trimmed) {
            return t("cfg.notSet");
        }
        const first = trimmed.split(/\s+/)[0] || trimmed;
        const slash = first.lastIndexOf("/");
        return slash >= 0 ? first.slice(slash + 1) : first;
    }

    function findAppInList(list, cmd: string): var {
        const trimmed = (cmd || "").trim();
        if (!trimmed || !list) {
            return null;
        }
        for (let i = 0; i < list.length; ++i) {
            if (list[i].cmd === trimmed) {
                return list[i];
            }
        }
        return null;
    }

    function findAppByCmd(cmd: string): var {
        return findAppInList(allInstalledApps, cmd);
    }

    function buildComboModel(baseList, currentCmd: string, currentLabel: string, fallbackIcon: string): var {
        const out = [];
        const trimmedCmd = (currentCmd || "").trim();
        let foundCurrent = false;

        for (let i = 0; i < baseList.length; ++i) {
            const item = baseList[i];
            if (item.cmd === trimmedCmd) {
                foundCurrent = true;
            }
            out.push({
                label: item.label,
                cmd: item.cmd,
                icon: item.icon || fallbackIcon,
                comment: item.comment || "",
                isOther: false
            });
        }

        if (!foundCurrent && trimmedCmd.length > 0) {
            const matched = findAppByCmd(trimmedCmd);
            out.push({
                label: (currentLabel && currentLabel.trim().length > 0)
                    ? currentLabel.trim()
                    : (matched ? matched.label : fallbackLabelForCmd(trimmedCmd)),
                cmd: trimmedCmd,
                icon: matched ? (matched.icon || fallbackIcon) : "application-x-executable",
                comment: matched ? (matched.comment || "") : trimmedCmd,
                isOther: false
            });
        }

        out.push({
            label: t("cfg.otherApp"),
            cmd: "",
            icon: "applications-other",
            comment: t("cfg.otherAppDesc"),
            isOther: true
        });
        return out;
    }

    function indexForCmd(modelList, cmd: string): int {
        const trimmed = (cmd || "").trim();
        for (let i = 0; i < modelList.length; ++i) {
            if (!modelList[i].isOther && modelList[i].cmd === trimmed) {
                return i;
            }
        }
        return modelList.length > 1 ? 0 : -1;
    }

    function scheduleRebuildModels() {
        rebuildTimer.restart();
    }

    function rebuildModels() {
        screenshotModel = buildComboModel(
            discoveredScreenshot,
            cfg_screenshotCommand,
            cfg_screenshotLabel,
            "transform-crop-symbolic"
        );
        recordModel = buildComboModel(
            discoveredRecord,
            cfg_recordCommand,
            cfg_recordLabel,
            "camera-video-symbolic"
        );
        shotCombo.currentIndex = indexForCmd(screenshotModel, cfg_screenshotCommand);
        recordCombo.currentIndex = indexForCmd(recordModel, cfg_recordCommand);
    }

    function runDiscover() {
        const cmd = discoverCmd;
        if (activeDiscoverCmd.length > 0 && activeDiscoverCmd !== cmd) {
            discoverSource.disconnectSource(activeDiscoverCmd);
        }
        activeDiscoverCmd = cmd;
        loadingApps = true;
        discoverSource.disconnectSource(cmd);
        discoverSource.connectSource(cmd);
    }

    onCfg_languageChanged: {
        langCombo.currentIndex = indexForLanguage(cfg_language);
    }
    onCfg_screenshotCommandChanged: {
        const idx = indexForCmd(screenshotModel, cfg_screenshotCommand);
        if (idx >= 0) {
            shotCombo.currentIndex = idx;
        } else {
            scheduleRebuildModels();
        }
    }
    onCfg_screenshotLabelChanged: scheduleRebuildModels()
    onCfg_recordCommandChanged: {
        const idx = indexForCmd(recordModel, cfg_recordCommand);
        if (idx >= 0) {
            recordCombo.currentIndex = idx;
        } else {
            scheduleRebuildModels();
        }
    }
    onCfg_recordLabelChanged: scheduleRebuildModels()
    onResolvedLangChanged: {
        scheduleRebuildModels();
        if (initialized) {
            runDiscover();
        }
    }

    Component.onCompleted: {
        initialized = true;
        langCombo.currentIndex = indexForLanguage(cfg_language);
        rebuildModels();
        runDiscover();
    }

    Timer {
        id: rebuildTimer
        interval: 40
        repeat: false
        onTriggered: {
            if (langCombo.popup.visible || shotCombo.popup.visible || recordCombo.popup.visible) {
                rebuildTimer.restart();
                return;
            }
            configPage.rebuildModels();
        }
    }

    Plasma5Support.DataSource {
        id: discoverSource
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            const raw = data && data["stdout"] ? String(data["stdout"]).trim() : "";
            discoverSource.disconnectSource(sourceName);
            if (sourceName !== configPage.activeDiscoverCmd) {
                return;
            }
            configPage.loadingApps = false;
            if (raw.length > 0) {
                try {
                    const parsed = JSON.parse(raw);
                    configPage.discoveredScreenshot = Array.isArray(parsed.screenshot) ? parsed.screenshot : [];
                    configPage.discoveredRecord = Array.isArray(parsed.record) ? parsed.record : [];
                    configPage.allInstalledApps = Array.isArray(parsed.all) ? parsed.all : [];
                } catch (e) {
                    configPage.discoveredScreenshot = [];
                    configPage.discoveredRecord = [];
                    configPage.allInstalledApps = [];
                }
            }
            if (configPage.userChangedLanguage) {
                if (configPage.cfg_screenshotLabel.trim().length > 0) {
                    const shotMatch = configPage.findAppInList(configPage.discoveredScreenshot, configPage.cfg_screenshotCommand)
                        || configPage.findAppByCmd(configPage.cfg_screenshotCommand);
                    if (shotMatch && shotMatch.label) {
                        configPage.cfg_screenshotLabel = shotMatch.label;
                    }
                }
                if (configPage.cfg_recordLabel.trim().length > 0) {
                    const recMatch = configPage.findAppInList(configPage.discoveredRecord, configPage.cfg_recordCommand)
                        || configPage.findAppByCmd(configPage.cfg_recordCommand);
                    if (recMatch && recMatch.label) {
                        configPage.cfg_recordLabel = recMatch.label;
                    }
                }
            }
            configPage.scheduleRebuildModels();
        }
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: langCombo
            Kirigami.FormData.label: configPage.t("cfg.languageLabel")
            Layout.minimumWidth: 260
            model: configPage.languageCodes
            displayText: configPage.languageLabel(configPage.cfg_language)
            Kirigami.StyleHints.iconName: "preferences-desktop-locale"

            delegate: QQC2.MenuItem {
                required property var modelData
                required property int index

                width: ListView.view ? ListView.view.width : implicitWidth
                text: configPage.languageLabel(String(modelData))
                highlighted: langCombo.highlightedIndex === index
            }

            onActivated: function(idx) {
                if (idx < 0 || idx >= configPage.languageCodes.length) {
                    return;
                }
                const nextLang = configPage.languageCodes[idx];
                Qt.callLater(function() {
                    if (nextLang !== configPage.cfg_language) {
                        configPage.userChangedLanguage = true;
                        configPage.cfg_language = nextLang;
                    }
                });
            }
        }

        QQC2.ComboBox {
            id: shotCombo
            Kirigami.FormData.label: configPage.t("cfg.screenshotLabel")
            Layout.minimumWidth: 260
            model: configPage.screenshotModel
            textRole: "label"
            Kirigami.StyleHints.iconName: (shotCombo.currentIndex >= 0 && shotCombo.currentIndex < configPage.screenshotModel.length)
                ? configPage.screenshotModel[shotCombo.currentIndex].icon
                : "transform-crop-symbolic"

            delegate: QQC2.MenuItem {
                id: shotDelegate
                required property var modelData
                required property int index

                width: ListView.view ? ListView.view.width : implicitWidth
                highlighted: shotCombo.highlightedIndex === index
                text: modelData.label
                icon.name: modelData.icon

                Kirigami.Separator {
                    visible: shotDelegate.modelData.isOther && shotDelegate.index > 0
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                }
            }

            QQC2.ToolTip.visible: hovered && configPage.cfg_screenshotCommand.length > 0
            QQC2.ToolTip.delay: 500
            QQC2.ToolTip.text: configPage.t("cfg.commandTip", { cmd: configPage.cfg_screenshotCommand })

            onActivated: function(idx) {
                if (idx < 0 || idx >= configPage.screenshotModel.length) {
                    return;
                }
                const picked = configPage.screenshotModel[idx];
                Qt.callLater(function() {
                    if (picked.isOther) {
                        shotCombo.currentIndex = configPage.indexForCmd(configPage.screenshotModel, configPage.cfg_screenshotCommand);
                        appPickerDialog.openFor("screenshot", configPage.cfg_screenshotCommand, configPage.cfg_screenshotLabel);
                        return;
                    }
                    configPage.cfg_screenshotCommand = picked.cmd;
                    configPage.cfg_screenshotLabel = picked.label;
                });
            }
        }

        QQC2.ComboBox {
            id: recordCombo
            Kirigami.FormData.label: configPage.t("cfg.recordLabel")
            Layout.minimumWidth: 260
            model: configPage.recordModel
            textRole: "label"
            Kirigami.StyleHints.iconName: (recordCombo.currentIndex >= 0 && recordCombo.currentIndex < configPage.recordModel.length)
                ? configPage.recordModel[recordCombo.currentIndex].icon
                : "camera-video-symbolic"

            delegate: QQC2.MenuItem {
                id: recDelegate
                required property var modelData
                required property int index

                width: ListView.view ? ListView.view.width : implicitWidth
                highlighted: recordCombo.highlightedIndex === index
                text: modelData.label
                icon.name: modelData.icon

                Kirigami.Separator {
                    visible: recDelegate.modelData.isOther && recDelegate.index > 0
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                }
            }

            QQC2.ToolTip.visible: hovered && configPage.cfg_recordCommand.length > 0
            QQC2.ToolTip.delay: 500
            QQC2.ToolTip.text: configPage.t("cfg.commandTip", { cmd: configPage.cfg_recordCommand })

            onActivated: function(idx) {
                if (idx < 0 || idx >= configPage.recordModel.length) {
                    return;
                }
                const picked = configPage.recordModel[idx];
                Qt.callLater(function() {
                    if (picked.isOther) {
                        recordCombo.currentIndex = configPage.indexForCmd(configPage.recordModel, configPage.cfg_recordCommand);
                        appPickerDialog.openFor("record", configPage.cfg_recordCommand, configPage.cfg_recordLabel);
                        return;
                    }
                    configPage.cfg_recordCommand = picked.cmd;
                    configPage.cfg_recordLabel = picked.label;
                });
            }
        }

        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: configPage.t("cfg.sectionLayout")
        }

        QQC2.Button {
            Kirigami.FormData.label: configPage.t("cfg.resetGridLabel")
            text: configPage.t("cfg.resetGridBtn")
            icon.name: "edit-undo"
            enabled: configPage.cfg_rowsLayout !== configPage.defaultRowsJson
            onClicked: configPage.cfg_rowsLayout = configPage.defaultRowsJson
        }
    }

    // Native "Other..." / "Outro..." Application Picker Dialog (KDE Default Applications style)
    QQC2.Dialog {
        id: appPickerDialog

        property string targetKind: "screenshot"
        property string selectedLabel: ""
        property string selectedCmd: ""
        property string searchQuery: ""

        readonly property var filteredApps: {
            const q = searchQuery.trim().toLowerCase();
            const src = configPage.allInstalledApps || [];
            if (!q) {
                return src;
            }
            const res = [];
            for (let i = 0; i < src.length; ++i) {
                const app = src[i];
                const hay = ((app.label || "") + " " + (app.comment || "") + " " + (app.cmd || "")).toLowerCase();
                if (hay.indexOf(q) >= 0) {
                    res.push(app);
                }
            }
            return res;
        }

        function openFor(kind: string, currentCmd: string, currentLabel: string) {
            targetKind = kind;
            selectedCmd = (currentCmd || "").trim();
            selectedLabel = (currentLabel || "").trim();
            searchQuery = "";
            searchField.text = "";
            customCmdField.text = selectedCmd;
            open();
            searchField.forceActiveFocus();
        }

        function commitSelection() {
            const finalCmd = customCmdField.text.trim();
            if (!finalCmd) {
                return;
            }
            const matched = configPage.findAppByCmd(finalCmd);
            const finalLabel = matched
                ? matched.label
                : ((selectedCmd === finalCmd && selectedLabel.length > 0)
                    ? selectedLabel
                    : configPage.fallbackLabelForCmd(finalCmd));

            if (targetKind === "screenshot") {
                configPage.cfg_screenshotCommand = finalCmd;
                configPage.cfg_screenshotLabel = finalLabel;
            } else {
                configPage.cfg_recordCommand = finalCmd;
                configPage.cfg_recordLabel = finalLabel;
            }
            close();
        }

        parent: QQC2.Overlay.overlay
        anchors.centerIn: parent
        modal: true
        width: Math.min(460, Math.max(320, (parent ? parent.width : 480) - 32))
        height: Math.min(470, Math.max(340, (parent ? parent.height : 500) - 32))
        title: targetKind === "screenshot"
            ? configPage.t("cfg.pickScreenshotTitle")
            : configPage.t("cfg.pickRecordTitle")
        standardButtons: QQC2.Dialog.Ok | QQC2.Dialog.Cancel

        onAccepted: commitSelection()

        Component.onCompleted: {
            const okBtn = standardButton(QQC2.Dialog.Ok);
            if (okBtn) {
                okBtn.text = Qt.binding(function() {
                    return configPage.t("common.ok");
                });
                okBtn.enabled = Qt.binding(function() {
                    return customCmdField.text.trim().length > 0;
                });
            }
            const cancelBtn = standardButton(QQC2.Dialog.Cancel);
            if (cancelBtn) {
                cancelBtn.text = Qt.binding(function() {
                    return configPage.t("common.cancel");
                });
            }
        }

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing

            Kirigami.SearchField {
                id: searchField
                Layout.fillWidth: true
                placeholderText: configPage.t("cfg.searchAppsPlaceholder")
                onTextChanged: appPickerDialog.searchQuery = text
            }

            QQC2.Frame {
                Layout.fillWidth: true
                Layout.fillHeight: true
                padding: 2

                QQC2.ScrollView {
                    anchors.fill: parent
                    clip: true

                    ListView {
                        id: appsListView
                        model: appPickerDialog.filteredApps
                        clip: true

                        delegate: QQC2.ItemDelegate {
                            id: appRow
                            required property var modelData
                            required property int index

                            width: appsListView.width
                            highlighted: customCmdField.text.trim() === modelData.cmd

                            contentItem: RowLayout {
                                spacing: Kirigami.Units.smallSpacing * 1.5

                                Kirigami.Icon {
                                    Layout.preferredWidth: 24
                                    Layout.preferredHeight: 24
                                    source: appRow.modelData.icon
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: appRow.modelData.label
                                        elide: Text.ElideRight
                                        font.weight: appRow.highlighted ? Font.DemiBold : Font.Normal
                                    }

                                    QQC2.Label {
                                        visible: (appRow.modelData.comment || "").length > 0
                                        Layout.fillWidth: true
                                        text: appRow.modelData.comment
                                        elide: Text.ElideRight
                                        opacity: 0.72
                                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                                    }
                                }
                            }

                            onClicked: {
                                appPickerDialog.selectedCmd = modelData.cmd;
                                appPickerDialog.selectedLabel = modelData.label;
                                customCmdField.text = modelData.cmd;
                            }

                            onDoubleClicked: {
                                appPickerDialog.selectedCmd = modelData.cmd;
                                appPickerDialog.selectedLabel = modelData.label;
                                customCmdField.text = modelData.cmd;
                                appPickerDialog.commitSelection();
                            }
                        }

                        Kirigami.PlaceholderMessage {
                            anchors.centerIn: parent
                            width: parent.width - Kirigami.Units.largeSpacing * 2
                            visible: appsListView.count === 0
                            text: configPage.loadingApps
                                ? configPage.t("cfg.loadingApps")
                                : configPage.t("cfg.noAppsFound")
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                QQC2.Label {
                    text: configPage.t("cfg.customCmdLabel")
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                    opacity: 0.85
                }

                QQC2.TextField {
                    id: customCmdField
                    Layout.fillWidth: true
                    placeholderText: appPickerDialog.targetKind === "screenshot"
                        ? configPage.t("cfg.customShotPlaceholder")
                        : configPage.t("cfg.customRecordPlaceholder")
                    onAccepted: appPickerDialog.commitSelection()
                }
            }
        }
    }
}
