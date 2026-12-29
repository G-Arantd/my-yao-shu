import {
	Badge,
	Box,
	Button,
	Card,
	Checkbox,
	Code,
	Divider,
	Group,
	Progress,
	ScrollArea,
	SegmentedControl,
	Stack,
	Text,
	Title,
} from "@mantine/core";
import { notifications } from "@mantine/notifications";
import { Play, RefreshCw, ShieldAlert, Trash2 } from "lucide-react";
import { useCallback, useEffect, useRef, useState } from "react";
import {
	type InstallLogEvent,
	type InstallMode,
	type InstallProgressEvent,
	installModules,
	listModules,
	type ModuleInfo,
	onInstallLog,
	onInstallProgress,
	type ThemeStatus,
} from "@/api/yaoshu";

interface LogEntry extends InstallLogEvent {
	id: number;
}

interface ModulesPageProps {
	themeStatus: ThemeStatus;
}

export function ModulesPage({ themeStatus }: ModulesPageProps) {
	const [modules, setModules] = useState<ModuleInfo[]>([]);
	const [selected, setSelected] = useState<string[]>([]);
	const [mode, setMode] = useState<InstallMode>("backup");
	const [loading, setLoading] = useState(true);
	const [installing, setInstalling] = useState(false);
	const [progress, setProgress] = useState<InstallProgressEvent | null>(null);
	const [logs, setLogs] = useState<LogEntry[]>([]);
	const logSeqRef = useRef(0);
	const logViewportRef = useRef<HTMLDivElement | null>(null);

	const loadModules = useCallback(async (selectDefaults = false) => {
		setLoading(true);
		try {
			const data = await listModules();
			setModules(data);
			if (selectDefaults) {
				setSelected(data.filter((m) => m.available && !m.optional).map((m) => m.id));
			}
		} catch (err) {
			notifications.show({
				title: "Could not load modules",
				message: String(err),
				color: "red",
			});
		} finally {
			setLoading(false);
		}
	}, []);

	useEffect(() => {
		loadModules(true);
	}, [loadModules]);

	useEffect(() => {
		let unlistenLog: (() => void) | undefined;
		let unlistenProgress: (() => void) | undefined;

		onInstallLog((ev) => {
			logSeqRef.current += 1;
			const entry: LogEntry = { ...ev, id: logSeqRef.current };
			setLogs((prev) => [...prev, entry]);
			requestAnimationFrame(() => {
				if (logViewportRef.current) {
					logViewportRef.current.scrollTop = logViewportRef.current.scrollHeight;
				}
			});
		}).then((fn) => {
			unlistenLog = fn;
		});

		onInstallProgress((ev) => {
			setProgress(ev);
		}).then((fn) => {
			unlistenProgress = fn;
		});

		return () => {
			unlistenLog?.();
			unlistenProgress?.();
		};
	}, []);

	const toggleModule = (id: string) => {
		setSelected((prev) => (prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id]));
	};

	const handleInstall = async () => {
		if (selected.length === 0) {
			return;
		}
		setInstalling(true);
		setLogs([]);
		setProgress(null);
		try {
			const summary = await installModules(
				selected,
				mode,
				themeStatus.palette,
				themeStatus.surface
			);
			await loadModules(false);
			if (summary.failed.length === 0) {
				notifications.show({
					title: "Installation completed",
					message: `${summary.succeeded.length} module(s) installed successfully.`,
					color: "green",
				});
			} else {
				notifications.show({
					title: "Finished with errors",
					message: `Succeeded: ${summary.succeeded.length} · Failed: ${summary.failed.join(", ")}`,
					color: "red",
				});
			}
		} catch (err) {
			notifications.show({
				title: "Installation error",
				message: String(err),
				color: "red",
			});
		} finally {
			setInstalling(false);
		}
	};

	const baseModules = modules.filter((m) => m.category === "base");
	const plasmaModules = modules.filter((m) => m.category === "plasma");
	const progressPct =
		progress && progress.total > 0 ? Math.round((progress.index / progress.total) * 100) : 0;

	const renderGroup = (title: string, items: ModuleInfo[]) => (
		<Card withBorder padding="sm" radius="md">
			<Stack gap="xs">
				<Text fw={600} size="sm">
					{title}
				</Text>
				<Divider />
				{items.map((mod) => (
					<Group key={mod.id} justify="space-between" wrap="nowrap" py={2}>
						<Checkbox
							checked={selected.includes(mod.id)}
							disabled={installing || !mod.available}
							onChange={() => toggleModule(mod.id)}
							label={
								<Box>
									<Group gap={6}>
										<Text size="sm" fw={500}>
											{mod.name}
										</Text>
										{mod.installed ? (
											<Badge size="xs" variant="light" color="green">
												Installed
											</Badge>
										) : null}
										{mod.optional ? (
											<Badge size="xs" variant="default">
												Optional
											</Badge>
										) : null}
										{mod.requiresPrivilege ? (
											<Badge
												size="xs"
												variant="light"
												color="yellow"
												leftSection={<ShieldAlert size={10} />}
											>
												pkexec
											</Badge>
										) : null}
									</Group>
									<Text size="xs" c="dimmed">
										{mod.description}
									</Text>
								</Box>
							}
						/>
					</Group>
				))}
			</Stack>
		</Card>
	);

	return (
		<Stack gap="md">
			<Group justify="space-between" align="flex-end">
				<Box>
					<Title order={4}>Modular Installer</Title>
					<Text size="sm" c="dimmed">
						Select modules to install in dependency order (uses pkexec only when pacman
						elevation is needed)
					</Text>
				</Box>
				<Group gap="xs">
					<SegmentedControl
						size="xs"
						disabled={installing}
						value={mode}
						onChange={(v) => setMode(v as InstallMode)}
						data={[
							{ label: "Backup", value: "backup" },
							{ label: "Overwrite", value: "overwrite" },
						]}
					/>
					<Button
						size="xs"
						variant="default"
						leftSection={<RefreshCw size={14} />}
						loading={loading}
						disabled={installing}
						onClick={() => loadModules(false)}
					>
						Refresh
					</Button>
				</Group>
			</Group>

			<Group justify="space-between">
				<Group gap="xs">
					<Button
						size="xs"
						variant="default"
						disabled={installing}
						onClick={() =>
							setSelected(
								modules.filter((m) => m.available && !m.optional).map((m) => m.id)
							)
						}
					>
						Select Core
					</Button>
					<Button
						size="xs"
						variant="default"
						disabled={installing}
						onClick={() =>
							setSelected(modules.filter((m) => m.available).map((m) => m.id))
						}
					>
						Select All
					</Button>
					<Button
						size="xs"
						variant="subtle"
						disabled={installing}
						onClick={() => setSelected([])}
					>
						Clear
					</Button>
				</Group>

				<Button
					size="sm"
					leftSection={<Play size={15} />}
					loading={installing}
					disabled={selected.length === 0}
					onClick={handleInstall}
				>
					Install Selected ({selected.length})
				</Button>
			</Group>

			{installing && progress ? (
				<Stack gap={4}>
					<Group justify="space-between">
						<Text size="xs" c="dimmed">
							Running: {progress.moduleId} ({progress.index}/{progress.total})
						</Text>
						<Text size="xs" c="dimmed">
							{progressPct}%
						</Text>
					</Group>
					<Progress value={progressPct} animated size="sm" />
				</Stack>
			) : null}

			{renderGroup("Base & Terminal", baseModules)}
			{renderGroup("KDE Plasma 6", plasmaModules)}

			{logs.length > 0 ? (
				<Card withBorder padding="sm" radius="md">
					<Group justify="space-between" mb="xs">
						<Text fw={600} size="sm">
							Installer Output
						</Text>
						<Button
							size="xs"
							variant="subtle"
							color="gray"
							leftSection={<Trash2 size={13} />}
							disabled={installing}
							onClick={() => setLogs([])}
						>
							Clear
						</Button>
					</Group>
					<ScrollArea h={180} viewportRef={logViewportRef}>
						<Code block style={{ whiteSpace: "pre-wrap", fontSize: 11 }}>
							{logs.map((entry) => (
								<Box key={entry.id} c={entry.isError ? "red.4" : undefined}>
									[{entry.moduleId}] {entry.line}
								</Box>
							))}
						</Code>
					</ScrollArea>
				</Card>
			) : null}
		</Stack>
	);
}
