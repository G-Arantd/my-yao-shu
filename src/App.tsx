import { MantineProvider, useMantineColorScheme } from "@mantine/core";
import { Notifications } from "@mantine/notifications";
import { useEffect, useMemo, useState } from "react";
import { getThemeStatus, type ThemeStatus } from "@/api/yaoshu";
import { type ActiveTab, AppShell } from "@/layout/AppShell/AppShell";
import { AppearancePage } from "@/pages/Appearance/AppearancePage";
import { ModulesPage } from "@/pages/Modules/ModulesPage";
import { createYaoShuTheme, PALETTE_PRESETS } from "@/theme";

const DEFAULT_STATUS: ThemeStatus = {
	palette: "poison",
	surface: "glass",
	applyWallpaper: true,
	wallpapersDir: "",
};

function AppContent({
	status,
	onStatusChange,
}: {
	status: ThemeStatus;
	onStatusChange: (next: ThemeStatus) => void;
}) {
	const [activeTab, setActiveTab] = useState<ActiveTab>("appearance");
	const { setColorScheme } = useMantineColorScheme();

	useEffect(() => {
		const preset = PALETTE_PRESETS[status.palette];
		if (preset) {
			setColorScheme(preset.isLight ? "light" : "dark");
		}
	}, [status.palette, setColorScheme]);

	return (
		<AppShell activeTab={activeTab} onSelectTab={setActiveTab}>
			{activeTab === "appearance" ? (
				<AppearancePage status={status} onStatusChange={onStatusChange} />
			) : (
				<ModulesPage themeStatus={status} />
			)}
		</AppShell>
	);
}

export default function App() {
	const [status, setStatus] = useState<ThemeStatus>(DEFAULT_STATUS);
	const [loaded, setLoaded] = useState(false);

	useEffect(() => {
		const disableContextMenu = (event: MouseEvent) => {
			event.preventDefault();
		};
		document.addEventListener("contextmenu", disableContextMenu);

		getThemeStatus()
			.then((s) => setStatus(s))
			.catch(() => {})
			.finally(() => setLoaded(true));

		return () => {
			document.removeEventListener("contextmenu", disableContextMenu);
		};
	}, []);

	const mantineTheme = useMemo(() => createYaoShuTheme(status.palette), [status.palette]);

	if (!loaded) {
		return null;
	}

	return (
		<MantineProvider theme={mantineTheme} defaultColorScheme="dark" deduplicateInlineStyles>
			<Notifications position="top-right" />
			<AppContent status={status} onStatusChange={setStatus} />
		</MantineProvider>
	);
}
