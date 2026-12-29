#!/usr/bin/env bash
# ==============================================================================
# Submódulo: plasma-wallpaper / login-screen (my-yao-shu)
# Configura QHD-<Theme>.png na Tela de Login (plasma-login-manager / SDDM Breeze)
# Etapa isolada que requer privilégios administrativos (sudo).
# ==============================================================================

set -euo pipefail

SUBMODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODULE_DIR="$(cd "$SUBMODULE_DIR/.." && pwd)"

THEME="poison"
MODE="backup"

usage() {
    cat <<'EOF'
Uso: login-screen.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo; requer sudo):
  --theme poison|herb|jade  Define o tema do papel de parede da Tela de Login (padrão: poison).
  --backup                  (Padrão) Salva backup .bak.<timestamp> antes de substituir arquivos existentes.
  --overwrite               Substitui arquivos existentes sem criar backup.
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

WALLPAPER_NAME="QHD-${CAP}.png"
WALLPAPER_SRC="$MODULE_DIR/files/YaoShu/$WALLPAPER_NAME"
WALLPAPER_SYS_DST="/usr/share/wallpapers/YaoShu/$WALLPAPER_NAME"

if [ ! -f "$WALLPAPER_SRC" ]; then
    echo "[ERRO] Arquivo de papel de parede não encontrado: $WALLPAPER_SRC" >&2
    exit 1
fi

echo "==> [plasma-wallpaper/login-screen] Configurando ${WALLPAPER_NAME} (my-yao-shu) na Tela de Login (sudo)..."

# 1. Instalar imagem em caminho acessível pelo gerenciador de login
if [ -f "$WALLPAPER_SYS_DST" ] && cmp -s "$WALLPAPER_SRC" "$WALLPAPER_SYS_DST"; then
    echo "  [=] Já sincronizado: $WALLPAPER_SYS_DST"
else
    if [ -f "$WALLPAPER_SYS_DST" ] && [ "$MODE" = "backup" ]; then
        bak="${WALLPAPER_SYS_DST}.bak.$(date +%Y%m%d%H%M%S)"
        sudo cp -a "$WALLPAPER_SYS_DST" "$bak"
        echo "  [i] Backup salvo em: $bak"
    fi
    sudo install -Dm644 "$WALLPAPER_SRC" "$WALLPAPER_SYS_DST"
    echo "  [✓] Instalado ($MODE): $WALLPAPER_SYS_DST"
fi

CONFIGURED_ANY=false

# 2. Suporte ao Plasma Login Manager (KDE Plasma 6 moderno)
if [ -d "/var/lib/plasmalogin" ] || [ -f "/etc/plasmalogin.conf" ] || command -v plasmalogin >/dev/null 2>&1; then
    if ! command -v kwriteconfig6 >/dev/null 2>&1; then
        echo "[ERRO] 'kwriteconfig6' não encontrado para atualizar /etc/plasmalogin.conf." >&2
        exit 1
    fi

    if [ "$MODE" = "backup" ] && [ -f "/etc/plasmalogin.conf" ]; then
        bak="/etc/plasmalogin.conf.bak.$(date +%Y%m%d%H%M%S)"
        sudo cp -a /etc/plasmalogin.conf "$bak"
        echo "  [i] Backup salvo em: $bak"
    fi

    echo "  -> Configurando /etc/plasmalogin.conf via kwriteconfig6..."
    sudo kwriteconfig6 --file /etc/plasmalogin.conf --group Greeter --key wallpaperPluginId "org.kde.image"
    sudo kwriteconfig6 --file /etc/plasmalogin.conf --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "file://$WALLPAPER_SYS_DST"
    echo "  [✓] Configurado ($MODE): /etc/plasmalogin.conf"
    CONFIGURED_ANY=true
fi

# 3. Fallback retrocompatível para SDDM Breeze
if [ -d "/usr/share/sddm/themes/breeze" ]; then
    SDDM_CONF="/usr/share/sddm/themes/breeze/theme.conf.user"
    if [ -f "$SDDM_CONF" ] && printf '[General]\nbackground=%s\ntype=image\n' "$WALLPAPER_SYS_DST" | cmp -s - "$SDDM_CONF"; then
        echo "  [=] Já sincronizado: $SDDM_CONF"
    else
        if [ -f "$SDDM_CONF" ] && [ "$MODE" = "backup" ]; then
            bak="${SDDM_CONF}.bak.$(date +%Y%m%d%H%M%S)"
            sudo cp -a "$SDDM_CONF" "$bak"
            echo "  [i] Backup salvo em: $bak"
        fi
        printf '[General]\nbackground=%s\ntype=image\n' "$WALLPAPER_SYS_DST" | sudo tee "$SDDM_CONF" >/dev/null
        sudo chmod 644 "$SDDM_CONF"
        echo "  [✓] Configurado ($MODE): $SDDM_CONF"
    fi
    CONFIGURED_ANY=true
fi

if [ "$CONFIGURED_ANY" = false ]; then
    echo "  [AVISO] Nenhum gerenciador de login suportado (plasma-login-manager ou SDDM Breeze) foi detectado."
fi

echo "==> [plasma-wallpaper/login-screen] Concluído!"
