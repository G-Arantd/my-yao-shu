.pragma library

const STRINGS = {
    en: {
        configGeneral: "General",
        languageLabel: "Language:",
        languageAuto: "Automatic (System)",
        showDesktop: "Show Desktop",
        restoreWindows: "Restore windows",
        clickToToggle: "Click to toggle"
    },
    pt_BR: {
        configGeneral: "Geral",
        languageLabel: "Idioma:",
        languageAuto: "Automático (Sistema)",
        showDesktop: "Mostrar Área de Trabalho",
        restoreWindows: "Restaurar janelas",
        clickToToggle: "Clique para alternar"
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
