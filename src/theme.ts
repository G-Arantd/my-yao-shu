import { generateColors } from "@mantine/colors-generator";
import { createTheme } from "@mantine/core";
import type { PaletteId } from "@/api/yaoshu";

export interface PalettePreset {
	id: PaletteId;
	name: string;
	subtitle: string;
	isLight: boolean;
	accent: string;
	swatches: [string, string, string, string];
}

export const PALETTE_PRESETS: Record<PaletteId, PalettePreset> = {
	poison: {
		id: "poison",
		name: "Poison",
		subtitle: "Dark Violet · Catppuccin Mocha",
		isLight: false,
		accent: "#785AC4",
		swatches: ["#110D1C", "#1F1B29", "#785AC4", "#B294FF"],
	},
	herb: {
		id: "herb",
		name: "Herb",
		subtitle: "Dark Botanical · Catppuccin Frappé",
		isLight: false,
		accent: "#3D683B",
		swatches: ["#0C1F0D", "#182118", "#3D683B", "#ACDAA9"],
	},
	jade: {
		id: "jade",
		name: "Jade",
		subtitle: "Light Imperial Sakura · Catppuccin Latte",
		isLight: true,
		accent: "#E37291",
		swatches: ["#FFF0F1", "#FFE0E3", "#E37291", "#844851"],
	},
};

export function createYaoShuTheme(palette: PaletteId) {
	const preset = PALETTE_PRESETS[palette] ?? PALETTE_PRESETS.poison;
	return createTheme({
		primaryColor: "brand",
		colors: {
			brand: generateColors(preset.accent),
		},
	});
}
