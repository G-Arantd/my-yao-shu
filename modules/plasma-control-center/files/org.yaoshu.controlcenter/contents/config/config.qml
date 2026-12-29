import QtQuick
import org.kde.plasma.configuration
import "../ui/i18n.js" as I18n

ConfigModel {
    ConfigCategory {
        name: I18n.tr(I18n.resolveLang("auto", Qt.locale().name), "cfg.categoryGeneral")
        icon: "configure"
        source: "configGeneral.qml"
    }
}
