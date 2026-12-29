#!/usr/bin/env bash
# ==============================================================================
# Módulo: cli-agy (opcional)
# Temas nativos do Antigravity CLI (agy) — my-yao-shu (Poison | Herb | Jade)
# + tema dinâmico yaoshu-auto (yaoshu-auto.json) com hot-reload ao vivo
# ==============================================================================

set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
THEMES_SRC="$MODULE_DIR/files/.gemini/antigravity-cli/themes"
THEMES_DST="$HOME/.gemini/antigravity-cli/themes"

THEME="poison"
MODE="backup"

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --theme poison|herb|jade  Define a paleta inicial do yaoshu-auto (padrão: poison).
  --backup                  (Padrão) Salva backup .bak.<timestamp> antes de substituir arquivos que diferem.
  --overwrite               Sobrescreve arquivos existentes em ~/.gemini/antigravity-cli/themes/ sem backup.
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
    poison|herb|jade) ;;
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

echo "==> [cli-agy] Instalando temas my-yao-shu para o Antigravity CLI (theme=$THEME)..."

mkdir -p "$THEMES_DST"

# 1. Instalar os 3 temas estáticos (Poison, Herb, Jade)
for pal in poison herb jade; do
    install_file "$THEMES_SRC/yaoshu-${pal}.json" "$THEMES_DST/yaoshu-${pal}.json"
done

# 2. Gerar tema dinâmico yaoshu-auto.json ("yaoshu-auto") sincronizado com yaoshu-apply-theme
AGY_CONTENT="$(sed 's/"name": "yaoshu-[^"]*"/"name": "yaoshu-auto"/' "$THEMES_SRC/yaoshu-${THEME}.json")"
printf '%s\n' "$AGY_CONTENT" > "$THEMES_DST/yaoshu-auto.json"
echo "  [✓] Gerado tema dinâmico: $THEMES_DST/yaoshu-auto.json (paleta=$THEME)"

# Remover arquivo legado yaoshu-current.json se existir
if [ -f "$THEMES_DST/yaoshu-current.json" ]; then
    rm -f "$THEMES_DST/yaoshu-current.json"
    echo "  [✓] Removido arquivo legado: $THEMES_DST/yaoshu-current.json"
fi

echo ""
echo "==> [cli-agy] Concluído!"
echo "    No agy, rode '/theme' e escolha 'yaoshu-auto' para acompanhar automaticamente"
echo "    as trocas de tema do Control Center (ou fixe 'yaoshu-poison' / 'yaoshu-herb' / 'yaoshu-jade')."
