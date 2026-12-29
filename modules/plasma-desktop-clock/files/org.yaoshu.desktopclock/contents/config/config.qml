import QtQuick
import org.kde.plasma.configuration
import org.kde.plasma.plasmoid
import "../ui/i18n.js" as I18n

ConfigModel {
    ConfigCategory {
        name: I18n.tr(
            I18n.resolveLang(Plasmoid.configuration ? Plasmoid.configuration.language : "auto", Qt.locale().name),
            "configAppearance"
        )
        icon: "preferences-desktop-font"
        source: "configGeneral.qml"
    }
}
