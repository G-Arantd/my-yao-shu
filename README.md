# my-yao-shu

Modular KDE Plasma 6 desktop environment setup, custom widgets, live theme switcher, and Tauri v2 manager for Arch Linux / EndeavourOS — created by **G-Arantd**.

## Palettes & Surfaces

Each palette ships in both **Glass** (Plasma 75% + soft KWin blur, Kitty 90% + blur) and **Solid** (100% opaque) modes, switchable live via `yaoshu-apply-theme` or the Control Center palette button without restarting `plasmashell`:

| Palette | Tone | Terminal ANSI Pairing |
| :--- | :--- | :--- |
| **Poison** | Dark Violet (`#110D1C` / `#1F1B29` / `#785AC4`) | Catppuccin Mocha |
| **Herb** | Dark Botanical Green (`#0C1F0D` / `#182118` / `#3D683B`) | Catppuccin Frappé |
| **Jade** | Light Imperial Sakura (`#FFF0F1` / `#FFE0E3` / `#E37291`) | Catppuccin Latte |

## Modular Architecture (`modules/`)

All modules are independent, non-interactive, and support `--help`:

### Base & Terminal
- **`fonts`** — JetBrains Mono, JetBrains Mono Nerd Font, and Roboto (`pacman`)
- **`keyboard-us-br`** — User-space XKB `us_br` layout (`kxkbrc`) + Windows-style `~/.XCompose`
- **`shell-zsh`** — Native Zsh configuration with theme-adaptive prompt, `wl-clipboard`, and `tldr`
- **`terminal-kitty`** — Kitty config + `smart_copy.py` + 6 hybrid Catppuccin/YaoShu themes (Solid & Glass 90%)
- **`cli-agy`** *(optional)* — Native Antigravity CLI themes (`yaoshu-poison`, `yaoshu-herb`, `yaoshu-jade`, and live-synced `yaoshu-auto`)

### KDE Plasma 6
- **`plasma-theme`** — 3 `.colors` schemes, 6 Plasma desktop themes (Glass/Solid), 6 palette JSON tokens, and `yaoshu-apply-theme`
- **`plasma-window-decor`** — 3 Aurorae v2 window decorations (`YaoShu-Poison`, `YaoShu-Herb`, `YaoShu-Jade`)
- **`plasma-wallpaper`** — Aspect-ratio-aware QHD & UltraWide wallpapers + lockscreen (plus optional SDDM wallpaper submodule `submodules/login-screen.sh`)
- **`plasma-cursor-bibata`** — `Bibata-Modern-Classic` cursor from official GitHub releases + GTK sync
- **`plasma-ux`** — Dolphin, file dialog, KIO, and KWin Wayland ergonomic tweaks
- **`plasma-control-center`** — `org.yaoshu.controlcenter` (quick settings, edit mode, audio/network/Bluetooth/notifications/MPRIS, live theme switcher, `en` & `pt_BR`)
- **`plasma-calendar`** — `org.yaoshu.calendar` (compact taskbar clock & themed calendar popup, `en` & `pt_BR`)
- **`plasma-desktop-clock`** — `org.yaoshu.desktopclock` (theme-reactive minimalist desktop clock, `en` & `pt_BR`)
- **`plasma-systemtray`** — `org.yaoshu.systemtray` native C++/QML Plasma 6 applet (`PKGBUILD`, 4-column background apps grid, Wayland DBusMenu, headless notifications & Klipper hosting)
- **`plasma-panels`** — Multi-monitor taskbar layout (`org.yaoshu.showdesktop`, primary 44px + secondary 40px per-screen taskbars) + zero-RAM `systemd --user` watcher (`yaoshu-panel-sync.path`) for newly connected monitors

> **Icon theme:** intentionally left agnostic so users can pick any icon pack they prefer.

## Manager App (Tauri v2 + Rust + React + Mantine)

The desktop manager lets you switch palettes/surfaces live, synchronize multi-monitor taskbars, and install selected modules in dependency order (using `pkexec` only when `pacman` elevation is needed).

### System Dependencies (Arch / EndeavourOS)

```bash
sudo pacman -S --needed webkit2gtk-4.1 librsvg libappindicator-gtk3 cmake ninja extra-cmake-modules
```

### Run in Development

```bash
pnpm install
pnpm tauri dev
```

### Build Frontend & Run Checks

```bash
pnpm check
pnpm build
cd src-tauri && cargo test
```

## License & Third-Party Attributions

- **my-yao-shu** configuration, manager app, and original plasmoids: **MIT License** — Copyright (c) 2026 G-Arantd (see [LICENSE](LICENSE)).
- **Catppuccin Kitty palettes** (`mocha`, `frappe`, `latte` ANSI tokens): **MIT License** — Copyright (c) Catppuccin Org.
- **Aurorae window decorations**: adapted from **Win11OS-dark** by `yeyushengfan258`.
- **`org.yaoshu.systemtray`**: **GPL-2.0-or-later** — reuses upstream `StatusNotifierItem` (`KDE/plasma-workspace`, GPL-2.0-or-later) and `libdbusmenuqt` (Canonical / Aurelien Gateau, LGPL-2.0-or-later).
- **Bibata Cursor**: fetched directly from upstream official GitHub releases by `ful1e5`.
