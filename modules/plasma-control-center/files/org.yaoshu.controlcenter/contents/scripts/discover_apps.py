#!/usr/bin/env python3
"""Discover installed applications (XDG .desktop + $PATH) for YaoShu Control Center."""

import argparse
import json
import os
import re
import shlex
import shutil
import sys
from pathlib import Path

FIELD_CODE_RE = re.compile(r"(?<!%)%[fFuUdDnNickvm]")

SCREENSHOT_TEXT_PATTERNS = (
    "screenshot",
    "screen capture",
    "screengrab",
    "screenshooter",
    "captura de tela",
    "captura de ecr",
    "capturar tela",
    "capturar a tela",
    "snipping",
)

RECORD_TEXT_PATTERNS = (
    "screen record",
    "screen-record",
    "screencast",
    "screen cast",
    "desktop record",
    "gravação de tela",
    "gravacao de tela",
    "gravar tela",
    "gravar a tela",
    "gravador de tela",
    "obs studio",
    "gpu screen recorder",
    "simplescreenrecorder",
    "vokoscreen",
    "kooha",
    "kazam",
    "blue recorder",
)

KNOWN_SCREENSHOT_IDS = {
    "flameshot",
    "org.flameshot.flameshot",
    "ksnip",
    "org.ksnip.ksnip",
    "gnome-screenshot",
    "org.gnome.screenshot",
    "xfce4-screenshooter",
    "shutter",
    "screengrab",
    "deepin-screen-recorder",
    "satty",
}

KNOWN_RECORD_IDS = {
    "com.obsproject.studio",
    "obs",
    "com.dec05eba.gpu_screen_recorder",
    "gpu-screen-recorder-gtk",
    "gpu-screen-recorder-ui",
    "io.github.seadve.kooha",
    "kooha",
    "simplescreenrecorder",
    "vokoscreenng",
    "vokoscreen",
    "kazam",
    "peek",
    "com.uploadedlobster.peek",
    "sa.sy.bluerecorder",
    "blue-recorder",
    "deepin-screen-recorder",
}

KNOWN_SCREENSHOT_CLI = [
    ("flameshot", {"en": "Flameshot", "pt_BR": "Flameshot"}, "flameshot gui", "flameshot", {"en": "Screenshot tool with annotations", "pt_BR": "Captura de tela com anotações"}),
    ("ksnip", {"en": "Ksnip (Region)", "pt_BR": "Ksnip (Região)"}, "ksnip -r", "ksnip", {"en": "Screenshot tool", "pt_BR": "Ferramenta de captura de tela"}),
    ("gnome-screenshot", {"en": "GNOME Screenshot", "pt_BR": "GNOME Screenshot"}, "gnome-screenshot -i", "org.gnome.Screenshot", {"en": "Take screenshots", "pt_BR": "Captura de tela"}),
    ("xfce4-screenshooter", {"en": "Xfce Screenshooter", "pt_BR": "Xfce Screenshooter"}, "xfce4-screenshooter", "org.xfce.screenshooter", {"en": "Take screenshots", "pt_BR": "Captura de tela"}),
    ("shutter", {"en": "Shutter", "pt_BR": "Shutter"}, "shutter", "shutter", {"en": "Screenshot tool", "pt_BR": "Captura de tela"}),
    ("hyprshot", {"en": "Hyprshot (Region)", "pt_BR": "Hyprshot (Região)"}, "hyprshot -m region", "transform-crop-symbolic", {"en": "Wayland region screenshot", "pt_BR": "Captura de região Wayland"}),
    ("grimblast", {"en": "Grimblast (Region)", "pt_BR": "Grimblast (Região)"}, "grimblast copy area", "transform-crop-symbolic", {"en": "Wayland region screenshot", "pt_BR": "Captura de região Wayland"}),
    ("scrot", {"en": "Scrot (Selection)", "pt_BR": "Scrot (Seleção)"}, "scrot -s", "transform-crop-symbolic", {"en": "CLI screenshot utility", "pt_BR": "Captura de tela CLI"}),
]

KNOWN_RECORD_CLI = [
    ("obs", {"en": "OBS Studio", "pt_BR": "OBS Studio"}, "obs", "com.obsproject.Studio", {"en": "Screen recording and streaming", "pt_BR": "Gravação e transmissão de tela"}),
    ("gpu-screen-recorder-gtk", {"en": "GPU Screen Recorder", "pt_BR": "GPU Screen Recorder"}, "gpu-screen-recorder-gtk", "com.dec05eba.gpu_screen_recorder", {"en": "GPU-accelerated screen recorder", "pt_BR": "Gravador de tela acelerado por GPU"}),
    ("gpu-screen-recorder-ui", {"en": "GPU Screen Recorder", "pt_BR": "GPU Screen Recorder"}, "gpu-screen-recorder-ui", "com.dec05eba.gpu_screen_recorder", {"en": "GPU-accelerated screen recorder", "pt_BR": "Gravador de tela acelerado por GPU"}),
    ("kooha", {"en": "Kooha", "pt_BR": "Kooha"}, "kooha", "io.github.seadve.Kooha", {"en": "Simple screen recorder", "pt_BR": "Gravador de tela simples"}),
    ("simplescreenrecorder", {"en": "SimpleScreenRecorder", "pt_BR": "SimpleScreenRecorder"}, "simplescreenrecorder", "simplescreenrecorder", {"en": "Screen recorder", "pt_BR": "Gravador de tela"}),
    ("vokoscreenNG", {"en": "VokoscreenNG", "pt_BR": "VokoscreenNG"}, "vokoscreenNG", "vokoscreenNG", {"en": "Screen recorder", "pt_BR": "Gravador de tela"}),
    ("kazam", {"en": "Kazam", "pt_BR": "Kazam"}, "kazam", "kazam", {"en": "Screen recorder", "pt_BR": "Gravador de tela"}),
    ("peek", {"en": "Peek", "pt_BR": "Peek"}, "peek", "com.uploadedlobster.peek", {"en": "GIF/video screen recorder", "pt_BR": "Gravador de tela GIF/vídeo"}),
]

SPECTACLE_SHOT_PRESETS = {
    "en": [
        ("Spectacle (Region)", "spectacle -r", "Capture rectangular region"),
        ("Spectacle (Window)", "spectacle -g", "Capture active window"),
        ("Spectacle (Full screen)", "spectacle -f", "Capture full screen"),
    ],
    "pt_BR": [
        ("Spectacle (Região)", "spectacle -r", "Capturar região retangular"),
        ("Spectacle (Janela)", "spectacle -g", "Capturar janela ativa"),
        ("Spectacle (Tela inteira)", "spectacle -f", "Capturar tela inteira"),
    ],
}

SPECTACLE_RECORD_PRESETS = {
    "en": [
        ("Spectacle (Record region)", "spectacle -R r", "Record screen region"),
        ("Spectacle (Record screen)", "spectacle -R s", "Record full screen"),
        ("Spectacle (Record window)", "spectacle -R w", "Record window"),
    ],
    "pt_BR": [
        ("Spectacle (Gravar região)", "spectacle -R r", "Gravar região da tela"),
        ("Spectacle (Gravar tela)", "spectacle -R s", "Gravar tela inteira"),
        ("Spectacle (Gravar janela)", "spectacle -R w", "Gravar janela"),
    ],
}


def resolve_lang(lang_arg: str) -> str:
    if lang_arg in ("en", "pt_BR"):
        return lang_arg
    env_lang = os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or ""
    env_lang = env_lang.split(".", 1)[0].split("@", 1)[0].lower()
    return "pt_BR" if env_lang.startswith("pt") else "en"


def get_locale_keys(resolved_lang: str) -> list[str]:
    if resolved_lang == "pt_BR":
        return ["pt_BR", "pt"]
    return ["en_US", "en"]


def get_app_dirs() -> list[Path]:
    dirs: list[Path] = []
    home = Path.home()
    xdg_data_home = Path(os.environ.get("XDG_DATA_HOME", str(home / ".local/share")))
    candidates = [
        xdg_data_home / "applications",
        home / ".local/share/flatpak/exports/share/applications",
        Path("/var/lib/flatpak/exports/share/applications"),
    ]
    xdg_data_dirs = os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share")
    for base in xdg_data_dirs.split(":"):
        if base:
            candidates.append(Path(base) / "applications")
    # Ensure standard paths are always checked
    for fallback in (Path("/usr/local/share/applications"), Path("/usr/share/applications")):
        if fallback not in candidates:
            candidates.append(fallback)

    seen: set[str] = set()
    for p in candidates:
        key = str(p)
        if key not in seen and p.is_dir():
            seen.add(key)
            dirs.append(p)
    return dirs


def parse_desktop_entry(path: Path) -> dict[str, str]:
    entry: dict[str, str] = {}
    in_main = False
    try:
        with path.open("r", encoding="utf-8", errors="replace") as fh:
            for raw_line in fh:
                line = raw_line.strip()
                if not line or line.startswith("#"):
                    continue
                if line.startswith("[") and line.endswith("]"):
                    if line == "[Desktop Entry]":
                        in_main = True
                    elif in_main:
                        break
                    continue
                if not in_main or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                k = k.strip()
                if k not in entry:
                    entry[k] = v.strip()
    except OSError:
        return {}
    return entry


def localized(entry: dict[str, str], field: str, locales: list[str]) -> str:
    for loc in locales:
        val = entry.get(f"{field}[{loc}]", "").strip()
        if val:
            return val
    return entry.get(field, "").strip()


def clean_exec(raw_exec: str) -> str:
    cleaned = FIELD_CODE_RE.sub("", raw_exec)
    cleaned = cleaned.replace("%%", "%")
    try:
        tokens = shlex.split(cleaned)
    except ValueError:
        tokens = cleaned.split()
    return " ".join(shlex.quote(t) if (" " in t or "\t" in t) else t for t in tokens).strip()


def extract_binary(cmd: str) -> str:
    try:
        tokens = shlex.split(cmd)
    except ValueError:
        tokens = cmd.split()
    i = 0
    while i < len(tokens):
        tok = tokens[i]
        if tok == "env" or tok.endswith("/env"):
            i += 1
            continue
        if "=" in tok and not tok.startswith(("/", ".")):
            i += 1
            continue
        return tok
    return ""


def is_executable_available(binary: str) -> bool:
    if not binary:
        return False
    if "/" in binary:
        return os.path.isfile(binary) and os.access(binary, os.X_OK)
    return shutil.which(binary) is not None


def matches_any(text: str, patterns: tuple[str, ...]) -> bool:
    return any(p in text for p in patterns)


def discover(lang_arg: str = "auto") -> dict:
    resolved_lang = resolve_lang(lang_arg)
    locales = get_locale_keys(resolved_lang)
    app_dirs = get_app_dirs()

    desktop_apps: dict[str, dict] = {}
    for directory in app_dirs:
        try:
            entries = sorted(directory.glob("*.desktop"))
        except OSError:
            continue
        for desktop_file in entries:
            desktop_id = desktop_file.stem
            if desktop_id in desktop_apps:
                continue
            entry = parse_desktop_entry(desktop_file)
            if not entry:
                continue
            if entry.get("Type") != "Application":
                continue
            if entry.get("Hidden", "").lower() == "true":
                continue
            if entry.get("NoDisplay", "").lower() == "true":
                continue

            try_exec = entry.get("TryExec", "").strip()
            if try_exec and not is_executable_available(try_exec):
                continue

            cmd = clean_exec(entry.get("Exec", ""))
            if not cmd:
                continue
            binary = extract_binary(cmd)
            if not is_executable_available(binary):
                continue

            name = localized(entry, "Name", locales)
            if not name:
                continue
            comment = localized(entry, "Comment", locales) or localized(entry, "GenericName", locales)
            icon = entry.get("Icon", "").strip() or "application-x-executable"

            searchable = " ".join([
                desktop_id,
                name,
                entry.get("Name", ""),
                entry.get("GenericName", ""),
                localized(entry, "GenericName", locales),
                entry.get("Comment", ""),
                comment,
                entry.get("Keywords", ""),
                localized(entry, "Keywords", locales),
                entry.get("Categories", ""),
                os.path.basename(binary),
            ]).lower()

            desktop_apps[desktop_id] = {
                "desktopId": desktop_id,
                "label": name,
                "cmd": cmd,
                "icon": icon,
                "comment": comment,
                "binary": os.path.basename(binary).lower(),
                "searchable": searchable,
            }

    screenshot_items: list[dict] = []
    record_items: list[dict] = []
    seen_shot_cmds: set[str] = set()
    seen_shot_bins: set[str] = set()
    seen_rec_cmds: set[str] = set()
    seen_rec_bins: set[str] = set()

    def add_shot(label: str, cmd: str, icon: str, comment: str, binary: str = "") -> None:
        key = cmd.strip()
        if not key or key in seen_shot_cmds:
            return
        seen_shot_cmds.add(key)
        if binary:
            seen_shot_bins.add(binary.lower())
        screenshot_items.append({
            "label": label,
            "cmd": key,
            "icon": icon or "transform-crop-symbolic",
            "comment": comment or "",
        })

    def add_rec(label: str, cmd: str, icon: str, comment: str, binary: str = "") -> None:
        key = cmd.strip()
        if not key or key in seen_rec_cmds:
            return
        seen_rec_cmds.add(key)
        if binary:
            seen_rec_bins.add(binary.lower())
        record_items.append({
            "label": label,
            "cmd": key,
            "icon": icon or "camera-video-symbolic",
            "comment": comment or "",
        })

    # 1. Spectacle presets when Spectacle is installed
    if shutil.which("spectacle"):
        spec_app = desktop_apps.get("org.kde.spectacle")
        spec_icon = spec_app["icon"] if spec_app else "spectacle"
        for label, cmd, comment in SPECTACLE_SHOT_PRESETS.get(resolved_lang, SPECTACLE_SHOT_PRESETS["en"]):
            add_shot(label, cmd, spec_icon, comment, "spectacle")
        for label, cmd, comment in SPECTACLE_RECORD_PRESETS.get(resolved_lang, SPECTACLE_RECORD_PRESETS["en"]):
            add_rec(label, cmd, spec_icon, comment, "spectacle")

    # 2. Installed .desktop apps matching screenshot / screen recording
    sorted_apps = sorted(desktop_apps.values(), key=lambda a: a["label"].casefold())
    for app in sorted_apps:
        did = app["desktopId"].lower()
        if did == "org.kde.spectacle":
            continue
        bname = app["binary"]
        text = app["searchable"]

        if did in KNOWN_SCREENSHOT_IDS or bname in KNOWN_SCREENSHOT_IDS or matches_any(text, SCREENSHOT_TEXT_PATTERNS):
            cmd = "flameshot gui" if bname == "flameshot" else app["cmd"]
            add_shot(app["label"], cmd, app["icon"], app["comment"], bname)

        if did in KNOWN_RECORD_IDS or bname in KNOWN_RECORD_IDS or matches_any(text, RECORD_TEXT_PATTERNS):
            add_rec(app["label"], app["cmd"], app["icon"], app["comment"], bname)

    # 3. Fallback CLI tools in $PATH that may not ship a .desktop file
    for binary, labels, cmd, icon, comments in KNOWN_SCREENSHOT_CLI:
        if binary.lower() not in seen_shot_bins and shutil.which(binary):
            lbl = labels.get(resolved_lang, labels["en"])
            cmt = comments.get(resolved_lang, comments["en"])
            add_shot(lbl, cmd, icon, cmt, binary)

    for binary, labels, cmd, icon, comments in KNOWN_RECORD_CLI:
        if binary.lower() not in seen_rec_bins and shutil.which(binary):
            lbl = labels.get(resolved_lang, labels["en"])
            cmt = comments.get(resolved_lang, comments["en"])
            add_rec(lbl, cmd, icon, cmt, binary)

    # 4. Complete list of installed applications for "Other..." / "Outro..."
    all_items: list[dict] = []
    seen_all: set[tuple[str, str]] = set()
    for app in sorted_apps:
        dedup_key = (app["label"].casefold(), app["cmd"])
        if dedup_key in seen_all:
            continue
        seen_all.add(dedup_key)
        all_items.append({
            "label": app["label"],
            "cmd": app["cmd"],
            "icon": app["icon"],
            "comment": app["comment"],
        })

    return {
        "screenshot": screenshot_items,
        "record": record_items,
        "all": all_items,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Discover installed applications for YaoShu Control Center.")
    parser.add_argument(
        "--lang",
        default="auto",
        choices=("auto", "en", "pt_BR"),
        help="Target language for labels and .desktop localized fields (default: auto).",
    )
    args, _ = parser.parse_known_args()
    try:
        payload = discover(args.lang)
    except Exception as exc:  # pragma: no cover
        sys.stderr.write(f"discover_apps error: {exc}\n")
        payload = {"screenshot": [], "record": [], "all": []}
    sys.stdout.write(json.dumps(payload, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
