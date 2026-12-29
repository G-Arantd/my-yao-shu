#!/usr/bin/env bash
# ==============================================================================
# Módulo: plasma-wallpaper
# Papéis de parede my-yao-shu (QHD e UltraWide para Poison | Herb | Jade)
# na Área de Trabalho e Tela de Bloqueio (sem sudo)
# ==============================================================================

set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FILES_DIR="$MODULE_DIR/files/YaoShu"
WALLPAPERS_DST="$HOME/.local/share/wallpapers/YaoShu"

THEME="poison"
MODE="backup"
WITH_LOGIN_SCREEN=false
SKIP_APPLY=false

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --theme poison|herb|jade  Define o tema de papel de parede a aplicar (padrão: poison).
  --backup                  (Padrão) Salva backup .bak.<timestamp> antes de substituir arquivos que diferem.
  --overwrite               Substitui arquivos existentes sem criar backup.
  --with-login-screen       Executa também submodules/login-screen.sh (requer sudo) para a Tela de Login.
  --skip-apply              Copia os papéis de parede e configura kscreenlockerrc sem aplicar ao vivo na Área de Trabalho.
  -h, --help                Exibe esta ajuda.
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --theme=*)
            THEME="${1#*=}"
            shift
            ;;
        --theme)
            if [ $# -lt 2 ]; then
                echo "[ERRO] --theme requer um valor (poison, herb ou jade)." >&2
                usage >&2
                exit 1
            fi
            THEME="$2"
            shift 2
            ;;
        --backup)
            MODE="backup"
            shift
            ;;
        --overwrite)
            MODE="overwrite"
            shift
            ;;
        --with-login-screen)
            WITH_LOGIN_SCREEN=true
            shift
            ;;
        --skip-apply)
            SKIP_APPLY=true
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

case "$THEME" in
    poison) CAP="Poison" ;;
    herb)   CAP="Herb" ;;
    jade)   CAP="Jade" ;;
    *)
        echo "[ERRO] Valor inválido para --theme: '$THEME' (use 'poison', 'herb' ou 'jade')." >&2
        usage >&2
        exit 1
        ;;
esac

install_file() {
    local src="$1"
    local dst="$2"
    mkdir -p "$(dirname "$dst")"

    if [ -f "$dst" ] && cmp -s "$src" "$dst"; then
        echo "  [=] Já sincronizado: $dst"
        return 0
    fi

    if [ -f "$dst" ] && [ "$MODE" = "backup" ]; then
        local bak="${dst}.bak.$(date +%Y%m%d%H%M%S)"
        cp -a "$dst" "$bak"
        echo "  [i] Backup salvo em: $bak"
    fi

    cp -a "$src" "$dst"
    echo "  [✓] Instalado ($MODE): $dst"
}

json_escape() {
    local s="$1"
    s="${s//\\/\\\\}"
    s="${s//\"/\\\"}"
    printf '%s' "$s"
}

echo "==> [plasma-wallpaper] Instalando papéis de parede my-yao-shu (ativo: ${CAP})..."

# 1. Instalar todos os 6 PNGs (QHD e UltraWide para Poison, Herb e Jade)
for res in QHD UltraWide; do
    for pal in Poison Herb Jade; do
        wp_name="${res}-${pal}.png"
        wp_src="$FILES_DIR/$wp_name"
        if [ ! -f "$wp_src" ]; then
            echo "[ERRO] Arquivo de papel de parede não encontrado: $wp_src" >&2
            exit 1
        fi
        install_file "$wp_src" "$WALLPAPERS_DST/$wp_name"
    done
done

WP_QHD="$WALLPAPERS_DST/QHD-${CAP}.png"
WP_UW="$WALLPAPERS_DST/UltraWide-${CAP}.png"

# 2. Aplicar automaticamente UltraWide (>= 2.0) e QHD (demais telas) na Área de Trabalho
if [ "$SKIP_APPLY" = false ]; then
    if [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ] && command -v qdbus6 >/dev/null 2>&1; then
        echo "  -> Aplicando UltraWide-${CAP}.png (>= 2.0) e QHD-${CAP}.png nas telas via PlasmaShell..."
        WP_QHD_JS="$(json_escape "$WP_QHD")"
        WP_UW_JS="$(json_escape "$WP_UW")"
        JS_SCRIPT=$(cat <<EOF
var allDesktops = desktops();
for (var i = 0; i < allDesktops.length; i++) {
    var d = allDesktops[i];
    var g = screenGeometry(d.screen);
    var isUltraWide = (g && g.height > 0 && (g.width / g.height) >= 2.0);
    var img = isUltraWide ? "file://${WP_UW_JS}" : "file://${WP_QHD_JS}";
    d.wallpaperPlugin = "org.kde.image";
    d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    d.writeConfig("Image", img);
}
EOF
)
        qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$JS_SCRIPT" >/dev/null 2>&1 || true
    elif [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ] && command -v plasma-apply-wallpaperimage >/dev/null 2>&1; then
        echo "  -> Aplicando QHD-${CAP}.png na Área de Trabalho (fallback plasma-apply-wallpaperimage)..."
        plasma-apply-wallpaperimage "$WP_QHD" >/dev/null 2>&1 || true
    else
        echo "  [i] Sessão gráfica ou qdbus6 indisponível; papéis de parede copiados sem aplicação ao vivo."
    fi
fi

# 3. Configurar Tela de Bloqueio (kscreenlockerrc)
if command -v kwriteconfig6 >/dev/null 2>&1; then
    CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
    LOCKER_CFG="$CONFIG_DIR/kscreenlockerrc"
    LOCKER_URI="file://$WP_QHD"

    need_locker_write=true
    if [ -f "$LOCKER_CFG" ] && command -v kreadconfig6 >/dev/null 2>&1; then
        cur_img="$(kreadconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image 2>/dev/null || true)"
        cur_prev="$(kreadconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key PreviewImage 2>/dev/null || true)"
        if [ "$cur_img" = "$LOCKER_URI" ] && [ "$cur_prev" = "$LOCKER_URI" ]; then
            need_locker_write=false
        fi
    fi

    if [ "$need_locker_write" = true ]; then
        if [ -f "$LOCKER_CFG" ] && [ "$MODE" = "backup" ]; then
            bak="${LOCKER_CFG}.bak.$(date +%Y%m%d%H%M%S)"
            cp -a "$LOCKER_CFG" "$bak"
            echo "  [i] Backup salvo em: $bak"
        fi
        echo "  -> Configurando QHD-${CAP}.png na Tela de Bloqueio (kscreenlockerrc)..."
        kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "$LOCKER_URI"
        kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key PreviewImage "$LOCKER_URI"
        echo "  [✓] Configurado: kscreenlockerrc"
    else
        echo "  [=] Já sincronizado: kscreenlockerrc"
    fi
else
    echo "  [AVISO] 'kwriteconfig6' não encontrado; pulando configuração da Tela de Bloqueio (kscreenlockerrc)."
fi

if [ "$WITH_LOGIN_SCREEN" = true ]; then
    echo "  -> Invocando submódulo de Tela de Login (requer sudo)..."
    "$MODULE_DIR/submodules/login-screen.sh" --theme "$THEME" "--$MODE"
fi

echo "==> [plasma-wallpaper] Concluído!"
