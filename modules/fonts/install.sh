#!/usr/bin/env bash
# ==============================================================================
# Módulo: fonts
# Tipografia base do my-yao-shu (JetBrains Mono, Nerd Fonts e Roboto)
# ==============================================================================

set -euo pipefail

FONT_PKGS=(
    ttf-jetbrains-mono
    ttf-jetbrains-mono-nerd
    ttf-roboto
)

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções:
  -h, --help    Exibe esta ajuda.
EOF
}

for arg in "$@"; do
    case "$arg" in
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "[ERRO] Opção desconhecida: $arg" >&2
            usage >&2
            exit 1
            ;;
    esac
done

echo "==> [fonts] Verificando e instalando fontes base..."

MISSING_PKGS=()
for pkg in "${FONT_PKGS[@]}"; do
    if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
        MISSING_PKGS+=("$pkg")
    fi
done

if [ "${#MISSING_PKGS[@]}" -gt 0 ]; then
    PRIV_CMD="${YAOSHU_PRIV_CMD:-sudo}"
    echo "  -> Instalando via pacman ($PRIV_CMD): ${MISSING_PKGS[*]}"
    "$PRIV_CMD" pacman -S --needed --noconfirm "${MISSING_PKGS[@]}"
else
    echo "  -> Todas as fontes base já estão instaladas."
fi

if command -v fc-cache >/dev/null 2>&1; then
    echo "  -> Atualizando cache de fontes (fc-cache)..."
    fc-cache -f >/dev/null 2>&1 || true
fi

echo "==> [fonts] Concluído!"
