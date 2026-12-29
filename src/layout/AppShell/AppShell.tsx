import {
	ActionIcon,
	Avatar,
	Box,
	Divider,
	Flex,
	Group,
	AppShell as MantineAppShell,
	Stack,
	Title,
	Tooltip,
} from "@mantine/core";
import { getCurrentWindow } from "@tauri-apps/api/window";
import { FlaskConical, Minus, Package, Palette, Square, X } from "lucide-react";
import type { ReactNode } from "react";
import { ThemeToggle } from "@/layout/ThemeToggle/ThemeToggle";
import styles from "./AppShell.module.css";

export type ActiveTab = "appearance" | "modules";

interface AppShellProps {
	activeTab: ActiveTab;
	onSelectTab: (tab: ActiveTab) => void;
	children: ReactNode;
}

const NAV_ITEMS: Array<{ id: ActiveTab; label: string; icon: typeof Palette }> = [
	{ id: "appearance", label: "Appearance & Theme", icon: Palette },
	{ id: "modules", label: "Modular Installer", icon: Package },
];

export function AppShell({ activeTab, onSelectTab, children }: AppShellProps) {
	const appWindow = getCurrentWindow();

	const handleMinimize = async () => {
		await appWindow.minimize();
	};

	const handleMaximize = async () => {
		const isMax = await appWindow.isMaximized();
		if (isMax) {
			await appWindow.unmaximize();
			return;
		}
		await appWindow.maximize();
	};

	const handleClose = async () => {
		await appWindow.close();
	};

	return (
		<MantineAppShell
			header={{ height: 40 }}
			navbar={{ width: 60, breakpoint: "sm" }}
			padding={0}
			transitionDuration={200}
			transitionTimingFunction="ease"
		>
			<MantineAppShell.Header className={styles.appShellHeader} data-tauri-drag-region>
				<Group h="100%" px="xs" justify="space-between" data-tauri-drag-region>
					<Group gap="6px" data-tauri-drag-region>
						<Avatar
							variant="filled"
							color="brand"
							radius="lg"
							size="sm"
							style={{ cursor: "default" }}
							onMouseDown={(e) => {
								if (e.button === 0) {
									appWindow.startDragging();
								}
							}}
						>
							<FlaskConical size="16px" style={{ pointerEvents: "none" }} />
						</Avatar>
						<Title size="h6" data-tauri-drag-region>
							My YaoShu
						</Title>
					</Group>

					<Flex gap="2px">
						<ActionIcon
							variant="subtle"
							color="gray"
							size="sm"
							aria-label="Minimize"
							onClick={handleMinimize}
						>
							<Minus size="16px" />
						</ActionIcon>
						<ActionIcon
							variant="subtle"
							color="gray"
							size="sm"
							aria-label="Maximize"
							onClick={handleMaximize}
						>
							<Square size="14px" />
						</ActionIcon>
						<ActionIcon
							variant="subtle"
							color="red"
							size="sm"
							aria-label="Close"
							onClick={handleClose}
						>
							<X size="16px" />
						</ActionIcon>
					</Flex>
				</Group>
			</MantineAppShell.Header>

			<MantineAppShell.Navbar p="xs">
				<MantineAppShell.Section grow>
					<Stack w="100%" align="center" gap="xs">
						{NAV_ITEMS.map((item) => {
							const Icon = item.icon;
							const isActive = activeTab === item.id;
							return (
								<Tooltip key={item.id} label={item.label} position="right">
									<ActionIcon
										variant={isActive ? "filled" : "default"}
										size="lg"
										aria-label={item.label}
										onClick={() => onSelectTab(item.id)}
									>
										<Icon size={18} strokeWidth={1.5} />
									</ActionIcon>
								</Tooltip>
							);
						})}
					</Stack>
				</MantineAppShell.Section>

				<MantineAppShell.Section>
					<Stack w="100%" align="center" gap="xs">
						<Divider w="100%" />
						<ThemeToggle />
					</Stack>
				</MantineAppShell.Section>
			</MantineAppShell.Navbar>

			<MantineAppShell.Main>
				<Box className={styles.mainContent} p="md">
					{children}
				</Box>
			</MantineAppShell.Main>
		</MantineAppShell>
	);
}
