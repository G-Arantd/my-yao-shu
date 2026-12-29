#!/usr/bin/env bash
# ==============================================================================
# Módulo: plasma-control-center
# Plasmoid nativo KDE Plasma 6 (org.yaoshu.controlcenter) estilo Control Center — my-yao-shu
# ==============================================================================

set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FILES_DIR="$MODULE_DIR/files"
PLASMOID_ID="org.yaoshu.controlcenter"
SRC_DIR="$FILES_DIR/$PLASMOID_ID"
DST_BASE="$HOME/.local/share/plasma/plasmoids"
DST_DIR="$DST_BASE/$PLASMOID_ID"

MODE="backup"
RUN_SYCOCA=true

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --backup      (Padrão) Salva backup .bak.<timestamp> antes de substituir o plasmoid se houver diferenças.
  --overwrite   Substitui ~/.local/share/plasma/plasmoids/org.yaoshu.controlcenter sem criar backup.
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
            RUN_SYCOCA=false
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

echo "==> [plasma-control-center] Instalando plasmoid $PLASMOID_ID..."

if [ ! -d "$SRC_DIR" ]; then
    echo "[ERRO] Diretório de origem não encontrado: $SRC_DIR" >&2
    exit 1
fi

mkdir -p "$DST_BASE"

if [ -d "$DST_DIR" ] && diff -rq "$SRC_DIR" "$DST_DIR" >/dev/null 2>&1; then
    echo "  [=] Já sincronizado: $DST_DIR"
else
    if [ -e "$DST_DIR" ]; then
        if [ "$MODE" = "backup" ]; then
            BAK_DIR="${DST_DIR}.bak.$(date +%Y%m%d%H%M%S)"
            cp -a "$DST_DIR" "$BAK_DIR"
            echo "  [i] Backup salvo em: $BAK_DIR"
        fi
        rm -rf "$DST_DIR"
    fi

    cp -a "$SRC_DIR" "$DST_DIR"
    echo "  [✓] Instalado ($MODE): $DST_DIR"
fi

if [ "$RUN_SYCOCA" = true ]; then
    if command -v kbuildsycoca6 >/dev/null 2>&1; then
        echo "  -> Atualizando cache de serviços KDE (kbuildsycoca6)..."
        kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
    else
        echo "  [i] 'kbuildsycoca6' não encontrado; pulando atualização de cache."
    fi
fi

echo "==> [plasma-control-center] Concluído!"
