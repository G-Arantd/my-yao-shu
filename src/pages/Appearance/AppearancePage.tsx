import {
	Badge,
	Box,
	Button,
	Card,
	ColorSwatch,
	Divider,
	Group,
	SegmentedControl,
	SimpleGrid,
	Stack,
	Switch,
	Text,
	Title,
} from "@mantine/core";
import { notifications } from "@mantine/notifications";
import { Check, Monitor, Sparkles } from "lucide-react";
import { useState } from "react";
import {
	applyTheme,
	type PaletteId,
	type SurfaceMode,
	syncPanelsNow,
	type ThemeStatus,
} from "@/api/yaoshu";
import { PALETTE_PRESETS } from "@/theme";

interface AppearancePageProps {
	status: ThemeStatus;
	onStatusChange: (next: ThemeStatus) => void;
}

const PALETTE_LIST: PaletteId[] = ["poison", "herb", "jade"];

export function AppearancePage({ status, onStatusChange }: AppearancePageProps) {
	const [palette, setPalette] = useState<PaletteId>(status.palette);
	const [surface, setSurface] = useState<SurfaceMode>(status.surface);
	const [applyWallpaper, setApplyWallpaper] = useState<boolean>(status.applyWallpaper);
	const [applying, setApplying] = useState(false);
	const [syncingMonitors, setSyncingMonitors] = useState(false);

	const handleApply = async () => {
		setApplying(true);
		try {
			const updated = await applyTheme(palette, surface, applyWallpaper);
			onStatusChange(updated);
			notifications.show({
				title: "Theme applied",
				message: `${PALETTE_PRESETS[updated.palette].name} (${updated.surface === "glass" ? "Glass 75%" : "Solid 100%"})`,
				color: "brand",
			});
		} catch (err) {
			notifications.show({
				title: "Failed to apply theme",
				message: String(err),
				color: "red",
			});
		} finally {
			setApplying(false);
		}
	};

	const handleSyncMonitors = async () => {
		setSyncingMonitors(true);
		try {
			const msg = await syncPanelsNow();
			notifications.show({
				title: "Monitors synchronized",
				message: msg,
				color: "brand",
			});
		} catch (err) {
			notifications.show({
				title: "Monitor sync failed",
				message: String(err),
				color: "red",
			});
		} finally {
			setSyncingMonitors(false);
		}
	};

	return (
		<Stack gap="md">
			<Group justify="space-between" align="flex-end">
				<Box>
					<Title order={4}>Appearance & Theme</Title>
					<Text size="sm" c="dimmed">
						Live theme switcher for Plasma 6, Aurorae, GTK, Kitty, Antigravity CLI and
						wallpapers
					</Text>
				</Box>
				<Badge variant="light" color="brand" size="md">
					Active: {PALETTE_PRESETS[status.palette].name} ·{" "}
					{status.surface === "glass" ? "Glass" : "Solid"}
				</Badge>
			</Group>

			<SimpleGrid cols={{ base: 1, sm: 3 }} spacing="sm">
				{PALETTE_LIST.map((id) => {
					const preset = PALETTE_PRESETS[id];
					const selected = palette === id;
					return (
						<Card
							key={id}
							withBorder
							padding="md"
							radius="md"
							onClick={() => setPalette(id)}
							style={{
								cursor: "pointer",
								borderColor: selected ? preset.accent : undefined,
								borderWidth: selected ? 2 : 1,
							}}
						>
							<Stack gap="xs">
								<Group justify="space-between" align="center">
									<Text fw={600}>{preset.name}</Text>
									{selected ? (
										<Badge
											size="xs"
											variant="filled"
											color="brand"
											leftSection={<Check size={11} />}
										>
											Selected
										</Badge>
									) : (
										<Badge size="xs" variant="default">
											{preset.isLight ? "Light" : "Dark"}
										</Badge>
									)}
								</Group>

								<Text size="xs" c="dimmed">
									{preset.subtitle}
								</Text>

								<Group gap="xs" mt={4}>
									{preset.swatches.map((hex) => (
										<ColorSwatch key={hex} color={hex} size={20} />
									))}
								</Group>
							</Stack>
						</Card>
					);
				})}
			</SimpleGrid>

			<Card withBorder padding="md" radius="md">
				<Stack gap="md">
					<Group justify="space-between" align="center">
						<Box>
							<Text fw={500} size="sm">
								Surface Mode
							</Text>
							<Text size="xs" c="dimmed">
								Glass enables KWin blur (Plasma 75% · Kitty 90%); Solid renders 100%
								opaque
							</Text>
						</Box>
						<SegmentedControl
							size="sm"
							value={surface}
							onChange={(val) => setSurface(val as SurfaceMode)}
							data={[
								{ label: "Glass (75%)", value: "glass" },
								{ label: "Solid (100%)", value: "solid" },
							]}
						/>
					</Group>

					<Divider />

					<Group justify="space-between" align="center">
						<Box>
							<Text fw={500} size="sm">
								Apply matching wallpaper
							</Text>
							<Text size="xs" c="dimmed">
								Auto-selects QHD or UltraWide PNG per screen aspect ratio +
								lockscreen
							</Text>
						</Box>
						<Switch
							checked={applyWallpaper}
							onChange={(e) => setApplyWallpaper(e.currentTarget.checked)}
						/>
					</Group>

					<Divider />

					<Group justify="space-between">
						<Button
							variant="default"
							leftSection={<Monitor size={16} />}
							loading={syncingMonitors}
							onClick={handleSyncMonitors}
						>
							Sync Monitors & Taskbars
						</Button>
						<Button
							leftSection={<Sparkles size={16} />}
							loading={applying}
							onClick={handleApply}
						>
							Apply Theme
						</Button>
					</Group>
				</Stack>
			</Card>
		</Stack>
	);
}
