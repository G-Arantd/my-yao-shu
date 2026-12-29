import QtQuick
import org.kde.plasma.configuration
import "i18n.js" as I18n

ConfigModel {
    ConfigCategory {
        name: I18n.tr(I18n.resolveLang(plasmoid.configuration.language, Qt.locale().name), "config.general")
        icon: "preferences-desktop-notification"
        source: "ConfigGeneral.qml"
    }
}
