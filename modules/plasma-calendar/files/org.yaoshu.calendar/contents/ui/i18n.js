.pragma library

const STRINGS = {
    en: {
        plasmoidTitle: "YaoShu Calendar",
        configGeneral: "General",
        languageLabel: "Language:",
        languageAuto: "Automatic (System)",
        dateShortFormat: "{month}/{day}/{year}",
        fullDateFormat: "{weekday}, {month} {day}",
        monthYearTitle: "{month} {year}"
    },
    pt_BR: {
        plasmoidTitle: "Calendário YaoShu",
        configGeneral: "Geral",
        languageLabel: "Idioma:",
        languageAuto: "Automático (Sistema)",
        dateShortFormat: "{day}/{month}/{year}",
        fullDateFormat: "{weekday}, {day} de {month}",
        monthYearTitle: "{month} de {year}"
    }
};

const LISTS = {
    en: {
        weekdaysFull: [
            "Sunday", "Monday", "Tuesday", "Wednesday",
            "Thursday", "Friday", "Saturday"
        ],
        weekdaysShort: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"],
        monthsTitle: [
            "January", "February", "March", "April", "May", "June",
            "July", "August", "September", "October", "November", "December"
        ],
        monthsLower: [
            "January", "February", "March", "April", "May", "June",
            "July", "August", "September", "October", "November", "December"
        ],
        monthsShort: [
            "Jan", "Feb", "Mar", "Apr", "May", "Jun",
            "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
        ]
    },
    pt_BR: {
        weekdaysFull: [
            "Domingo", "Segunda-feira", "Terça-feira", "Quarta-feira",
            "Quinta-feira", "Sexta-feira", "Sábado"
        ],
        weekdaysShort: ["Seg", "Ter", "Qua", "Qui", "Sex", "Sáb", "Dom"],
        monthsTitle: [
            "Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho",
            "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro"
        ],
        monthsLower: [
            "janeiro", "fevereiro", "março", "abril", "maio", "junho",
            "julho", "agosto", "setembro", "outubro", "novembro", "dezembro"
        ],
        monthsShort: [
            "Jan", "Fev", "Mar", "Abr", "Mai", "Jun",
            "Jul", "Ago", "Set", "Out", "Nov", "Dez"
        ]
    }
};

function resolveLang(pref, systemLocaleName) {
    const p = String(pref || "auto").trim();
    if (p === "en" || p === "pt_BR") {
        return p;
    }
    const sys = String(systemLocaleName || "").toLowerCase();
    return sys.indexOf("pt") === 0 ? "pt_BR" : "en";
}

function tr(lang, key, params) {
    const dict = STRINGS[lang] || STRINGS.en;
    let text = (dict && Object.prototype.hasOwnProperty.call(dict, key))
        ? dict[key]
        : (Object.prototype.hasOwnProperty.call(STRINGS.en, key) ? STRINGS.en[key] : key);
    if (params) {
        for (const k in params) {
            if (Object.prototype.hasOwnProperty.call(params, k)) {
                text = text.split("{" + k + "}").join(String(params[k]));
            }
        }
    }
    return text;
}

function getList(lang, key) {
    const dict = LISTS[lang] || LISTS.en;
    if (dict && Object.prototype.hasOwnProperty.call(dict, key)) {
        return dict[key];
    }
    return Object.prototype.hasOwnProperty.call(LISTS.en, key) ? LISTS.en[key] : [];
}
