#!/usr/bin/env bash
# ==============================================================================
# Módulo: plasma-theme
# Temas KDE Plasma 6 my-yao-shu (Poison | Herb | Jade — glass e solid),
# esquemas de cores .colors, paletas JSON e aplicador ao vivo yaoshu-apply-theme
# ==============================================================================

set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FILES_DIR="$MODULE_DIR/files"

THEME="poison"
SURFACE="glass"
MODE="backup"
SKIP_GTK=false
NO_APPLY=false

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --theme poison|herb|jade   Define a paleta inicial (padrão: poison).
  --surface glass|solid      Define a superfície inicial (padrão: glass).
  --backup                   (Padrão) Salva backup .bak.<timestamp> antes de substituir arquivos que diferem.
  --overwrite                Sobrescreve arquivos existentes sem criar backup.
  --skip-gtk                 Não sincroniza preferência de tema escuro/claro no GTK 3/4.
  --no-apply                 Apenas instala os arquivos sem aplicar o tema via yaoshu-apply-theme.
  -h, --help                 Exibe esta ajuda.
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
                echo "[ERRO] --surface requer um valor (glass ou solid)." >&2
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
        --skip-gtk)
            SKIP_GTK=true
            shift
            ;;
        --no-apply)
            NO_APPLY=true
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
    glass|solid) ;;
    *)
        echo "[ERRO] Valor inválido para --surface: '$SURFACE' (use 'glass' ou 'solid')." >&2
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

echo "==> [plasma-theme] Instalando temas my-yao-shu (theme=$THEME, surface=$SURFACE)..."

# 1. Instalar os 3 esquemas de cores (.colors)
for cs in YaoShuPoison.colors YaoShuHerb.colors YaoShuJade.colors; do
    install_file \
        "$FILES_DIR/.local/share/color-schemes/$cs" \
        "$HOME/.local/share/color-schemes/$cs"
done

# 2. Instalar os 6 temas Plasma desktop (Glass e Solid para Poison, Herb e Jade)
DESKTOPTHEME_SRC="$FILES_DIR/.local/share/plasma/desktoptheme"
DESKTOPTHEME_DST="$HOME/.local/share/plasma/desktoptheme"
for theme_dir in YaoShu-Poison YaoShu-Poison-Solid YaoShu-Herb YaoShu-Herb-Solid YaoShu-Jade YaoShu-Jade-Solid; do
    while IFS= read -r -d '' src_file; do
        rel_path="${src_file#"$DESKTOPTHEME_SRC/"}"
        install_file "$src_file" "$DESKTOPTHEME_DST/$rel_path"
    done < <(find "$DESKTOPTHEME_SRC/$theme_dir" -type f -print0 | sort -z)
done

# 3. Instalar as 6 paletas JSON oficiais
PALETTES_SRC="$FILES_DIR/palettes"
PALETTES_DST="$HOME/.local/share/my-yao-shu/palettes"
while IFS= read -r -d '' src_file; do
    rel_path="${src_file#"$PALETTES_SRC/"}"
    install_file "$src_file" "$PALETTES_DST/$rel_path"
done < <(find "$PALETTES_SRC" -type f -name '*.json' -print0 | sort -z)

# 4. Instalar o script unificado ~/.local/bin/yaoshu-apply-theme
APPLY_BIN="$HOME/.local/bin/yaoshu-apply-theme"
install_file "$FILES_DIR/.local/bin/yaoshu-apply-theme" "$APPLY_BIN"
chmod +x "$APPLY_BIN"

# 5. Limpar cache antigo dos temas Plasma YaoShu
rm -f "$HOME/.cache/plasma_theme_YaoShu-"*.kcache "$HOME/.cache/plasma-svgelements-YaoShu-"*
echo "  [✓] Cache antigo dos temas YaoShu limpo."

# 6. Aplicar o tema escolhido via yaoshu-apply-theme
if [ "$NO_APPLY" = false ]; then
    echo "  -> Aplicando paleta '$THEME' ($SURFACE) via yaoshu-apply-theme..."
    APPLY_ARGS=("$THEME" "$SURFACE")
    if [ "$SKIP_GTK" = true ]; then
        APPLY_ARGS+=("--skip-gtk")
    fi
    "$APPLY_BIN" "${APPLY_ARGS[@]}"
else
    echo "  [i] --no-apply ativo; arquivos instalados sem aplicação ao vivo."
fi

echo "==> [plasma-theme] Concluído!"
