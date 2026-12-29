.pragma library

const PALETTES = {
    poison: {
        id: "poison",
        name: "Poison",
        isLight: false,
        bgCanvas: "#110D1C",
        surface: "#1F1B29",
        footerBg: "#241D35",
        accent: "#785AC4",
        accentHover: "#7F6DB0",
        accentBorder: "#B294FF",
        tile: "#7B6AA9",
        border: "#CFBDFF",
        textPrimary: "#F6F2FF",
        textSecondary: "#E1D0FB",
        textMuted: "#9B7CCB",
        textOnAccent: "#E1D0FB",
        ok: "#A6E3A1",
        danger: "#F38BA8",
        clockTime: "#E9DEFF",
        clockDate: "#C3A5FF"
    },
    herb: {
        id: "herb",
        name: "Herb",
        isLight: false,
        bgCanvas: "#113C13",
        surface: "#182118",
        footerBg: "#0C1F0D",
        accent: "#3D683B",
        accentHover: "#60875E",
        accentBorder: "#ACDAA9",
        tile: "#CAFFC7",
        border: "#A8FFA3",
        textPrimary: "#FFFFFF",
        textSecondary: "#D8FFD6",
        textMuted: "#91D38D",
        textOnAccent: "#DBFFED",
        ok: "#75CC97",
        danger: "#F38BA8",
        clockTime: "#D5FCF8",
        clockDate: "#C9FCD1"
    },
    jade: {
        id: "jade",
        name: "Jade",
        isLight: true,
        bgCanvas: "#FFF0F1",
        surface: "#FFE0E3",
        footerBg: "#FFD6DB",
        accent: "#E37291",
        accentHover: "#E4A3AC",
        accentBorder: "#8E4851",
        tile: "#6F0B18",
        border: "#921C2B",
        textPrimary: "#844851",
        textSecondary: "#C86574",
        textMuted: "#8B5B62",
        textOnAccent: "#FFDBE0",
        ok: "#639C7E",
        danger: "#CF2049",
        clockTime: "#FFE2E6",
        clockDate: "#FFB8C2"
    }
};

function detectThemeId(bgColor, hiColor) {
    const bg = String(bgColor || "").toLowerCase();
    const hi = String(hiColor || "").toLowerCase();
    if (bg === "#ffe0e3" || hi === "#e37291" || (bgColor && typeof bgColor.hslLightness === "number" && bgColor.hslLightness > 0.55)) {
        return "jade";
    }
    if (bg === "#182118" || hi === "#3d683b") {
        return "herb";
    }
    return "poison";
}

function getPalette(themeId) {
    return PALETTES[themeId] || PALETTES.poison;
}
