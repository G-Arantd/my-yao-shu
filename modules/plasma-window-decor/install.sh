#!/usr/bin/env bash
# ==============================================================================
# Módulo: plasma-window-decor
# Decorações de janelas Aurorae my-yao-shu (Poison | Herb | Jade) para KWin 6
# ==============================================================================

set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FILES_DIR="$MODULE_DIR/files"

THEME="poison"
MODE="backup"
NO_RECONFIGURE=false

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --theme poison|herb|jade  Define o tema Aurorae ativo no KWin (padrão: poison).
  --backup                  (Padrão) Salva backup .bak.<timestamp> antes de substituir arquivos que diferem.
  --overwrite               Sobrescreve arquivos existentes sem criar backup.
  --no-reconfigure          Não envia sinal de recarga (reconfigure) ao KWin via qdbus6.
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
        --no-reconfigure)
            NO_RECONFIGURE=true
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

echo "==> [plasma-window-decor] Instalando temas Aurorae my-yao-shu (ativo: YaoShu-${CAP})..."

AURORAE_SRC="$FILES_DIR/.local/share/aurorae/themes"
AURORAE_DST="$HOME/.local/share/aurorae/themes"

# 1. Instalar todos os 3 temas Aurorae (Poison, Herb e Jade) para alternância ao vivo
for theme_dir in YaoShu-Poison YaoShu-Herb YaoShu-Jade; do
    while IFS= read -r -d '' src_file; do
        rel_path="${src_file#"$AURORAE_SRC/"}"
        install_file "$src_file" "$AURORAE_DST/$rel_path"
    done < <(find "$AURORAE_SRC/$theme_dir" -type f -print0 | sort -z)
done

# 2. Configurar KWin (aurorae.v2 obrigatório no KWin 6.3+)
if command -v kwriteconfig6 >/dev/null 2>&1; then
    echo "  -> Configurando decoração de janelas no kwinrc (__aurorae__svg__YaoShu-${CAP})..."
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library "org.kde.kwin.aurorae.v2"
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme "__aurorae__svg__YaoShu-${CAP}"
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft ""
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight "IAX"
else
    echo "  [AVISO] 'kwriteconfig6' não encontrado. Temas copiados, mas kwinrc não foi atualizado."
fi

# 3. Recarregar KWin se sessão DBus estiver ativa
if [ "$NO_RECONFIGURE" = false ] && command -v qdbus6 >/dev/null 2>&1; then
    if [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] || [ -S "/run/user/$(id -u)/bus" ]; then
        echo "  -> Recarregando KWin (qdbus6)..."
        qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    fi
fi

echo "==> [plasma-window-decor] Concluído!"
