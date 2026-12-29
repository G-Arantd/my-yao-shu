#!/usr/bin/env bash
# ==============================================================================
# Submódulo: keyboard-us-br / third-party-apps-compat
# Compatibilidade opcional para aplicativos de terceiros (Chromium/Electron/PWAs)
# sob Wayland — garante leitura de ~/.XCompose (ç) sem sobrescrever flags
# existentes e sem manter arquivos .desktop estáticos no repositório.
# ==============================================================================

set -euo pipefail

OZONE_FLAG="--ozone-platform=x11"
USER_APPS_DIR="$HOME/.local/share/applications"
SYS_APPS_DIR="/usr/share/applications"
UPDATED_DESKTOP=false

usage() {
    cat <<'EOF'
Uso: third-party-apps-compat.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --auto                    Aplica electron-flags, detecta apps Chromium/Electron
                            instalados em /usr/share/applications e corrige PWAs.
  --electron-flags          Garante --ozone-platform=x11 em ~/.config/electron-flags.conf.
  --flags <arquivo>         Garante --ozone-platform=x11 em ~/.config/<arquivo>
                            (ex.: --flags brave-flags.conf).
  --desktop <nome.desktop>  Gera/atualiza override dinâmico em ~/.local/share/applications/
                            a partir do .desktop atual em /usr/share/applications/.
  --pwa                     Corrige lançadores PWA (Brave/Chromium) em
                            ~/.local/share/applications/ para evitar o bug ç -> ć.
  -h, --help                Exibe esta ajuda.
EOF
}

# Insere uma flag em ~/.config/<arquivo> de forma não-destrutiva e idempotente
ensure_flag_file() {
    local filename="$1"
    local target="$HOME/.config/$filename"
    mkdir -p "$HOME/.config"

    if [ -f "$target" ] && grep -qxF -- "$OZONE_FLAG" "$target"; then
        echo "  [=] Flag já presente em ~/.config/$filename"
        return 0
    fi

    if [ -f "$target" ] && [ -s "$target" ]; then
        # Garante quebra de linha antes de acrescentar se o arquivo não terminar com LF
        if [ "$(tail -c 1 "$target" | wc -l)" -eq 0 ]; then
            printf '\n' >> "$target"
        fi
    fi

    printf '%s\n' "$OZONE_FLAG" >> "$target"
    echo "  [✓] Flag adicionada (não-destrutiva): ~/.config/$filename"
}

# Injeta --ozone-platform=x11 nas linhas Exec= de um .desktop de forma idempotente
patch_desktop_exec() {
    local desktop_file="$1"
    local tmp_file
    tmp_file="$(mktemp)"
    local changed=false

    while IFS= read -r line || [ -n "$line" ]; do
        if [[ "$line" == Exec=* ]] && [[ "$line" != *"--ozone-platform="* ]]; then
            local val="${line#Exec=}"
            if [[ "$val" == "/opt/brave-bin/brave "* ]]; then
                line="Exec=brave ${OZONE_FLAG} ${val#/opt/brave-bin/brave }"
            elif [[ "$val" == \"*\"* ]]; then
                local rest="${val#\"}"
                local bin="\"${rest%%\"*}\""
                local args="${rest#*\"}"
                line="Exec=${bin} ${OZONE_FLAG}${args}"
            elif [[ "$val" == *" "* ]]; then
                local bin="${val%% *}"
                local args="${val#* }"
                line="Exec=${bin} ${OZONE_FLAG} ${args}"
            else
                line="Exec=${val} ${OZONE_FLAG}"
            fi
            changed=true
        fi
        printf '%s\n' "$line" >> "$tmp_file"
    done < "$desktop_file"

    if [ "$changed" = true ]; then
        mv "$tmp_file" "$desktop_file"
        chmod 644 "$desktop_file"
        UPDATED_DESKTOP=true
        return 0
    fi

    rm -f "$tmp_file"
    return 1
}

# Gera override dinâmico a partir do .desktop real instalado no sistema
apply_dynamic_desktop_override() {
    local app_desktop="$1"
    local src="$SYS_APPS_DIR/$app_desktop"
    local dst="$USER_APPS_DIR/$app_desktop"

    if [ ! -f "$src" ]; then
        echo "  [-] Não instalado (ignorado): $app_desktop"
        return 0
    fi

    mkdir -p "$USER_APPS_DIR"
    cp -f "$src" "$dst"
    chmod 644 "$dst"

    if patch_desktop_exec "$dst"; then
        echo "  [✓] Override dinâmico aplicado: $app_desktop"
    else
        echo "  [=] Override já contém --ozone-platform: $app_desktop"
    fi
}

# Corrige PWAs do Brave/Chromium existentes em ~/.local/share/applications/
patch_existing_pwas() {
    if [ ! -d "$USER_APPS_DIR" ]; then
        echo "  [-] Nenhum diretório ~/.local/share/applications encontrado."
        return 0
    fi

    local found=0
    local patched=0
    shopt -s nullglob
    for pwa in "$USER_APPS_DIR"/brave-*.desktop "$USER_APPS_DIR"/chrome-*.desktop "$USER_APPS_DIR"/chromium-*.desktop "$USER_APPS_DIR"/vivaldi-*.desktop; do
        # Ignora o lançador principal do navegador (PWAs contêm --app-id= ou --app=)
        if ! grep -qE '^Exec=.*(--app-id=|--app=)' "$pwa" 2>/dev/null; then
            continue
        fi
        found=$((found + 1))
        if patch_desktop_exec "$pwa"; then
            echo "  [✓] PWA corrigido: $(basename "$pwa")"
            patched=$((patched + 1))
        else
            echo "  [=] PWA já corrigido: $(basename "$pwa")"
        fi
    done
    shopt -u nullglob

    if [ "$found" -eq 0 ]; then
        echo "  [-] Nenhum lançador PWA Chromium/Brave encontrado."
    elif [ "$patched" -eq 0 ]; then
        echo "  [=] Todos os $found PWA(s) já estavam configurados."
    fi
}

# Modo automático agnóstico: aplica apenas nos apps realmente instalados
run_auto() {
    echo "==> [third-party-apps-compat] Executando detecção automática de apps Chromium/Electron..."
    ensure_flag_file "electron-flags.conf"

    # Formato: "<desktop_em_/usr/share/applications>:<arquivo_flags_opcional>"
    local known_apps=(
        "brave-browser.desktop:brave-flags.conf"
        "chromium.desktop:chromium-flags.conf"
        "google-chrome.desktop:chrome-flags.conf"
        "vivaldi-stable.desktop:vivaldi-flags.conf"
        "code.desktop:code-flags.conf"
        "codium.desktop:codium-flags.conf"
        "discord.desktop:"
        "obsidian.desktop:obsidian-flags.conf"
        "spotify.desktop:"
    )

    for entry in "${known_apps[@]}"; do
        local desktop="${entry%%:*}"
        local flagfile="${entry#*:}"
        if [ -f "$SYS_APPS_DIR/$desktop" ]; then
            apply_dynamic_desktop_override "$desktop"
            if [ -n "$flagfile" ]; then
                ensure_flag_file "$flagfile"
            fi
        fi
    done

    patch_existing_pwas
}

if [ $# -eq 0 ]; then
    usage
    exit 0
fi

while [ $# -gt 0 ]; do
    case "$1" in
        --auto)
            run_auto
            shift
            ;;
        --electron-flags)
            ensure_flag_file "electron-flags.conf"
            shift
            ;;
        --flags)
            if [ $# -lt 2 ]; then
                echo "[ERRO] --flags requer um nome de arquivo (ex.: brave-flags.conf)." >&2
                exit 1
            fi
            ensure_flag_file "$2"
            shift 2
            ;;
        --desktop)
            if [ $# -lt 2 ]; then
                echo "[ERRO] --desktop requer um nome de arquivo .desktop (ex.: code.desktop)." >&2
                exit 1
            fi
            apply_dynamic_desktop_override "$2"
            shift 2
            ;;
        --pwa)
            patch_existing_pwas
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "[ERRO] Opção desconhecida: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

if [ "$UPDATED_DESKTOP" = true ] && command -v kbuildsycoca6 >/dev/null 2>&1; then
    echo "  -> Atualizando cache de aplicativos (kbuildsycoca6)..."
    kbuildsycoca6 >/dev/null 2>&1 || true
fi

echo "==> [third-party-apps-compat] Concluído!"
