import QtQuick
import QtQuick.Layouts
import QtQuick.Window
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

    hideOnWindowDeactivate: true
    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar ? fullRepresentation : compactRepresentation
    Plasmoid.title: root.t("plasmoidTitle")
    toolTipMainText: root.fullDateText
    toolTipSubText: root.timeText

    readonly property string activeThemeId: ThemeTokens.detectThemeId(Kirigami.Theme.backgroundColor, Kirigami.Theme.highlightColor)
    readonly property var themePalette: ThemeTokens.getPalette(activeThemeId)

    // Paleta reativa my-yao-shu (Poison / Herb / Jade)
    readonly property color colorAccent: root.themePalette.accent
    readonly property color colorAccentHover: root.themePalette.accentHover
    readonly property color colorAccentSoft: Qt.alpha(root.colorAccent, root.themePalette.isLight ? 0.22 : 0.24)
    readonly property color colorAccentBorderBase: root.themePalette.accentBorder
    readonly property color colorAccentBorder: Qt.alpha(root.colorAccentBorderBase, 0.55)
    readonly property color colorTextPrimary: root.themePalette.textPrimary
    readonly property color colorTextSecondary: root.themePalette.textSecondary
    readonly property color colorTextMuted: root.themePalette.textMuted
    readonly property color colorTextOnAccent: root.themePalette.textOnAccent
    readonly property color colorTileBase: root.themePalette.tile
    readonly property color colorTileBg: Qt.alpha(root.colorTileBase, root.themePalette.isLight ? 0.08 : 0.10)
    readonly property color colorTileHover: Qt.alpha(root.colorTileBase, root.themePalette.isLight ? 0.16 : 0.18)
    readonly property color colorBorderBase: root.themePalette.border
    readonly property color colorDivider: Qt.alpha(root.colorBorderBase, root.themePalette.isLight ? 0.20 : 0.18)

    readonly property var weekdaysFull: I18n.getList(root.lang, "weekdaysFull")
    readonly property var weekdaysShort: I18n.getList(root.lang, "weekdaysShort")
    readonly property var monthsTitle: I18n.getList(root.lang, "monthsTitle")
    readonly property var monthsLower: I18n.getList(root.lang, "monthsLower")
    readonly property var monthsShort: I18n.getList(root.lang, "monthsShort")

    // Estado do relógio (atualizado somente na virada do minuto)
    property date currentDate: new Date()
    property int todayYear: currentDate.getFullYear()
    property int todayMonth: currentDate.getMonth()
    property int todayDay: currentDate.getDate()
    property string timeText: root.formatTime(root.currentDate)
    property string dateShortText: root.formatDateShort(root.currentDate, root.lang)
    property string fullDateText: root.formatFullDate(root.currentDate, root.lang)

    // Estado do calendário popup ("days" | "years" | "months")
    property string viewMode: "days"
    property int viewYear: currentDate.getFullYear()
    property int viewMonth: currentDate.getMonth()
    property int yearPageStart: Math.floor(currentDate.getFullYear() / 10) * 10
    property string selectedKey: root.makeDateKey(root.todayYear, root.todayMonth, root.todayDay)
    property var dayCells: []

    readonly property string navTitleText: {
        if (root.viewMode === "years") {
            return root.yearPageStart + " – " + (root.yearPageStart + 11)
        }
        if (root.viewMode === "months") {
            return String(root.viewYear)
        }
        return root.t("monthYearTitle", {
            month: root.monthsTitle[root.viewMonth],
            year: root.viewYear
        })
    }

    function pad2(n: int): string {
        return n < 10 ? ("0" + n) : String(n)
    }

    function makeDateKey(y: int, m: int, d: int): string {
        return y + "-" + m + "-" + d
    }

    function formatTime(dt: date): string {
        return root.pad2(dt.getHours()) + ":" + root.pad2(dt.getMinutes())
    }

    function formatDateShort(dt: date, langCode: string): string {
        return I18n.tr(langCode, "dateShortFormat", {
            day: root.pad2(dt.getDate()),
            month: root.pad2(dt.getMonth() + 1),
            year: dt.getFullYear()
        })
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

    function rebuildDayCells() {
        const y = root.viewYear
        const m = root.viewMonth
        const firstDay = new Date(y, m, 1)
        const startOffset = (firstDay.getDay() + 6) % 7
        const daysInMonth = new Date(y, m + 1, 0).getDate()
        const prevMonthDays = new Date(y, m, 0).getDate()

        const cells = []
        for (let i = 0; i < 42; i++) {
            let dayNum = 1
            let cellYear = y
            let cellMonth = m
            let isOther = false

            if (i < startOffset) {
                dayNum = prevMonthDays - startOffset + 1 + i
                cellMonth = m === 0 ? 11 : m - 1
                cellYear = m === 0 ? y - 1 : y
                isOther = true
            } else if (i >= startOffset + daysInMonth) {
                dayNum = i - (startOffset + daysInMonth) + 1
                cellMonth = m === 11 ? 0 : m + 1
                cellYear = m === 11 ? y + 1 : y
                isOther = true
            } else {
                dayNum = i - startOffset + 1
            }

            cells.push({
                dayNum: dayNum,
                cellYear: cellYear,
                cellMonth: cellMonth,
                isOtherMonth: isOther,
                isToday: (cellYear === root.todayYear && cellMonth === root.todayMonth && dayNum === root.todayDay),
                dateKey: root.makeDateKey(cellYear, cellMonth, dayNum)
            })
        }
        root.dayCells = cells
    }

    function syncClock() {
        const now = new Date()
        const prevDayKey = root.makeDateKey(root.todayYear, root.todayMonth, root.todayDay)
        root.currentDate = now
        const newDayKey = root.makeDateKey(now.getFullYear(), now.getMonth(), now.getDate())
        if (newDayKey !== prevDayKey) {
            root.rebuildDayCells()
        }

        let msUntilNextMinute = (60 - now.getSeconds()) * 1000 - now.getMilliseconds() + 50
        if (msUntilNextMinute < 100) {
            msUntilNextMinute = 1000
        }
        minuteTimer.interval = msUntilNextMinute
        minuteTimer.restart()
    }

    function goToToday() {
        root.viewYear = root.todayYear
        root.viewMonth = root.todayMonth
        root.yearPageStart = Math.floor(root.todayYear / 10) * 10
        root.selectedKey = root.makeDateKey(root.todayYear, root.todayMonth, root.todayDay)
        root.viewMode = "days"
        root.rebuildDayCells()
    }

    function stepPrevious() {
        if (root.viewMode === "years") {
            root.yearPageStart -= 12
        } else if (root.viewMode === "months") {
            root.viewYear -= 1
        } else {
            if (root.viewMonth === 0) {
                root.viewMonth = 11
                root.viewYear -= 1
            } else {
                root.viewMonth -= 1
            }
            root.rebuildDayCells()
        }
    }

    function stepNext() {
        if (root.viewMode === "years") {
            root.yearPageStart += 12
        } else if (root.viewMode === "months") {
            root.viewYear += 1
        } else {
            if (root.viewMonth === 11) {
                root.viewMonth = 0
                root.viewYear += 1
            } else {
                root.viewMonth += 1
            }
            root.rebuildDayCells()
        }
    }

    function activateNavTitle() {
        if (root.viewMode === "days" || root.viewMode === "months") {
            root.yearPageStart = Math.floor(root.viewYear / 10) * 10
            root.viewMode = "years"
        } else {
            root.viewMode = "days"
        }
    }

    Timer {
        id: minuteTimer
        repeat: false
        running: false
        onTriggered: root.syncClock()
    }

    Component.onCompleted: {
        root.syncClock()
        root.rebuildDayCells()
    }

    onExpandedChanged: {
        if (root.expanded) {
            root.syncClock()
            root.goToToday()
        }
    }

    // =========================================================================
    // 1. REPRESENTAÇÃO COMPACTA (BARRA DE TAREFAS)
    // =========================================================================
    compactRepresentation: Item {
        id: compactRoot

        Layout.minimumWidth: compactColumn.implicitWidth + 18
        Layout.preferredWidth: compactColumn.implicitWidth + 18
        Layout.fillHeight: true

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 1
            anchors.bottomMargin: 1
            anchors.leftMargin: 2
            anchors.rightMargin: 2
            radius: 8
            color: root.expanded
                ? root.colorAccentSoft
                : (compactMouse.containsMouse ? root.colorTileHover : "transparent")
            border.width: (root.expanded || compactMouse.containsMouse) ? 1 : 0
            border.color: root.expanded ? root.colorAccentBorder : root.colorDivider

            Behavior on color {
                ColorAnimation { duration: 140 }
            }

            Column {
                id: compactColumn
                anchors.centerIn: parent
                spacing: 0

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.timeText
                    color: root.colorTextPrimary
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    lineHeight: 0.95
                    renderType: Text.NativeRendering
                    horizontalAlignment: Text.AlignHCenter
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.dateShortText
                    color: root.colorTextSecondary
                    font.pixelSize: 10
                    font.weight: Font.Normal
                    lineHeight: 0.95
                    renderType: Text.NativeRendering
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        MouseArea {
            id: compactMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    // =========================================================================
    // 2. REPRESENTAÇÃO COMPLETA (POPUP CALENDÁRIO ESTILO WIN11 GLASS)
    // =========================================================================
    fullRepresentation: Item {
        id: fullRoot

        readonly property int popupWidth: 332

        Layout.minimumWidth: fullRoot.popupWidth
        Layout.preferredWidth: fullRoot.popupWidth
        Layout.maximumWidth: fullRoot.popupWidth
        Layout.minimumHeight: mainColumn.implicitHeight
        Layout.preferredHeight: mainColumn.implicitHeight
        Layout.maximumHeight: mainColumn.implicitHeight

        implicitWidth: fullRoot.popupWidth
        implicitHeight: mainColumn.implicitHeight

        function applyFloatingPopup() {
            const win = fullRoot.Window.window as PlasmaCore.PopupPlasmaWindow
            if (!win) {
                return
            }
            win.floating = true
            win.margin = 8
            win.removeBorderStrategy = PlasmaCore.PopupPlasmaWindow.Never
        }

        Component.onCompleted: fullRoot.applyFloatingPopup()
        Window.onWindowChanged: fullRoot.applyFloatingPopup()

        Connections {
            target: fullRoot.Window.window
            ignoreUnknownSignals: true
            function onVisibleChanged() {
                fullRoot.applyFloatingPopup()
            }
        }

        ColumnLayout {
            id: mainColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 0

            // -----------------------------------------------------------------
            // A. Cabeçalho Superior (Data completa em pt-BR -> voltar para hoje)
            // -----------------------------------------------------------------
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 46

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    anchors.topMargin: 6
                    anchors.bottomMargin: 6
                    radius: 8
                    color: headerDateMouse.containsMouse ? root.colorTileBg : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: 140 }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        text: root.fullDateText
                        color: headerDateMouse.containsMouse
                            ? (root.themePalette.isLight ? root.colorAccent : root.colorAccentHover)
                            : root.colorTextPrimary
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                        renderType: Text.NativeRendering

                        Behavior on color {
                            ColorAnimation { duration: 140 }
                        }
                    }

                    MouseArea {
                        id: headerDateMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.goToToday()
                    }
                }
            }

            // Divisória sutil
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: root.colorDivider
            }

            // -----------------------------------------------------------------
            // B. Corpo do Calendário (Navegação + 3 Modos de Grade)
            // -----------------------------------------------------------------
            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.topMargin: 12
                Layout.bottomMargin: 14
                spacing: 10

                // Barra de Navegação: [Dezembro de 2026]   [▲] [▼]
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        id: navTitleBtn
                        Layout.preferredWidth: navTitleLabel.implicitWidth + 16
                        Layout.preferredHeight: 30
                        radius: 8
                        color: navTitleMouse.containsMouse ? root.colorTileHover : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: 140 }
                        }

                        Text {
                            id: navTitleLabel
                            anchors.centerIn: parent
                            text: root.navTitleText
                            color: navTitleMouse.containsMouse
                                ? (root.themePalette.isLight ? root.colorAccent : root.colorAccentHover)
                                : root.colorTextPrimary
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            id: navTitleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.activateNavTitle()
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Botão Anterior (▲)
                    Rectangle {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        radius: 8
                        color: prevBtnMouse.containsMouse ? root.colorTileHover : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: 120 }
                        }

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 15
                            height: 15
                            source: "go-up-symbolic"
                            isMask: true
                            color: root.colorTextPrimary
                        }

                        MouseArea {
                            id: prevBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.stepPrevious()
                        }
                    }

                    // Botão Próximo (▼)
                    Rectangle {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        radius: 8
                        color: nextBtnMouse.containsMouse ? root.colorTileHover : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: 120 }
                        }

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 15
                            height: 15
                            source: "go-down-symbolic"
                            isMask: true
                            color: root.colorTextPrimary
                        }

                        MouseArea {
                            id: nextBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.stepNext()
                        }
                    }
                }

                // Área da Grade (com suporte a scroll do mouse)
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 274

                    WheelHandler {
                        onWheel: function(event) {
                            if (event.angleDelta.y > 0) {
                                root.stepPrevious()
                            } else if (event.angleDelta.y < 0) {
                                root.stepNext()
                            }
                        }
                    }

                    // ---------------------------------------------------------
                    // MODO 1: "days" (Cabeçalho Seg..Dom + Grade 7x6 = 42 dias)
                    // ---------------------------------------------------------
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 6
                        visible: root.viewMode === "days"

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 7
                            columnSpacing: 0
                            rowSpacing: 0

                            Repeater {
                                model: root.weekdaysShort

                                delegate: Text {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 22
                                    text: modelData
                                    color: root.colorTextSecondary
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    renderType: Text.NativeRendering
                                }
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            columns: 7
                            columnSpacing: 2
                            rowSpacing: 2

                            Repeater {
                                model: root.dayCells

                                delegate: Item {
                                    id: dayCellWrapper
                                    required property var modelData

                                    readonly property bool isToday: Boolean(dayCellWrapper.modelData.isToday)
                                    readonly property bool isOtherMonth: Boolean(dayCellWrapper.modelData.isOtherMonth)
                                    readonly property bool isSelected: dayCellWrapper.modelData.dateKey === root.selectedKey

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 36
                                        height: 36
                                        radius: 18
                                        color: {
                                            if (dayCellWrapper.isToday) {
                                                return dayMouse.containsMouse ? root.colorAccentHover : root.colorAccent
                                            }
                                            if (dayCellWrapper.isSelected) {
                                                return dayMouse.containsMouse ? root.colorTileHover : root.colorAccentSoft
                                            }
                                            return dayMouse.containsMouse ? root.colorTileHover : "transparent"
                                        }
                                        border.width: (!dayCellWrapper.isToday && dayCellWrapper.isSelected) ? 1 : 0
                                        border.color: root.colorAccent

                                        Behavior on color {
                                            ColorAnimation { duration: 120 }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: String(dayCellWrapper.modelData.dayNum)
                                            color: dayCellWrapper.isToday
                                                ? root.colorTextOnAccent
                                                : (dayCellWrapper.isOtherMonth ? root.colorTextMuted : root.colorTextPrimary)
                                            opacity: dayCellWrapper.isToday ? 1.0 : (dayCellWrapper.isOtherMonth ? 0.55 : 1.0)
                                            font.pixelSize: 13
                                            font.weight: dayCellWrapper.isToday ? Font.Bold : Font.Normal
                                            renderType: Text.NativeRendering
                                        }

                                        MouseArea {
                                            id: dayMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                const cell = dayCellWrapper.modelData
                                                root.selectedKey = cell.dateKey
                                                if (cell.cellYear !== root.viewYear || cell.cellMonth !== root.viewMonth) {
                                                    root.viewYear = cell.cellYear
                                                    root.viewMonth = cell.cellMonth
                                                    root.rebuildDayCells()
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ---------------------------------------------------------
                    // MODO 2: "years" (Grade 4x3 = 12 anos)
                    // ---------------------------------------------------------
                    GridLayout {
                        anchors.fill: parent
                        anchors.topMargin: 12
                        anchors.bottomMargin: 12
                        columns: 4
                        columnSpacing: 8
                        rowSpacing: 10
                        visible: root.viewMode === "years"

                        Repeater {
                            model: 12

                            delegate: Rectangle {
                                id: yearTile
                                required property int index

                                readonly property int cellYear: root.yearPageStart + yearTile.index
                                readonly property bool isHighlighted: yearTile.cellYear === root.viewYear
                                readonly property bool isCurrentYear: yearTile.cellYear === root.todayYear

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 10
                                color: {
                                    if (yearTile.isHighlighted) {
                                        return yearMouse.containsMouse ? root.colorAccentHover : root.colorAccent
                                    }
                                    if (yearTile.isCurrentYear) {
                                        return yearMouse.containsMouse ? root.colorTileHover : root.colorAccentSoft
                                    }
                                    return yearMouse.containsMouse ? root.colorTileHover : root.colorTileBg
                                }
                                border.width: (yearMouse.containsMouse || (yearTile.isCurrentYear && !yearTile.isHighlighted)) ? 1 : 0
                                border.color: root.colorAccentBorder

                                Behavior on color {
                                    ColorAnimation { duration: 120 }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: String(yearTile.cellYear)
                                    color: yearTile.isHighlighted ? root.colorTextOnAccent : root.colorTextPrimary
                                    font.pixelSize: 13
                                    font.weight: (yearTile.isHighlighted || yearTile.isCurrentYear) ? Font.DemiBold : Font.Medium
                                    renderType: Text.NativeRendering
                                }

                                MouseArea {
                                    id: yearMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.viewYear = yearTile.cellYear
                                        root.viewMode = "months"
                                    }
                                }
                            }
                        }
                    }

                    // ---------------------------------------------------------
                    // MODO 3: "months" (Grade 4x3 = 12 meses pt-BR abreviados)
                    // ---------------------------------------------------------
                    GridLayout {
                        anchors.fill: parent
                        anchors.topMargin: 12
                        anchors.bottomMargin: 12
                        columns: 4
                        columnSpacing: 8
                        rowSpacing: 10
                        visible: root.viewMode === "months"

                        Repeater {
                            model: root.monthsShort

                            delegate: Rectangle {
                                id: monthTile
                                required property int index
                                required property string modelData

                                readonly property bool isCurrentMonth: (monthTile.index === root.todayMonth && root.viewYear === root.todayYear)
                                readonly property bool isSelectedMonth: (monthTile.index === root.viewMonth)

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 10
                                color: {
                                    if (monthTile.isCurrentMonth) {
                                        return monthMouse.containsMouse ? root.colorAccentHover : root.colorAccent
                                    }
                                    if (monthTile.isSelectedMonth) {
                                        return monthMouse.containsMouse ? root.colorTileHover : root.colorAccentSoft
                                    }
                                    return monthMouse.containsMouse ? root.colorTileHover : root.colorTileBg
                                }
                                border.width: (monthMouse.containsMouse || (monthTile.isSelectedMonth && !monthTile.isCurrentMonth)) ? 1 : 0
                                border.color: root.colorAccentBorder

                                Behavior on color {
                                    ColorAnimation { duration: 120 }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: monthTile.modelData
                                    color: monthTile.isCurrentMonth ? root.colorTextOnAccent : root.colorTextPrimary
                                    font.pixelSize: 13
                                    font.weight: (monthTile.isCurrentMonth || monthTile.isSelectedMonth) ? Font.DemiBold : Font.Medium
                                    renderType: Text.NativeRendering
                                }

                                MouseArea {
                                    id: monthMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.viewMonth = monthTile.index
                                        root.viewMode = "days"
                                        root.rebuildDayCells()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
