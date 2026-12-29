import { invoke } from "@tauri-apps/api/core";
import { listen, type UnlistenFn } from "@tauri-apps/api/event";

export type PaletteId = "poison" | "herb" | "jade";
export type SurfaceMode = "glass" | "solid";
export type InstallMode = "backup" | "overwrite";

export interface ThemeStatus {
	palette: PaletteId;
	surface: SurfaceMode;
	applyWallpaper: boolean;
	wallpapersDir: string;
}

export interface ModuleInfo {
	id: string;
	name: string;
	category: "base" | "plasma";
	description: string;
	requiresPrivilege: boolean;
	optional: boolean;
	available: boolean;
	installed: boolean;
}

export interface InstallLogEvent {
	moduleId: string;
	line: string;
	isError: boolean;
}

export interface InstallProgressEvent {
	moduleId: string;
	index: number;
	total: number;
	status: "running" | "done" | "error";
}

export interface InstallSummary {
	succeeded: string[];
	failed: string[];
}

export function getThemeStatus(): Promise<ThemeStatus> {
	return invoke<ThemeStatus>("get_theme_status");
}

export function applyTheme(
	palette: PaletteId,
	surface: SurfaceMode,
	applyWallpaper: boolean
): Promise<ThemeStatus> {
	return invoke<ThemeStatus>("apply_theme", { palette, surface, applyWallpaper });
}

export function listModules(): Promise<ModuleInfo[]> {
	return invoke<ModuleInfo[]>("list_modules");
}

export function installModules(
	moduleIds: string[],
	mode: InstallMode,
	palette: PaletteId,
	surface: SurfaceMode
): Promise<InstallSummary> {
	return invoke<InstallSummary>("install_modules", { moduleIds, mode, palette, surface });
}

export function syncPanelsNow(): Promise<string> {
	return invoke<string>("sync_panels_now");
}

export function onInstallLog(handler: (event: InstallLogEvent) => void): Promise<UnlistenFn> {
	return listen<InstallLogEvent>("install-log", (e) => handler(e.payload));
}

export function onInstallProgress(
	handler: (event: InstallProgressEvent) => void
): Promise<UnlistenFn> {
	return listen<InstallProgressEvent>("install-progress", (e) => handler(e.payload));
}
