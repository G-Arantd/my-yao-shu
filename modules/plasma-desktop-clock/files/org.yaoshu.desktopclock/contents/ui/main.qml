import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "i18n.js" as I18n
import "ThemeTokens.js" as ThemeTokens

PlasmoidItem {
    id: root

    readonly property string lang: I18n.resolveLang(Plasmoid.configuration.language, Qt.locale().name)
    readonly property var activeLocale: Qt.locale(lang === "pt_BR" ? "pt_BR" : "en_US")
    function t(key, params) { return I18n.tr(lang, key, params); }

    readonly property string activeThemeId: ThemeTokens.detectThemeId(Kirigami.Theme.backgroundColor, Kirigami.Theme.highlightColor)
    readonly property var themePalette: ThemeTokens.getPalette(activeThemeId)

    // Transparente puro sobre o wallpaper
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.title: root.t("plasmoidTitle")
    preferredRepresentation: fullRepresentation

    readonly property var weekdaysFull: I18n.getList(root.lang, "weekdaysFull")
    readonly property var monthsLower: I18n.getList(root.lang, "monthsLower")

    // Preferências nativas via Plasmoid.configuration (contents/config/main.xml)
    readonly property int cfgTimeFontSize: Math.max(20, Number(Plasmoid.configuration.timeFontSize) || 116)
    readonly property int cfgDateFontSize: Math.max(10, Number(Plasmoid.configuration.dateFontSize) || 24)
    readonly property int cfgFontWeight: Number(Plasmoid.configuration.fontWeight) || Font.Bold
    readonly property int effectiveDateWeight: cfgFontWeight >= 700 ? Font.DemiBold : cfgFontWeight
    readonly property string cfgAlignment: String(Plasmoid.configuration.alignment || "right")
    readonly property string cfgFontFamily: String(Plasmoid.configuration.fontFamily || "")

    property date currentDate: new Date()
    property string timeText: root.formatTime(root.currentDate)
    property string fullDateText: root.formatFullDate(root.currentDate, root.lang)

    function pad2(n: int): string {
        return n < 10 ? ("0" + n) : String(n)
    }

    function formatTime(dt: date): string {
        return root.pad2(dt.getHours()) + ":" + root.pad2(dt.getMinutes())
    }

    function formatFullDate(dt: date, langCode: string): string {
        const weekdays = I18n.getList(langCode, "weekdaysFull")
        const months = I18n.getList(langCode, "monthsLower")
        return I18n.tr(langCode, "fullDateFormat", {
            weekday: weekdays[dt.getDay()],
            day: dt.getDate(),
            month: months[dt.getMonth()]
        })
    }

    function syncClock() {
        const now = new Date()
        root.currentDate = now

        let msUntilNextMinute = (60 - now.getSeconds()) * 1000 - now.getMilliseconds() + 50
        if (msUntilNextMinute < 100) {
            msUntilNextMinute = 1000
        }
        minuteTimer.interval = msUntilNextMinute
        minuteTimer.restart()
    }

    Timer {
        id: minuteTimer
        repeat: false
        running: false
        onTriggered: root.syncClock()
    }

    Component.onCompleted: {
        root.syncClock()
    }

    fullRepresentation: Item {
        id: desktopClockRoot

        readonly property int itemLayoutAlign: root.cfgAlignment === "left"
            ? Qt.AlignLeft
            : (root.cfgAlignment === "center" ? Qt.AlignHCenter : Qt.AlignRight)
        readonly property int textHAlign: root.cfgAlignment === "left"
            ? Text.AlignLeft
            : (root.cfgAlignment === "center" ? Text.AlignHCenter : Text.AlignRight)
        readonly property string effectiveFontFamily: root.cfgFontFamily.length > 0
            ? root.cfgFontFamily
            : Kirigami.Theme.defaultFont.family

        Layout.minimumWidth: clockColumn.implicitWidth + 36
        Layout.minimumHeight: clockColumn.implicitHeight + 36
        Layout.preferredWidth: Math.max(460, clockColumn.implicitWidth + 40)
        Layout.preferredHeight: Math.max(190, clockColumn.implicitHeight + 36)

        implicitWidth: Layout.preferredWidth
        implicitHeight: Layout.preferredHeight

        Item {
            id: clockContent
            x: root.cfgAlignment === "left"
                ? 0
                : (root.cfgAlignment === "center"
                    ? Math.round((parent.width - width) / 2)
                    : Math.max(0, parent.width - width))
            anchors.verticalCenter: parent.verticalCenter
            width: clockColumn.implicitWidth + 32
            height: clockColumn.implicitHeight + 32
            visible: false

            ColumnLayout {
                id: clockColumn
                anchors.centerIn: parent
                spacing: 2

                Text {
                    Layout.alignment: desktopClockRoot.itemLayoutAlign
                    text: root.timeText
                    color: root.themePalette.clockTime
                    font.family: desktopClockRoot.effectiveFontFamily
                    font.pixelSize: root.cfgTimeFontSize
                    font.weight: root.cfgFontWeight
                    font.letterSpacing: -2.0
                    horizontalAlignment: desktopClockRoot.textHAlign
                    renderType: Text.QtRendering
                }

                Text {
                    Layout.alignment: desktopClockRoot.itemLayoutAlign
                    text: root.fullDateText
                    color: root.themePalette.clockDate
                    font.family: desktopClockRoot.effectiveFontFamily
                    font.pixelSize: root.cfgDateFontSize
                    font.weight: root.effectiveDateWeight
                    font.letterSpacing: 0.3
                    horizontalAlignment: desktopClockRoot.textHAlign
                    renderType: Text.QtRendering
                }
            }
        }

        MultiEffect {
            anchors.fill: clockContent
            source: clockContent
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.34)
            shadowBlur: 0.38
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 3
            autoPaddingEnabled: false
        }
    }
}
