#!/usr/bin/env bash
# ==============================================================================
# Módulo: terminal-kitty
# Emulador de terminal Kitty — my-yao-shu (temas Poison | Herb | Jade solid/glass)
# ==============================================================================

set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FILES_DIR="$MODULE_DIR/files"

THEME="poison"
SURFACE="solid"
MODE="backup"
SKIP_PACKAGES=false
SKIP_DEFAULT_TERMINAL=false

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --theme poison|herb|jade  Define o tema inicial do Kitty (padrão: poison).
  --surface solid|glass     Define a opacidade inicial do Kitty (padrão: solid).
  --backup                  (Padrão) Salva backup .bak.<timestamp> antes de substituir arquivos que diferem.
  --overwrite               Sobrescreve arquivos existentes em ~/.config/kitty/ sem criar backup.
  --skip-packages           Pula a instalação do pacote kitty via pacman.
  --skip-default-terminal   Não altera o terminal padrão no KDE Plasma (kdeglobals).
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
        --surface=*)
            SURFACE="${1#*=}"
            shift
            ;;
        --surface)
            if [ $# -lt 2 ]; then
                echo "[ERRO] --surface requer um valor (solid ou glass)." >&2
                usage >&2
                exit 1
            fi
            SURFACE="$2"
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
        --skip-packages)
            SKIP_PACKAGES=true
            shift
            ;;
        --skip-default-terminal)
            SKIP_DEFAULT_TERMINAL=true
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
    poison|herb|jade) ;;
    *)
        echo "[ERRO] Valor inválido para --theme: '$THEME' (use 'poison', 'herb' ou 'jade')." >&2
        usage >&2
        exit 1
        ;;
esac

case "$SURFACE" in
    solid|glass) ;;
    *)
        echo "[ERRO] Valor inválido para --surface: '$SURFACE' (use 'solid' ou 'glass')." >&2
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

echo "==> [terminal-kitty] Configurando emulador de terminal Kitty (theme=$THEME, surface=$SURFACE)..."

if [ "$SKIP_PACKAGES" = false ]; then
    if ! pacman -Qi kitty >/dev/null 2>&1; then
        PRIV_CMD="${YAOSHU_PRIV_CMD:-sudo}"
        echo "  -> Instalando kitty via pacman ($PRIV_CMD)..."
        "$PRIV_CMD" pacman -S --needed --noconfirm kitty
    else
        echo "  -> Pacote 'kitty' já está instalado."
    fi
fi

if ! command -v zsh >/dev/null 2>&1; then
    echo "  [AVISO] 'zsh' não encontrado. O kitty.conf usa 'shell zsh'; instale o módulo 'shell-zsh' para funcionamento completo."
fi

KITTY_SRC="$FILES_DIR/.config/kitty"
KITTY_DST="$HOME/.config/kitty"

install_file "$KITTY_SRC/kitty.conf" "$KITTY_DST/kitty.conf"
install_file "$KITTY_SRC/smart_copy.py" "$KITTY_DST/smart_copy.py"

# Instalar os 6 arquivos de tema em ~/.config/kitty/themes/
for pal in poison herb jade; do
    install_file "$KITTY_SRC/themes/yaoshu-${pal}.conf" "$KITTY_DST/themes/yaoshu-${pal}.conf"
    install_file "$KITTY_SRC/themes/yaoshu-${pal}_glass.conf" "$KITTY_DST/themes/yaoshu-${pal}_glass.conf"
done

# Gerar ~/.config/kitty/current-theme.conf conforme --theme e --surface
if [ "$SURFACE" = "glass" ]; then
    SELECTED_THEME="$KITTY_SRC/themes/yaoshu-${THEME}_glass.conf"
else
    SELECTED_THEME="$KITTY_SRC/themes/yaoshu-${THEME}.conf"
fi
install_file "$SELECTED_THEME" "$KITTY_DST/current-theme.conf"

# Recarregar instâncias abertas do Kitty caso existam
pkill -USR1 kitty 2>/dev/null || true

# Limpar backgrounds legados caso existam
if [ -d "$KITTY_DST/backgrounds" ]; then
    rm -rf "$KITTY_DST/backgrounds"
    echo "  [✓] Removido diretório legado ~/.config/kitty/backgrounds"
fi

if [ "$SKIP_DEFAULT_TERMINAL" = false ] && command -v kwriteconfig6 >/dev/null 2>&1; then
    echo "  -> Definindo Kitty como terminal padrão do KDE Plasma..."
    kwriteconfig6 --file kdeglobals --group General --key TerminalApplication "kitty"
    kwriteconfig6 --file kdeglobals --group General --key TerminalService "kitty.desktop"
fi

echo "==> [terminal-kitty] Concluído!"
