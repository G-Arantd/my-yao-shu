#!/usr/bin/env bash
# ==============================================================================
# Módulo: keyboard-us-br (Core)
# Arquitetura de teclado XKB us_br, kxkbrc e tabela ~/.XCompose estilo Windows
# 100% agnóstico a apps de terceiros e hardware (espaço de usuário, sem sudo)
# ==============================================================================

set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FILES_DIR="$MODULE_DIR/files"

echo "==> [keyboard-us-br] Aplicando layout XKB us_br e tabela ~/.XCompose..."

# 1. Instalar layout XKB us_br em espaço de usuário
echo "  -> Instalando layout XKB 'us_br' em ~/.config/xkb/symbols/us_br..."
mkdir -p "$HOME/.config/xkb/symbols"
cp -a "$FILES_DIR/.config/xkb/symbols/us_br" "$HOME/.config/xkb/symbols/us_br"

# Validação de sintaxe via xkbcli (somente teste)
if command -v xkbcli >/dev/null 2>&1; then
    echo "  -> Validando compilação do layout com xkbcli..."
    if xkbcli compile-keymap --include "$HOME/.config/xkb" --include-defaults --test --layout us_br --variant basic >/dev/null 2>&1; then
        echo "  -> Compilação do mapa XKB: OK."
    else
        echo "  [AVISO] Aviso na compilação do mapa XKB, mas o arquivo foi instalado."
    fi
fi

# 2. Configurar KDE Plasma para carregar us_br de forma não-destrutiva
if command -v kwriteconfig6 >/dev/null 2>&1; then
    echo "  -> Configurando layout us_br em ~/.config/kxkbrc via kwriteconfig6..."
    kwriteconfig6 --file kxkbrc --group Layout --key LayoutList "us_br"
    kwriteconfig6 --file kxkbrc --group Layout --key VariantList "basic"
    kwriteconfig6 --file kxkbrc --group Layout --key Use "true"
else
    echo "  -> kwriteconfig6 não encontrado. Aplicando kxkbrc estático..."
    mkdir -p "$HOME/.config"
    cp -a "$FILES_DIR/.config/kxkbrc" "$HOME/.config/kxkbrc"
fi

# 3. Instalar tabela de composição ~/.XCompose estilo Windows
echo "  -> Instalando tabela ~/.XCompose..."
cp -a "$FILES_DIR/.XCompose" "$HOME/.XCompose"

# 4. Atualizar cache do KDE (se disponível)
if command -v kbuildsycoca6 >/dev/null 2>&1; then
    kbuildsycoca6 >/dev/null 2>&1 || true
fi

echo "==> [keyboard-us-br] Core de teclado aplicado com sucesso!"
