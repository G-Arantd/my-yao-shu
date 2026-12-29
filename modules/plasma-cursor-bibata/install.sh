#!/usr/bin/env bash
# ==============================================================================
# Módulo: plasma-cursor-bibata
# Cursor Bibata-Modern-Classic via GitHub Release oficial (sem AUR) + XCursor/GTK
# ==============================================================================

set -euo pipefail

CURSOR_THEME="Bibata-Modern-Classic"
BIBATA_VERSION="v2.0.7"
BIBATA_URL="https://github.com/ful1e5/Bibata_Cursor/releases/download/${BIBATA_VERSION}/${CURSOR_THEME}.tar.xz"

MODE="backup"
CURSOR_SIZE="20"
FORCE_DOWNLOAD=false
SKIP_GTK=false

TMP_DIR=""
cleanup() {
    if [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ]; then
        rm -rf "$TMP_DIR"
    fi
}
trap cleanup EXIT

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --backup          (Padrão) Salva backup .bak.<timestamp> antes de substituir arquivos/tema existentes.
  --overwrite       Substitui arquivos/tema existentes sem criar backup.
  --size <px>       Tamanho do cursor em pixels (padrão: 20; número inteiro positivo).
  --force-download  Baixa novamente mesmo se o tema já estiver instalado.
  --skip-gtk        Não sincroniza o cursor no GTK 3.0 e GTK 4.0.
  -h, --help        Exibe esta ajuda.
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
        --size)
            if [ $# -lt 2 ]; then
                echo "[ERRO] --size requer um número inteiro positivo (ex.: --size 20)." >&2
                usage >&2
                exit 1
            fi
            CURSOR_SIZE="$2"
            shift 2
            ;;
        --size=*)
            CURSOR_SIZE="${1#*=}"
            shift
            ;;
        --force-download)
            FORCE_DOWNLOAD=true
            shift
            ;;
        --skip-gtk)
            SKIP_GTK=true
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

if ! [[ "$CURSOR_SIZE" =~ ^[1-9][0-9]*$ ]]; then
    echo "[ERRO] Valor inválido para --size: '$CURSOR_SIZE' (informe um número inteiro positivo)." >&2
    exit 1
fi

install_index_theme() {
    local dst="$HOME/.icons/default/index.theme"
    mkdir -p "$(dirname "$dst")"

    if [ -f "$dst" ] && printf '[Icon Theme]\nInherits=%s\n' "$CURSOR_THEME" | cmp -s - "$dst"; then
        echo "  [=] Já sincronizado: $dst"
        return 0
    fi

    if [ -f "$dst" ] && [ "$MODE" = "backup" ]; then
        local bak="${dst}.bak.$(date +%Y%m%d%H%M%S)"
        cp -a "$dst" "$bak"
        echo "  [i] Backup salvo em: $bak"
    fi

    printf '[Icon Theme]\nInherits=%s\n' "$CURSOR_THEME" > "$dst"
    echo "  [✓] Instalado ($MODE): $dst"
}

USER_ICON_DIR="$HOME/.local/share/icons/$CURSOR_THEME"
SYS_ICON_DIR="/usr/share/icons/$CURSOR_THEME"

echo "==> [plasma-cursor-bibata] Configurando cursor ${CURSOR_THEME} (${CURSOR_SIZE}px)..."

# 1. Baixar e instalar o tema diretamente do GitHub Release oficial (sem AUR)
if [ "$FORCE_DOWNLOAD" = true ] || { [ ! -d "$USER_ICON_DIR" ] && [ ! -d "$SYS_ICON_DIR" ]; }; then
    if ! command -v tar >/dev/null 2>&1; then
        echo "[ERRO] Comando 'tar' não encontrado; impossível extrair o pacote do cursor." >&2
        exit 1
    fi

    TMP_DIR="$(mktemp -d)"
    ARCHIVE_PATH="$TMP_DIR/${CURSOR_THEME}.tar.xz"

    echo "  -> Baixando ${CURSOR_THEME} (${BIBATA_VERSION}) do GitHub Release oficial..."
    if command -v curl >/dev/null 2>&1; then
        if ! curl -fsSL "$BIBATA_URL" -o "$ARCHIVE_PATH"; then
            echo "[ERRO] Falha ao baixar ${BIBATA_URL} via curl. Verifique sua conexão de rede." >&2
            exit 1
        fi
    elif command -v wget >/dev/null 2>&1; then
        if ! wget -qO "$ARCHIVE_PATH" "$BIBATA_URL"; then
            echo "[ERRO] Falha ao baixar ${BIBATA_URL} via wget. Verifique sua conexão de rede." >&2
            exit 1
        fi
    else
        echo "[ERRO] Nenhum utilitário de download encontrado ('curl' ou 'wget' é obrigatório)." >&2
        exit 1
    fi

    if ! tar -tJf "$ARCHIVE_PATH" >/dev/null 2>&1; then
        echo "[ERRO] Arquivo baixado inválido ou corrompido: ${ARCHIVE_PATH}" >&2
        exit 1
    fi

    mkdir -p "$HOME/.local/share/icons"

    if [ -e "$USER_ICON_DIR" ]; then
        if [ "$MODE" = "backup" ]; then
            bak="${USER_ICON_DIR}.bak.$(date +%Y%m%d%H%M%S)"
            mv "$USER_ICON_DIR" "$bak"
            echo "  [i] Backup salvo em: $bak"
        else
            rm -rf "$USER_ICON_DIR"
        fi
    fi

    echo "  -> Extraindo em $HOME/.local/share/icons/..."
    if ! tar -xJf "$ARCHIVE_PATH" -C "$HOME/.local/share/icons/"; then
        echo "[ERRO] Falha ao extrair ${ARCHIVE_PATH} em $HOME/.local/share/icons/." >&2
        exit 1
    fi

    if [ ! -d "$USER_ICON_DIR" ]; then
        echo "[ERRO] Extração concluída, mas o diretório esperado não foi encontrado: $USER_ICON_DIR" >&2
        exit 1
    fi

    echo "  [✓] Instalado ($MODE): $USER_ICON_DIR"
else
    if [ -d "$USER_ICON_DIR" ]; then
        echo "  [=] Tema já instalado: $USER_ICON_DIR"
    else
        echo "  [=] Tema já instalado no sistema: $SYS_ICON_DIR"
    fi
fi

# 2. Fallback XCursor (~/.icons/default/index.theme)
install_index_theme

# 3. Configurar cursor no KDE Plasma (kcminputrc)
if command -v kwriteconfig6 >/dev/null 2>&1; then
    echo "  -> Gravando cursor em kcminputrc..."
    kwriteconfig6 --file kcminputrc --group Mouse --key cursorTheme "$CURSOR_THEME"
    kwriteconfig6 --file kcminputrc --group Mouse --key cursorSize "$CURSOR_SIZE"
    echo "  [✓] Configurado: kcminputrc (${CURSOR_THEME}, ${CURSOR_SIZE}px)"
else
    echo "  [AVISO] 'kwriteconfig6' não encontrado; pulando escrita em kcminputrc."
fi

# 4. Aplicar tema de cursor na sessão atual do Plasma
if [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ] && command -v plasma-apply-cursortheme >/dev/null 2>&1; then
    echo "  -> Aplicando cursor na sessão Plasma atual..."
    plasma-apply-cursortheme "$CURSOR_THEME" --size "$CURSOR_SIZE" >/dev/null 2>&1 || true
fi

# 5. Sincronizar cursor no GTK 3.0 e GTK 4.0
if [ "$SKIP_GTK" = false ]; then
    if command -v kwriteconfig6 >/dev/null 2>&1; then
        echo "  -> Sincronizando cursor no GTK 3.0 e GTK 4.0..."
        for gtk_ver in "gtk-3.0" "gtk-4.0"; do
            mkdir -p "$HOME/.config/$gtk_ver"
            kwriteconfig6 --file "$HOME/.config/$gtk_ver/settings.ini" --group Settings --key gtk-cursor-theme-name "$CURSOR_THEME"
            kwriteconfig6 --file "$HOME/.config/$gtk_ver/settings.ini" --group Settings --key gtk-cursor-theme-size "$CURSOR_SIZE"
            echo "  [✓] Configurado: $HOME/.config/$gtk_ver/settings.ini"
        done
    else
        echo "  [AVISO] 'kwriteconfig6' não encontrado; pulando sincronização GTK 3.0/4.0."
    fi
fi

echo "==> [plasma-cursor-bibata] Concluído!"
