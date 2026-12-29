#!/usr/bin/env bash
# ==============================================================================
# Módulo: plasma-systemtray (my-yao-shu)
# Compila e empacota o applet C++/QML org.yaoshu.systemtray (PKGBUILD / pacman)
# ==============================================================================

set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

BUILD_ONLY=false
SKIP_DEPS=false
NO_RESTART=false

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --build-only     Apenas compila e valida o pacote sem instalar via pacman.
  --skip-deps      Não instala cmake, ninja e extra-cmake-modules via pacman.
  --no-restart     Não reinicia plasma-plasmashell.service após instalar.
  -h, --help       Exibe esta ajuda.
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --build-only)
            BUILD_ONLY=true
            shift
            ;;
        --skip-deps)
            SKIP_DEPS=true
            shift
            ;;
        --no-restart)
            NO_RESTART=true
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

echo "==> [plasma-systemtray] Preparando build de org.yaoshu.systemtray..."

if [ "$SKIP_DEPS" = false ]; then
    MISSING_BUILD=()
    for pkg in cmake ninja extra-cmake-modules; do
        if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
            MISSING_BUILD+=("$pkg")
        fi
    done
    if [ ${#MISSING_BUILD[@]} -gt 0 ]; then
        PRIV_CMD="${YAOSHU_PRIV_CMD:-sudo}"
        echo "  -> Instalando dependências de build via pacman ($PRIV_CMD): ${MISSING_BUILD[*]}"
        "$PRIV_CMD" pacman -S --needed --noconfirm "${MISSING_BUILD[@]}"
    fi
fi

STAGE_DIR="$(mktemp -d /tmp/yaoshu-systemtray-pkg.XXXXXX)"
cleanup() {
    rm -rf "$STAGE_DIR"
}
trap cleanup EXIT

cp -a "$MODULE_DIR/PKGBUILD" "$STAGE_DIR/"
cp -a "$MODULE_DIR/applet" "$STAGE_DIR/"

echo "  -> Compilando pacote Arch Linux (makepkg) em $STAGE_DIR..."
(
    cd "$STAGE_DIR"
    makepkg -f --noconfirm
)

PKG_FILE="$(find "$STAGE_DIR" -maxdepth 1 -type f -name 'yaoshu-systemtray-*.pkg.tar.*' | head -n 1)"
if [ -z "$PKG_FILE" ]; then
    echo "[ERRO] Pacote compilado não encontrado em $STAGE_DIR." >&2
    exit 1
fi
echo "  [✓] Pacote gerado: $(basename "$PKG_FILE")"

if [ "$BUILD_ONLY" = true ]; then
    echo "  [i] --build-only ativo; instalação via pacman ignorada."
    exit 0
fi

PRIV_CMD="${YAOSHU_PRIV_CMD:-sudo}"
echo "  -> Instalando pacote via pacman ($PRIV_CMD)..."
"$PRIV_CMD" pacman -U --noconfirm "$PKG_FILE"

if command -v kbuildsycoca6 >/dev/null 2>&1; then
    kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
fi

if [ "$NO_RESTART" = false ] && command -v systemctl >/dev/null 2>&1; then
    if systemctl --user is-active --quiet plasma-plasmashell.service 2>/dev/null; then
        echo "  -> Reiniciando plasma-plasmashell.service..."
        systemctl --user restart plasma-plasmashell.service
    fi
fi

echo "==> [plasma-systemtray] Concluído!"
