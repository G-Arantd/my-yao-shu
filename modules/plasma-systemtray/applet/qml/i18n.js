.pragma library

var STRINGS = {
    en: {
        "tray.title": "Background apps",
        "tray.empty": "No background apps",
        "tray.tooltipOne": "1 background app",
        "tray.tooltipMany": "{count} background apps",
        "config.general": "General",
        "config.language": "Language:",
        "config.langAuto": "Automatic (System)",
        "config.langPt": "Português (Brasil)",
        "config.langEn": "English",
        "config.behavior": "Behavior:",
        "config.hideWhenEmpty": "Hide taskbar button when no apps are running"
    },
    pt_BR: {
        "tray.title": "Apps em segundo plano",
        "tray.empty": "Nenhum app em segundo plano",
        "tray.tooltipOne": "1 app em segundo plano",
        "tray.tooltipMany": "{count} apps em segundo plano",
        "config.general": "Geral",
        "config.language": "Idioma:",
        "config.langAuto": "Automático (Sistema)",
        "config.langPt": "Português (Brasil)",
        "config.langEn": "English",
        "config.behavior": "Comportamento:",
        "config.hideWhenEmpty": "Ocultar botão na barra quando não houver apps"
    }
};

function resolveLang(configValue, localeName) {
    if (configValue === "pt_BR" || configValue === "en") {
        return configValue;
    }
    const loc = String(localeName || "").toLowerCase();
    return loc.indexOf("pt") === 0 ? "pt_BR" : "en";
}

function tr(lang, key, params) {
    const dict = STRINGS[lang] || STRINGS.en;
    let out = dict[key] !== undefined ? dict[key] : (STRINGS.en[key] !== undefined ? STRINGS.en[key] : key);
    if (params) {
        for (const k in params) {
            out = out.replace("{" + k + "}", String(params[k]));
        }
    }
    return out;
}
