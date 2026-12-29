#!/usr/bin/env bash
# ==============================================================================
# Módulo: shell-zsh
# Shell Zsh nativo (sem Oh My Zsh) + utilitários base (wl-clipboard, tldr)
# ==============================================================================

set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FILES_DIR="$MODULE_DIR/files"

MODE="backup"
SKIP_PACKAGES=false
SET_DEFAULT_SHELL=false

SHELL_PKGS=(
    zsh
    wl-clipboard
    tldr
)

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --backup              (Padrão) Salva backup .bak.<timestamp> antes de substituir ~/.zshrc se diferir.
  --overwrite           Sobrescreve ~/.zshrc diretamente sem criar backup.
  --skip-packages       Pula a instalação de pacotes via pacman.
  --set-default-shell   Altera o shell de login do usuário para /usr/bin/zsh (chsh).
  -h, --help            Exibe esta ajuda.
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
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
        --set-default-shell)
            SET_DEFAULT_SHELL=true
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

echo "==> [shell-zsh] Configurando Zsh nativo e utilitários..."

if [ "$SKIP_PACKAGES" = false ]; then
    MISSING_PKGS=()
    for pkg in "${SHELL_PKGS[@]}"; do
        if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
            MISSING_PKGS+=("$pkg")
        fi
    done

    if [ "${#MISSING_PKGS[@]}" -gt 0 ]; then
        PRIV_CMD="${YAOSHU_PRIV_CMD:-sudo}"
        echo "  -> Instalando via pacman ($PRIV_CMD): ${MISSING_PKGS[*]}"
        "$PRIV_CMD" pacman -S --needed --noconfirm "${MISSING_PKGS[@]}"
    else
        echo "  -> Todos os pacotes do módulo shell-zsh já estão instalados."
    fi
fi

install_file "$FILES_DIR/.zshrc" "$HOME/.zshrc"

if [ "$SET_DEFAULT_SHELL" = true ]; then
    if [ -x /usr/bin/zsh ]; then
        echo "  -> Alterando shell de login para /usr/bin/zsh..."
        chsh -s /usr/bin/zsh
    else
        echo "  [AVISO] /usr/bin/zsh não encontrado; não foi possível executar chsh." >&2
    fi
fi

echo "==> [shell-zsh] Concluído!"
