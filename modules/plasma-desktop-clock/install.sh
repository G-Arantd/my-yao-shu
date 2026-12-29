#!/usr/bin/env bash
# ==============================================================================
# Módulo: plasma-desktop-clock (my-yao-shu)
# Plasmoid nativo KDE Plasma 6 (org.yaoshu.desktopclock) — Relógio Minimalista Desktop YaoShu
# ==============================================================================

set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLASMOID_ID="org.yaoshu.desktopclock"
SRC_DIR="$MODULE_DIR/files/$PLASMOID_ID"
DST_DIR="$HOME/.local/share/plasma/plasmoids/$PLASMOID_ID"

MODE="backup"
NO_SYCOCA=false

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --backup      (Padrão) Salva backup .bak.<timestamp> antes de substituir o plasmoid se diferir.
  --overwrite   Sobrescreve o plasmoid existente em ~/.local/share/plasma/plasmoids/ sem backup.
  --no-sycoca   Não executa kbuildsycoca6 após a instalação.
  -h, --help    Exibe esta ajuda.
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
        --no-sycoca)
            NO_SYCOCA=true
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

install_plasmoid_dir() {
    local src="$1"
    local dst="$2"

    if [ ! -d "$src" ]; then
        echo "[ERRO] Diretório de origem do plasmoid não encontrado: $src" >&2
        exit 1
    fi

    mkdir -p "$(dirname "$dst")"

    if [ -d "$dst" ] && diff -rq "$src" "$dst" >/dev/null 2>&1; then
        echo "  [=] Já sincronizado: $dst"
        return 0
    fi

    if [ -e "$dst" ] && [ "$MODE" = "backup" ]; then
        local bak="${dst}.bak.$(date +%Y%m%d%H%M%S)"
        cp -a "$dst" "$bak"
        echo "  [i] Backup salvo em: $bak"
    fi

    rm -rf "$dst"
    cp -a "$src" "$dst"
    echo "  [✓] Instalado ($MODE): $dst"
}

echo "==> [plasma-desktop-clock] Instalando plasmoid $PLASMOID_ID..."

install_plasmoid_dir "$SRC_DIR" "$DST_DIR"

if [ "$NO_SYCOCA" = false ] && command -v kbuildsycoca6 >/dev/null 2>&1; then
    echo "  -> Atualizando cache de serviços do KDE Plasma 6 (kbuildsycoca6)..."
    kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
fi

echo "==> [plasma-desktop-clock] Concluído!"
