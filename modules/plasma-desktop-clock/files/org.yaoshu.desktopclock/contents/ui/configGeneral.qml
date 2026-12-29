import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "i18n.js" as I18n

KCM.SimpleKCM {
    id: configPage

    property string cfg_language: "auto"
    property alias cfg_timeFontSize: timeSizeSpin.value
    property alias cfg_dateFontSize: dateSizeSpin.value
    property int cfg_fontWeight: 700
    property string cfg_alignment: "right"
    property string cfg_fontFamily: ""

    readonly property string lang: I18n.resolveLang(configPage.cfg_language, Qt.locale().name)
    readonly property var languageCodes: ["auto", "pt_BR", "en"]
    readonly property var weightCodes: [300, 400, 500, 600, 700]
    readonly property var alignmentCodes: ["left", "center", "right"]

    function t(key, params) { return I18n.tr(configPage.lang, key, params); }

    function languageLabel(code: string): string {
        if (code === "pt_BR") return "Português (Brasil)";
        if (code === "en") return "English";
        return configPage.t("languageAuto");
    }

    function weightLabel(w: int): string {
        switch (w) {
            case 300: return configPage.t("weightLight");
            case 400: return configPage.t("weightNormal");
            case 500: return configPage.t("weightMedium");
            case 700: return configPage.t("weightBold");
            default: return configPage.t("weightSemiBold");
        }
    }

    function alignmentLabel(a: string): string {
        if (a === "left") return configPage.t("alignLeft");
        if (a === "center") return configPage.t("alignCenter");
        return configPage.t("alignRight");
    }

    function indexForLanguage(code: string): int {
        const idx = configPage.languageCodes.indexOf(code);
        return idx >= 0 ? idx : 0;
    }

    function indexForWeight(w: int): int {
        const idx = configPage.weightCodes.indexOf(w);
        return idx >= 0 ? idx : 3;
    }

    function indexForAlignment(a: string): int {
        const idx = configPage.alignmentCodes.indexOf(a);
        return idx >= 0 ? idx : 2;
    }

    onCfg_languageChanged: {
        languageCombo.currentIndex = configPage.indexForLanguage(configPage.cfg_language);
    }

    onCfg_fontWeightChanged: {
        weightCombo.currentIndex = configPage.indexForWeight(configPage.cfg_fontWeight);
    }

    onCfg_alignmentChanged: {
        alignCombo.currentIndex = configPage.indexForAlignment(configPage.cfg_alignment);
    }

    Dialogs.FontDialog {
        id: fontDialog
        title: configPage.t("fontDialogTitle")
        onAccepted: {
            configPage.cfg_fontFamily = selectedFont.family;
        }
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: languageCombo
            Kirigami.FormData.label: configPage.t("languageLabel")
            Layout.minimumWidth: 220
            model: configPage.languageCodes
            displayText: configPage.languageLabel(configPage.cfg_language)
            Kirigami.StyleHints.iconName: "preferences-desktop-locale"

            delegate: QQC2.MenuItem {
                required property var modelData
                required property int index

                width: ListView.view ? ListView.view.width : implicitWidth
                text: configPage.languageLabel(String(modelData))
                highlighted: languageCombo.highlightedIndex === index
            }

            Component.onCompleted: currentIndex = configPage.indexForLanguage(configPage.cfg_language)
            onActivated: function(idx) {
                if (idx >= 0 && idx < configPage.languageCodes.length) {
                    const nextLang = configPage.languageCodes[idx];
                    Qt.callLater(function() {
                        configPage.cfg_language = nextLang;
                    });
                }
            }
        }

        QQC2.SpinBox {
            id: timeSizeSpin
            Kirigami.FormData.label: configPage.t("timeFontSizeLabel")
            from: 24
            to: 260
            stepSize: 2
            editable: true
        }

        QQC2.SpinBox {
            id: dateSizeSpin
            Kirigami.FormData.label: configPage.t("dateFontSizeLabel")
            from: 10
            to: 72
            stepSize: 1
            editable: true
        }

        QQC2.ComboBox {
            id: weightCombo
            Kirigami.FormData.label: configPage.t("fontWeightLabel")
            Layout.minimumWidth: 220
            model: configPage.weightCodes
            displayText: configPage.weightLabel(configPage.cfg_fontWeight)

            delegate: QQC2.MenuItem {
                required property var modelData
                required property int index

                width: ListView.view ? ListView.view.width : implicitWidth
                text: configPage.weightLabel(Number(modelData))
                highlighted: weightCombo.highlightedIndex === index
            }

            Component.onCompleted: currentIndex = configPage.indexForWeight(configPage.cfg_fontWeight)
            onActivated: function(idx) {
                if (idx >= 0 && idx < configPage.weightCodes.length) {
                    const nextWeight = configPage.weightCodes[idx];
                    Qt.callLater(function() {
                        configPage.cfg_fontWeight = nextWeight;
                    });
                }
            }
        }

        QQC2.ComboBox {
            id: alignCombo
            Kirigami.FormData.label: configPage.t("alignmentLabel")
            Layout.minimumWidth: 220
            model: configPage.alignmentCodes
            displayText: configPage.alignmentLabel(configPage.cfg_alignment)

            delegate: QQC2.MenuItem {
                required property var modelData
                required property int index

                width: ListView.view ? ListView.view.width : implicitWidth
                text: configPage.alignmentLabel(String(modelData))
                highlighted: alignCombo.highlightedIndex === index
            }

            Component.onCompleted: currentIndex = configPage.indexForAlignment(configPage.cfg_alignment)
            onActivated: function(idx) {
                if (idx >= 0 && idx < configPage.alignmentCodes.length) {
                    const nextAlign = configPage.alignmentCodes[idx];
                    Qt.callLater(function() {
                        configPage.cfg_alignment = nextAlign;
                    });
                }
            }
        }

        RowLayout {
            Kirigami.FormData.label: configPage.t("fontFamilyLabel")
            spacing: 6

            QQC2.TextField {
                id: fontFamilyField
                Layout.minimumWidth: 180
                placeholderText: configPage.t("systemDefault")
                text: configPage.cfg_fontFamily
                onTextEdited: configPage.cfg_fontFamily = text.trim()
            }

            QQC2.Button {
                text: configPage.t("chooseFont")
                icon.name: "preferences-desktop-font"
                onClicked: fontDialog.open()
            }

            QQC2.Button {
                text: configPage.t("defaultButton")
                enabled: configPage.cfg_fontFamily.length > 0
                onClicked: configPage.cfg_fontFamily = ""
            }
        }
    }
}
