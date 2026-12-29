import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.kwindowsystem as KWindowSystem
import "i18n.js" as I18n
import "ThemeTokens.js" as ThemeTokens

PlasmoidItem {
    id: root

    readonly property string lang: I18n.resolveLang(Plasmoid.configuration.language, Qt.locale().name)
    readonly property var activeLocale: Qt.locale(lang === "pt_BR" ? "pt_BR" : "en_US")
    function t(key, params) { return I18n.tr(lang, key, params); }

    readonly property string activeThemeId: ThemeTokens.detectThemeId(Kirigami.Theme.backgroundColor, Kirigami.Theme.highlightColor)
    readonly property var themePalette: ThemeTokens.getPalette(activeThemeId)
    readonly property color colorAccent: root.themePalette.accent
    readonly property color colorAccentHover: root.themePalette.accentHover
    readonly property color colorTextSecondary: root.themePalette.textSecondary

    readonly property bool isShowingDesktop: KWindowSystem.KWindowSystem.showingDesktop

    preferredRepresentation: fullRepresentation
    Plasmoid.title: root.t("showDesktop")
    toolTipMainText: root.isShowingDesktop ? root.t("restoreWindows") : root.t("showDesktop")
    toolTipSubText: root.t("clickToToggle")

    fullRepresentation: Item {
        id: peekRoot

        readonly property bool verticalPanel: Plasmoid.formFactor === PlasmaCore.Types.Vertical

        implicitWidth: verticalPanel ? 32 : 12
        implicitHeight: verticalPanel ? 12 : 32

        Layout.minimumWidth: verticalPanel ? 0 : 12
        Layout.preferredWidth: verticalPanel ? -1 : 12
        Layout.maximumWidth: verticalPanel ? Number.POSITIVE_INFINITY : 12
        Layout.minimumHeight: verticalPanel ? 12 : 0
        Layout.preferredHeight: verticalPanel ? 12 : -1
        Layout.maximumHeight: verticalPanel ? 12 : Number.POSITIVE_INFINITY
        Layout.fillHeight: !verticalPanel
        Layout.fillWidth: verticalPanel

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: peekRoot.verticalPanel ? 0 : 4
            anchors.bottomMargin: peekRoot.verticalPanel ? 0 : 4
            anchors.leftMargin: peekRoot.verticalPanel ? 4 : 1
            anchors.rightMargin: peekRoot.verticalPanel ? 4 : 1
            radius: 4
            color: mouseArea.containsMouse
                ? Qt.alpha(root.colorAccent, 0.24)
                : (root.isShowingDesktop ? Qt.alpha(root.colorAccent, 0.16) : "transparent")

            Behavior on color { ColorAnimation { duration: 130 } }

            Rectangle {
                anchors.centerIn: parent
                width: peekRoot.verticalPanel ? 18 : 2
                height: peekRoot.verticalPanel ? 2 : 18
                radius: 1
                color: mouseArea.containsMouse
                    ? root.colorAccentHover
                    : (root.isShowingDesktop ? root.colorAccent : Qt.alpha(root.colorTextSecondary, 0.60))

                Behavior on color { ColorAnimation { duration: 130 } }
            }
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: KWindowSystem.KWindowSystem.showingDesktop = !KWindowSystem.KWindowSystem.showingDesktop
        }
    }
}
