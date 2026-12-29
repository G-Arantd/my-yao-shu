#!/usr/bin/env bash
# ==============================================================================
# Módulo: plasma-ux
# Preferências ergonômicas agnósticas (Dolphin, KFileDialog, KIO e KWin Wayland)
# ==============================================================================

set -euo pipefail

MODE="backup"
NO_RECONFIGURE=false

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --backup          (Padrão) Salva backup .bak.<timestamp> de dolphinrc, kdeglobals, kiorc e kwinrc antes de editar.
  --overwrite       Edita os arquivos de configuração sem criar backup.
  --no-reconfigure  Não executa qdbus6 para recarregar o KWin após gravar as chaves.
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

if ! command -v kwriteconfig6 >/dev/null 2>&1; then
    echo "[ERRO] 'kwriteconfig6' não encontrado. Este módulo requer KDE Plasma 6 (kconfig)." >&2
    exit 1
fi

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"

backup_config() {
    local cfg_name="$1"
    local cfg_path="$CONFIG_DIR/$cfg_name"

    if [ "$MODE" = "backup" ] && [ -f "$cfg_path" ]; then
        local bak="${cfg_path}.bak.${TIMESTAMP}"
        cp -a "$cfg_path" "$bak"
        echo "  [i] Backup salvo em: $bak"
    fi
}

echo "==> [plasma-ux] Aplicando preferências ergonômicas (Dolphin, KFileDialog, KIO, KWin)..."

if [ "$MODE" = "backup" ]; then
    TIMESTAMP="$(date +%Y%m%d%H%M%S)"
    for cfg in dolphinrc kdeglobals kiorc kwinrc; do
        backup_config "$cfg"
    done
fi

# 1. Dolphin (herda o esquema de cores global; sem [UiSettings] ColorScheme)
echo "  -> Configurando Dolphin (dolphinrc)..."
kwriteconfig6 --file dolphinrc --group MainWindow --key MenuBar "Disabled"
kwriteconfig6 --file dolphinrc --group General --key ConfirmClosingMultipleTabs "false"
kwriteconfig6 --file dolphinrc --group General --key OpenExternallyCalledFolderInNewTab "true"
kwriteconfig6 --file dolphinrc --group General --key OpenNewTabAfterLastTab "true"
kwriteconfig6 --file dolphinrc --group General --key RememberOpenedTabs "false"
kwriteconfig6 --file dolphinrc --group General --key SortingChoice "CaseInsensitiveSorting"
kwriteconfig6 --file dolphinrc --group General --key TabStyle "FixedSize"
kwriteconfig6 --file dolphinrc --group PlacesPanel --key IconSize "22"
echo "  [✓] Configurado: dolphinrc"

# 2. Seletor de Arquivos (kdeglobals [KFileDialog Settings])
echo "  -> Configurando Seletor de Arquivos (kdeglobals [KFileDialog Settings])..."
kwriteconfig6 --file kdeglobals --group "KFileDialog Settings" --key "View Style" "DetailTree"
kwriteconfig6 --file kdeglobals --group "KFileDialog Settings" --key "Show hidden files" "true"
kwriteconfig6 --file kdeglobals --group "KFileDialog Settings" --key "Show Inline Previews" "true"
kwriteconfig6 --file kdeglobals --group "KFileDialog Settings" --key "Sort directories first" "true"
kwriteconfig6 --file kdeglobals --group "KFileDialog Settings" --key "Automatically select filename extension" "true"
kwriteconfig6 --file kdeglobals --group "KFileDialog Settings" --key "Places Icons Auto-resize" "false"
kwriteconfig6 --file kdeglobals --group "KFileDialog Settings" --key "Places Icons Static Size" "22"
echo "  [✓] Configurado: kdeglobals"

# 3. KIO (confirmações de exclusão e esvaziamento da lixeira)
echo "  -> Configurando KIO (kiorc [Confirmations])..."
kwriteconfig6 --file kiorc --group Confirmations --key ConfirmDelete "false"
kwriteconfig6 --file kiorc --group Confirmations --key ConfirmEmptyTrash "false"
echo "  [✓] Configurado: kiorc"

# 4. KWin Wayland (sem colagem acidental no botão do meio e sem canto quente acidental)
echo "  -> Configurando KWin Wayland (kwinrc)..."
kwriteconfig6 --file kwinrc --group Wayland --key EnablePrimarySelection "false"
kwriteconfig6 --file kwinrc --group Effect-overview --key BorderActivate "9"
echo "  [✓] Configurado: kwinrc"

if [ "$NO_RECONFIGURE" = false ]; then
    if command -v qdbus6 >/dev/null 2>&1; then
        echo "  -> Recarregando KWin (qdbus6)..."
        qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    else
        echo "  [AVISO] 'qdbus6' não encontrado; alterações do KWin entram em vigor na próxima sessão."
    fi
fi

echo "==> [plasma-ux] Concluído!"
