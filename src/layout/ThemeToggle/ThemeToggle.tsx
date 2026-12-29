import { ActionIcon, Tooltip, useComputedColorScheme, useMantineColorScheme } from "@mantine/core";
import { Moon, Sun } from "lucide-react";

export function ThemeToggle() {
	const { setColorScheme } = useMantineColorScheme();
	const computedColorScheme = useComputedColorScheme("dark", { getInitialValueInEffect: true });
	const isDark = computedColorScheme === "dark";

	return (
		<Tooltip label={isDark ? "Light UI" : "Dark UI"} position="right">
			<ActionIcon
				variant="default"
				size="lg"
				aria-label="Toggle app color scheme"
				onClick={() => setColorScheme(isDark ? "light" : "dark")}
			>
				{isDark ? (
					<Sun size={18} strokeWidth={1.5} />
				) : (
					<Moon size={18} strokeWidth={1.5} />
				)}
			</ActionIcon>
		</Tooltip>
	);
}
