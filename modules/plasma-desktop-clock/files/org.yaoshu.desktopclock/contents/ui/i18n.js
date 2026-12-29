.pragma library

const STRINGS = {
    en: {
        plasmoidTitle: "YaoShu Desktop Clock",
        configAppearance: "Appearance",
        languageLabel: "Language:",
        languageAuto: "Automatic (System)",
        timeFontSizeLabel: "Time font size (px):",
        dateFontSizeLabel: "Date font size (px):",
        fontWeightLabel: "Font weight:",
        weightLight: "Light (300)",
        weightNormal: "Normal (400)",
        weightMedium: "Medium (500)",
        weightSemiBold: "Semi-bold (600)",
        weightBold: "Bold (700)",
        alignmentLabel: "Alignment:",
        alignLeft: "Left",
        alignCenter: "Center",
        alignRight: "Right",
        fontFamilyLabel: "Font family:",
        systemDefault: "System default",
        chooseFont: "Choose...",
        defaultButton: "Default",
        fontDialogTitle: "Choose clock font",
        fullDateFormat: "{weekday}, {month} {day}"
    },
    pt_BR: {
        plasmoidTitle: "Relógio Desktop YaoShu",
        configAppearance: "Aparência",
        languageLabel: "Idioma:",
        languageAuto: "Automático (Sistema)",
        timeFontSizeLabel: "Tamanho da hora (px):",
        dateFontSizeLabel: "Tamanho da data (px):",
        fontWeightLabel: "Peso da fonte:",
        weightLight: "Leve (300)",
        weightNormal: "Normal (400)",
        weightMedium: "Médio (500)",
        weightSemiBold: "Semi-negrito (600)",
        weightBold: "Negrito (700)",
        alignmentLabel: "Alinhamento:",
        alignLeft: "Esquerda",
        alignCenter: "Centro",
        alignRight: "Direita",
        fontFamilyLabel: "Família da fonte:",
        systemDefault: "Padrão do sistema",
        chooseFont: "Escolher...",
        defaultButton: "Padrão",
        fontDialogTitle: "Escolher fonte do relógio",
        fullDateFormat: "{weekday}, {day} de {month}"
    }
};

const LISTS = {
    en: {
        weekdaysFull: [
            "Sunday", "Monday", "Tuesday", "Wednesday",
            "Thursday", "Friday", "Saturday"
        ],
        monthsLower: [
            "January", "February", "March", "April", "May", "June",
            "July", "August", "September", "October", "November", "December"
        ]
    },
    pt_BR: {
        weekdaysFull: [
            "Domingo", "Segunda-feira", "Terça-feira", "Quarta-feira",
            "Quinta-feira", "Sexta-feira", "Sábado"
        ],
        monthsLower: [
            "janeiro", "fevereiro", "março", "abril", "maio", "junho",
            "julho", "agosto", "setembro", "outubro", "novembro", "dezembro"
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
