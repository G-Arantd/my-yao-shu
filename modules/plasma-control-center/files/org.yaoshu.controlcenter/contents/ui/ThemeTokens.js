.pragma library

var THEME_IDS = ["poison", "herb", "jade"];

var PALETTES = {
    poison: {
        id: "poison",
        name: "Poison",
        wallpaperName: "Poison",
        isLight: false,
        bgCanvas: "#110D1C",
        surface: "#1F1B29",
        footerBg: "#241D35",
        accent: "#785AC4",
        accentHover: "#7F6DB0",
        accentBorder: "#B294FF",
        tile: "#7B6AA9",
        tileAlpha: 0.12,
        tileHoverAlpha: 0.18,
        border: "#CFBDFF",
        textPrimary: "#F6F2FF",
        textSecondary: "#E1D0FB",
        textMuted: "#9B7CCB",
        textOnAccent: "#E1D0FB",
        ok: "#A6E3A1",
        danger: "#F38BA8"
    },
    herb: {
        id: "herb",
        name: "Herb",
        wallpaperName: "Herb",
        isLight: false,
        bgCanvas: "#113C13",
        surface: "#182118",
        footerBg: "#0C1F0D",
        accent: "#3D683B",
        accentHover: "#60875E",
        accentBorder: "#ACDAA9",
        tile: "#CAFFC7",
        tileAlpha: 0.07,
        tileHoverAlpha: 0.13,
        border: "#A8FFA3",
        textPrimary: "#FFFFFF",
        textSecondary: "#D8FFD6",
        textMuted: "#91D38D",
        textOnAccent: "#DBFFED",
        ok: "#75CC97",
        danger: "#F38BA8"
    },
    jade: {
        id: "jade",
        name: "Jade",
        wallpaperName: "Jade",
        isLight: true,
        bgCanvas: "#FFF0F1",
        surface: "#FFE0E3",
        footerBg: "#FFD6DB",
        accent: "#E37291",
        accentHover: "#E4A3AC",
        accentBorder: "#8E4851",
        tile: "#6F0B18",
        tileAlpha: 0.07,
        tileHoverAlpha: 0.13,
        border: "#921C2B",
        textPrimary: "#844851",
        textSecondary: "#C86574",
        textMuted: "#8B5B62",
        textOnAccent: "#FFDBE0",
        ok: "#639C7E",
        danger: "#CF2049"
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

function getPalette(id) {
    return PALETTES[id] || PALETTES.poison;
}

function hexToRgb(hex) {
    const clean = String(hex || "#000000").replace(/^#/, "");
    if (clean.length === 8) {
        return {
            r: parseInt(clean.slice(2, 4), 16) / 255,
            g: parseInt(clean.slice(4, 6), 16) / 255,
            b: parseInt(clean.slice(6, 8), 16) / 255
        };
    }
    if (clean.length === 6) {
        return {
            r: parseInt(clean.slice(0, 2), 16) / 255,
            g: parseInt(clean.slice(2, 4), 16) / 255,
            b: parseInt(clean.slice(4, 6), 16) / 255
        };
    }
    return { r: 0, g: 0, b: 0 };
}
