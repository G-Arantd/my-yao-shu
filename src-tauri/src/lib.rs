use serde::{Deserialize, Serialize};
use std::collections::HashSet;
use std::env;
use std::io::{BufRead, BufReader};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::thread;
use tauri::{AppHandle, Emitter};

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase")]
pub struct ThemeStatus {
    pub palette: String,
    pub surface: String,
    pub apply_wallpaper: bool,
    pub wallpapers_dir: String,
}

impl Default for ThemeStatus {
    fn default() -> Self {
        let home = home_dir().unwrap_or_default();
        Self {
            palette: "poison".to_string(),
            surface: "glass".to_string(),
            apply_wallpaper: true,
            wallpapers_dir: home
                .join(".local/share/wallpapers/YaoShu")
                .to_string_lossy()
                .to_string(),
        }
    }
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ModuleInfo {
    pub id: String,
    pub name: String,
    pub category: String,
    pub description: String,
    pub requires_privilege: bool,
    pub optional: bool,
    pub available: bool,
    pub installed: bool,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
struct InstallLogEvent {
    module_id: String,
    line: String,
    is_error: bool,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
struct InstallProgressEvent {
    module_id: String,
    index: usize,
    total: usize,
    status: String,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct InstallSummary {
    pub succeeded: Vec<String>,
    pub failed: Vec<String>,
}

struct ModuleSpec {
    id: &'static str,
    name: &'static str,
    category: &'static str,
    description: &'static str,
    requires_privilege: bool,
    optional: bool,
    supports_mode: bool,
    supports_theme: bool,
    supports_surface: bool,
}

const MODULE_SPECS: &[ModuleSpec] = &[
    ModuleSpec {
        id: "fonts",
        name: "Fonts",
        category: "base",
        description: "JetBrains Mono, Nerd Fonts & Roboto",
        requires_privilege: true,
        optional: false,
        supports_mode: false,
        supports_theme: false,
        supports_surface: false,
    },
    ModuleSpec {
        id: "keyboard-us-br",
        name: "Keyboard (us_br)",
        category: "base",
        description: "US-International XKB layout + Windows-style XCompose",
        requires_privilege: false,
        optional: false,
        supports_mode: false,
        supports_theme: false,
        supports_surface: false,
    },
    ModuleSpec {
        id: "shell-zsh",
        name: "Zsh Shell",
        category: "base",
        description: "Native Zsh config with adaptive theme prompt + wl-clipboard",
        requires_privilege: true,
        optional: false,
        supports_mode: true,
        supports_theme: false,
        supports_surface: false,
    },
    ModuleSpec {
        id: "terminal-kitty",
        name: "Kitty Terminal",
        category: "base",
        description: "Kitty with Poison / Herb / Jade Catppuccin themes (Solid & Glass 90%)",
        requires_privilege: true,
        optional: false,
        supports_mode: true,
        supports_theme: true,
        supports_surface: true,
    },
    ModuleSpec {
        id: "cli-agy",
        name: "Antigravity CLI Themes",
        category: "base",
        description: "Native agy themes (yaoshu-poison, herb, jade & live yaoshu-auto)",
        requires_privilege: false,
        optional: true,
        supports_mode: true,
        supports_theme: true,
        supports_surface: false,
    },
    ModuleSpec {
        id: "plasma-theme",
        name: "Plasma Theme & Switcher",
        category: "plasma",
        description: "Poison / Herb / Jade color schemes, Glass 75% / Solid 100% & yaoshu-apply-theme",
        requires_privilege: false,
        optional: false,
        supports_mode: true,
        supports_theme: true,
        supports_surface: true,
    },
    ModuleSpec {
        id: "plasma-window-decor",
        name: "Window Decorations",
        category: "plasma",
        description: "Aurorae v2 titlebars for Poison, Herb & Jade Light",
        requires_privilege: false,
        optional: false,
        supports_mode: true,
        supports_theme: true,
        supports_surface: false,
    },
    ModuleSpec {
        id: "plasma-wallpaper",
        name: "Wallpapers",
        category: "plasma",
        description: "QHD & UltraWide wallpapers for Poison, Herb & Jade + lockscreen",
        requires_privilege: false,
        optional: false,
        supports_mode: true,
        supports_theme: true,
        supports_surface: false,
    },
    ModuleSpec {
        id: "plasma-cursor-bibata",
        name: "Bibata Cursor",
        category: "plasma",
        description: "Bibata-Modern-Classic cursor for Plasma & GTK",
        requires_privilege: false,
        optional: false,
        supports_mode: true,
        supports_theme: false,
        supports_surface: false,
    },
    ModuleSpec {
        id: "plasma-ux",
        name: "Plasma & Dolphin UX",
        category: "plasma",
        description: "Dolphin, file dialog, KIO & KWin Wayland ergonomic tweaks",
        requires_privilege: false,
        optional: false,
        supports_mode: true,
        supports_theme: false,
        supports_surface: false,
    },
    ModuleSpec {
        id: "plasma-control-center",
        name: "Control Center Plasmoid",
        category: "plasma",
        description: "Unified quick settings, audio/network/BT/MPRIS & live theme switcher",
        requires_privilege: false,
        optional: false,
        supports_mode: true,
        supports_theme: false,
        supports_surface: false,
    },
    ModuleSpec {
        id: "plasma-calendar",
        name: "Calendar Plasmoid",
        category: "plasma",
        description: "Compact taskbar clock & themed calendar popup",
        requires_privilege: false,
        optional: false,
        supports_mode: true,
        supports_theme: false,
        supports_surface: false,
    },
    ModuleSpec {
        id: "plasma-desktop-clock",
        name: "Desktop Clock Plasmoid",
        category: "plasma",
        description: "Minimalist theme-aware desktop clock widget",
        requires_privilege: false,
        optional: false,
        supports_mode: true,
        supports_theme: false,
        supports_surface: false,
    },
    ModuleSpec {
        id: "plasma-systemtray",
        name: "System Tray Applet (C++)",
        category: "plasma",
        description: "Compact 4-column background apps tray + Wayland DBusMenu (PKGBUILD)",
        requires_privilege: true,
        optional: false,
        supports_mode: false,
        supports_theme: false,
        supports_surface: false,
    },
    ModuleSpec {
        id: "plasma-panels",
        name: "Taskbars & Monitor Sync",
        category: "plasma",
        description: "Multi-monitor taskbars, Show Desktop & auto-sync watcher for new monitors",
        requires_privilege: false,
        optional: false,
        supports_mode: true,
        supports_theme: false,
        supports_surface: true,
    },
];

fn home_dir() -> Option<PathBuf> {
    env::var_os("HOME").map(PathBuf::from)
}

fn validate_palette(palette: &str) -> Result<&'static str, String> {
    match palette {
        "poison" => Ok("poison"),
        "herb" => Ok("herb"),
        "jade" => Ok("jade"),
        other => Err(format!("Unsupported palette: {other}")),
    }
}

fn validate_surface(surface: &str) -> Result<&'static str, String> {
    match surface {
        "glass" => Ok("glass"),
        "solid" => Ok("solid"),
        other => Err(format!("Unsupported surface: {other}")),
    }
}

fn validate_mode(mode: &str) -> Result<&'static str, String> {
    match mode {
        "backup" => Ok("backup"),
        "overwrite" => Ok("overwrite"),
        other => Err(format!("Unsupported install mode: {other}")),
    }
}

fn resolve_modules_dir() -> Result<PathBuf, String> {
    let mut candidates = Vec::new();

    if let Some(env_dir) = env::var_os("YAOSHU_MODULES_DIR") {
        candidates.push(PathBuf::from(env_dir));
    }
    if let Ok(cwd) = env::current_dir() {
        candidates.push(cwd.join("modules"));
        if let Some(parent) = cwd.parent() {
            candidates.push(parent.join("modules"));
        }
    }
    if let Ok(exe) = env::current_exe() {
        for ancestor in exe.ancestors().skip(1).take(5) {
            candidates.push(ancestor.join("modules"));
        }
    }
    candidates.push(PathBuf::from("/usr/share/my-yao-shu/modules"));

    for path in candidates {
        if path.is_dir() && path.join("plasma-theme").is_dir() {
            return Ok(path);
        }
    }

    Err("Could not locate the 'modules/' directory.".to_string())
}

fn resolve_apply_theme_bin() -> Result<PathBuf, String> {
    if let Some(home) = home_dir() {
        let user_bin = home.join(".local/bin/yaoshu-apply-theme");
        if user_bin.is_file() {
            return Ok(user_bin);
        }
    }
    if let Ok(modules_dir) = resolve_modules_dir() {
        let repo_bin = modules_dir.join("plasma-theme/files/.local/bin/yaoshu-apply-theme");
        if repo_bin.is_file() {
            return Ok(repo_bin);
        }
    }
    Err("yaoshu-apply-theme script not found.".to_string())
}

fn command_exists(name: &str) -> bool {
    let Some(path_var) = env::var_os("PATH") else {
        return false;
    };
    env::split_paths(&path_var).any(|dir| dir.join(name).is_file())
}

fn detect_installed(id: &str) -> bool {
    let Some(home) = home_dir() else {
        return false;
    };
    match id {
        "fonts" => Path::new("/usr/share/fonts/TTF/JetBrainsMono-Regular.ttf").exists()
            || Path::new("/usr/share/fonts/TTF/JetBrainsMonoNerdFont-Regular.ttf").exists(),
        "keyboard-us-br" => home.join(".config/xkb/symbols/us_br").is_file(),
        "shell-zsh" => home.join(".zshrc").is_file() && command_exists("zsh"),
        "terminal-kitty" => home.join(".config/kitty/themes/yaoshu-poison.conf").is_file(),
        "cli-agy" => home.join(".gemini/antigravity-cli/themes/yaoshu-auto.json").is_file(),
        "plasma-theme" => home.join(".local/bin/yaoshu-apply-theme").is_file(),
        "plasma-window-decor" => home.join(".local/share/aurorae/themes/YaoShu-Poison").is_dir(),
        "plasma-wallpaper" => home.join(".local/share/wallpapers/YaoShu/QHD-Poison.png").is_file(),
        "plasma-cursor-bibata" => home.join(".local/share/icons/Bibata-Modern-Classic").is_dir(),
        "plasma-ux" => home.join(".config/dolphinrc").is_file(),
        "plasma-control-center" => home
            .join(".local/share/plasma/plasmoids/org.yaoshu.controlcenter")
            .is_dir(),
        "plasma-calendar" => home
            .join(".local/share/plasma/plasmoids/org.yaoshu.calendar")
            .is_dir(),
        "plasma-desktop-clock" => home
            .join(".local/share/plasma/plasmoids/org.yaoshu.desktopclock")
            .is_dir(),
        "plasma-systemtray" => {
            Path::new("/usr/lib/qt6/plugins/plasma/applets/org.yaoshu.systemtray.so").is_file()
        }
        "plasma-panels" => {
            home.join(".local/share/plasma/plasmoids/org.yaoshu.showdesktop").is_dir()
                && home.join(".local/bin/yaoshu-sync-panels").is_file()
        }
        _ => false,
    }
}

fn order_selected_modules<'a>(selected_ids: &[String]) -> Vec<&'a ModuleSpec> {
    let wanted: HashSet<&str> = selected_ids.iter().map(String::as_str).collect();
    MODULE_SPECS
        .iter()
        .filter(|spec| wanted.contains(spec.id))
        .collect()
}

fn build_module_args(spec: &ModuleSpec, mode: &str, palette: &str, surface: &str) -> Vec<String> {
    let mut args = Vec::new();
    if spec.supports_mode {
        args.push(format!("--{mode}"));
    }
    if spec.supports_theme {
        args.push("--theme".to_string());
        args.push(palette.to_string());
    }
    if spec.supports_surface {
        args.push("--surface".to_string());
        args.push(surface.to_string());
    }
    args
}

#[tauri::command]
fn get_theme_status() -> Result<ThemeStatus, String> {
    let Ok(bin) = resolve_apply_theme_bin() else {
        return Ok(ThemeStatus::default());
    };

    let output = Command::new(&bin)
        .arg("--status")
        .output()
        .map_err(|e| format!("Failed to run yaoshu-apply-theme --status: {e}"))?;

    if !output.status.success() {
        return Ok(ThemeStatus::default());
    }

    let stdout = String::from_utf8_lossy(&output.stdout);
    serde_json::from_str::<ThemeStatus>(stdout.trim()).or_else(|_| Ok(ThemeStatus::default()))
}

#[tauri::command]
async fn apply_theme(
    palette: String,
    surface: String,
    apply_wallpaper: bool,
) -> Result<ThemeStatus, String> {
    let pal = validate_palette(&palette)?.to_string();
    let surf = validate_surface(&surface)?.to_string();

    tauri::async_runtime::spawn_blocking(move || {
        let bin = resolve_apply_theme_bin()?;
        let mut cmd = Command::new(&bin);
        cmd.arg(&pal).arg(&surf);
        if !apply_wallpaper {
            cmd.arg("--no-wallpaper");
        }

        let output = cmd
            .output()
            .map_err(|e| format!("Failed to execute yaoshu-apply-theme: {e}"))?;

        if !output.status.success() {
            let stderr = String::from_utf8_lossy(&output.stderr);
            return Err(format!("Theme switch failed: {}", stderr.trim()));
        }

        get_theme_status()
    })
    .await
    .map_err(|e| format!("Task join error: {e}"))?
}

#[tauri::command]
fn list_modules() -> Result<Vec<ModuleInfo>, String> {
    let modules_dir = resolve_modules_dir()?;
    let list = MODULE_SPECS
        .iter()
        .map(|spec| {
            let script = modules_dir.join(spec.id).join("install.sh");
            ModuleInfo {
                id: spec.id.to_string(),
                name: spec.name.to_string(),
                category: spec.category.to_string(),
                description: spec.description.to_string(),
                requires_privilege: spec.requires_privilege,
                optional: spec.optional,
                available: script.is_file(),
                installed: detect_installed(spec.id),
            }
        })
        .collect();
    Ok(list)
}

#[tauri::command]
async fn sync_panels_now() -> Result<String, String> {
    tauri::async_runtime::spawn_blocking(|| {
        let home = home_dir().ok_or_else(|| "HOME not set".to_string())?;
        let user_bin = home.join(".local/bin/yaoshu-sync-panels");
        let bin = if user_bin.is_file() {
            user_bin
        } else {
            resolve_modules_dir()?.join("plasma-panels/files/.local/bin/yaoshu-sync-panels")
        };

        let output = Command::new(&bin)
            .output()
            .map_err(|e| format!("Failed to run yaoshu-sync-panels: {e}"))?;

        if !output.status.success() {
            let stderr = String::from_utf8_lossy(&output.stderr);
            return Err(format!("Monitor sync failed: {}", stderr.trim()));
        }
        Ok("Panels and wallpapers synchronized for all connected monitors.".to_string())
    })
    .await
    .map_err(|e| format!("Task join error: {e}"))?
}

#[tauri::command]
async fn install_modules(
    app: AppHandle,
    module_ids: Vec<String>,
    mode: String,
    palette: String,
    surface: String,
) -> Result<InstallSummary, String> {
    let mode_str = validate_mode(&mode)?.to_string();
    let pal_str = validate_palette(&palette)?.to_string();
    let surf_str = validate_surface(&surface)?.to_string();
    let ordered: Vec<&'static ModuleSpec> = order_selected_modules(&module_ids);

    if ordered.is_empty() {
        return Err("Select at least one module to install.".to_string());
    }

    tauri::async_runtime::spawn_blocking(move || {
        let modules_dir = resolve_modules_dir()?;
        let priv_cmd = if command_exists("pkexec") {
            "pkexec"
        } else {
            "sudo"
        };
        let total = ordered.len();
        let mut succeeded = Vec::new();
        let mut failed = Vec::new();

        for (idx, spec) in ordered.into_iter().enumerate() {
            let script = modules_dir.join(spec.id).join("install.sh");
            if !script.is_file() {
                failed.push(spec.id.to_string());
                let _ = app.emit(
                    "install-log",
                    InstallLogEvent {
                        module_id: spec.id.to_string(),
                        line: format!("[ERROR] Installer not found: {}", script.display()),
                        is_error: true,
                    },
                );
                continue;
            }

            let _ = app.emit(
                "install-progress",
                InstallProgressEvent {
                    module_id: spec.id.to_string(),
                    index: idx + 1,
                    total,
                    status: "running".to_string(),
                },
            );

            let args = build_module_args(spec, &mode_str, &pal_str, &surf_str);
            let _ = app.emit(
                "install-log",
                InstallLogEvent {
                    module_id: spec.id.to_string(),
                    line: format!("$ bash {}/install.sh {}", spec.id, args.join(" ")),
                    is_error: false,
                },
            );

            let mut child = match Command::new("bash")
                .arg(&script)
                .args(&args)
                .env("YAOSHU_PRIV_CMD", priv_cmd)
                .stdout(Stdio::piped())
                .stderr(Stdio::piped())
                .spawn()
            {
                Ok(c) => c,
                Err(err) => {
                    failed.push(spec.id.to_string());
                    let _ = app.emit(
                        "install-log",
                        InstallLogEvent {
                            module_id: spec.id.to_string(),
                            line: format!("[ERROR] Failed to spawn installer: {err}"),
                            is_error: true,
                        },
                    );
                    continue;
                }
            };

            let stdout = child.stdout.take();
            let stderr = child.stderr.take();

            let app_out = app.clone();
            let id_out = spec.id.to_string();
            let out_handle = thread::spawn(move || {
                if let Some(stream) = stdout {
                    for line in BufReader::new(stream).lines().map_while(Result::ok) {
                        let _ = app_out.emit(
                            "install-log",
                            InstallLogEvent {
                                module_id: id_out.clone(),
                                line,
                                is_error: false,
                            },
                        );
                    }
                }
            });

            let app_err = app.clone();
            let id_err = spec.id.to_string();
            let err_handle = thread::spawn(move || {
                if let Some(stream) = stderr {
                    for line in BufReader::new(stream).lines().map_while(Result::ok) {
                        let _ = app_err.emit(
                            "install-log",
                            InstallLogEvent {
                                module_id: id_err.clone(),
                                line,
                                is_error: true,
                            },
                        );
                    }
                }
            });

            let exit_ok = child.wait().map(|s| s.success()).unwrap_or(false);
            let _ = out_handle.join();
            let _ = err_handle.join();

            if exit_ok {
                succeeded.push(spec.id.to_string());
                let _ = app.emit(
                    "install-progress",
                    InstallProgressEvent {
                        module_id: spec.id.to_string(),
                        index: idx + 1,
                        total,
                        status: "done".to_string(),
                    },
                );
            } else {
                failed.push(spec.id.to_string());
                let _ = app.emit(
                    "install-progress",
                    InstallProgressEvent {
                        module_id: spec.id.to_string(),
                        index: idx + 1,
                        total,
                        status: "error".to_string(),
                    },
                );
            }
        }

        Ok(InstallSummary { succeeded, failed })
    })
    .await
    .map_err(|e| format!("Task join error: {e}"))?
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .invoke_handler(tauri::generate_handler![
            get_theme_status,
            apply_theme,
            list_modules,
            install_modules,
            sync_panels_now
        ])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn validates_known_palettes_and_rejects_injection() {
        assert_eq!(validate_palette("poison"), Ok("poison"));
        assert_eq!(validate_palette("herb"), Ok("herb"));
        assert_eq!(validate_palette("jade"), Ok("jade"));
        assert!(validate_palette("poison; rm -rf /").is_err());
        assert!(validate_surface("glass").is_ok());
        assert!(validate_surface("solid").is_ok());
        assert!(validate_surface("blur").is_err());
        assert!(validate_mode("backup").is_ok());
        assert!(validate_mode("overwrite").is_ok());
        assert!(validate_mode("force").is_err());
    }

    #[test]
    fn preserves_dependency_order_regardless_of_input_order() {
        let selected = vec![
            "plasma-panels".to_string(),
            "terminal-kitty".to_string(),
            "fonts".to_string(),
            "plasma-control-center".to_string(),
        ];
        let ordered: Vec<&str> = order_selected_modules(&selected)
            .into_iter()
            .map(|s| s.id)
            .collect();
        assert_eq!(
            ordered,
            vec!["fonts", "terminal-kitty", "plasma-control-center", "plasma-panels"]
        );
    }

    #[test]
    fn only_passes_supported_flags_per_module() {
        let find = |id: &str| MODULE_SPECS.iter().find(|s| s.id == id).unwrap();
        assert!(build_module_args(find("fonts"), "overwrite", "jade", "glass").is_empty());
        assert!(build_module_args(find("keyboard-us-br"), "backup", "poison", "solid").is_empty());
        assert!(build_module_args(find("plasma-systemtray"), "overwrite", "herb", "glass").is_empty());
        assert_eq!(
            build_module_args(find("plasma-theme"), "overwrite", "jade", "glass"),
            vec!["--overwrite", "--theme", "jade", "--surface", "glass"]
        );
        assert_eq!(
            build_module_args(find("plasma-panels"), "backup", "poison", "solid"),
            vec!["--backup", "--surface", "solid"]
        );
    }
}
