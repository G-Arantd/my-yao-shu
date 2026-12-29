import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "i18n.js" as I18n

KCM.SimpleKCM {
    id: configPage

    property string cfg_language: "auto"
    property alias cfg_hideWhenEmpty: hideWhenEmptyCheck.checked

    readonly property string lang: I18n.resolveLang(configPage.cfg_language, Qt.locale().name)
    readonly property var languageCodes: ["auto", "pt_BR", "en"]

    function t(key, params) {
        return I18n.tr(configPage.lang, key, params);
    }

    function languageLabel(code: string): string {
        if (code === "pt_BR") {
            return configPage.t("config.langPt");
        }
        if (code === "en") {
            return configPage.t("config.langEn");
        }
        return configPage.t("config.langAuto");
    }

    function indexForLanguage(code: string): int {
        const idx = configPage.languageCodes.indexOf(code);
        return idx >= 0 ? idx : 0;
    }

    onCfg_languageChanged: {
        languageCombo.currentIndex = configPage.indexForLanguage(configPage.cfg_language);
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: languageCombo
            Kirigami.FormData.label: configPage.t("config.language")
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

        QQC2.CheckBox {
            id: hideWhenEmptyCheck
            Kirigami.FormData.label: configPage.t("config.behavior")
            text: configPage.t("config.hideWhenEmpty")
        }
    }
}
