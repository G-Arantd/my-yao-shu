#!/usr/bin/env bash
# ==============================================================================
# Módulo: plasma-panels (my-yao-shu)
# Orquestração multi-monitor de painéis, icontasks, systemtray (^),
# org.yaoshu.controlcenter, org.yaoshu.calendar, desktopcontainment e org.yaoshu.desktopclock
# ==============================================================================

set -euo pipefail

MODULE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FILES_DIR="$MODULE_DIR/files"

MODE="backup"
SURFACE="glass"
RESET_PANELS=false
NO_DESKTOP_CLOCK=false
NO_PANEL_SYNC=false
NO_RESTART=false

PLASMASHELLRC="$HOME/.config/plasmashellrc"
APPLETSRC="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"

usage() {
    cat <<'EOF'
Uso: install.sh [OPÇÕES]

Opções (combináveis; 100% não-interativo):
  --backup                (Padrão) Cria backup .bak.<timestamp> de plasmashellrc e desktop-appletsrc antes de alterar.
  --overwrite             Aplica alterações sem criar backup dos arquivos de configuração.
  --surface=glass|solid   Define a opacidade dos painéis: 'glass' (padrão, Translúcido = 2) ou 'solid' (Opaco = 1).
  --reset-panels          Remove painéis existentes antes de recriar o layout multi-monitor.
                          Sem esta flag, preserva painéis já existentes nas telas 0/1 sem duplicar.
  --no-desktop-clock      Não adiciona o widget org.yaoshu.desktopclock na Área de Trabalho da tela 0.
  --no-panel-sync         Não instala/ativa o watcher systemd yaoshu-panel-sync.path para monitores novos.
  --no-restart            Não reinicia plasma-plasmashell.service ao final.
  -h, --help              Exibe esta ajuda.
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
        --surface=*)
            SURFACE="${1#*=}"
            shift
            ;;
        --surface)
            if [ $# -lt 2 ]; then
                echo "[ERRO] --surface requer um valor: glass ou solid." >&2
                usage >&2
                exit 1
            fi
            SURFACE="$2"
            shift 2
            ;;
        --reset-panels)
            RESET_PANELS=true
            shift
            ;;
        --no-desktop-clock)
            NO_DESKTOP_CLOCK=true
            shift
            ;;
        --no-panel-sync)
            NO_PANEL_SYNC=true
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

case "$SURFACE" in
    glass)
        PANEL_OPACITY=2
        ;;
    solid)
        PANEL_OPACITY=1
        ;;
    *)
        echo "[ERRO] Valor inválido para --surface: '$SURFACE' (use 'glass' ou 'solid')." >&2
        usage >&2
        exit 1
        ;;
esac

echo "==> [plasma-panels] Configurando painéis multi-monitor e área de trabalho (surface=$SURFACE, mode=$MODE)..."

# ------------------------------------------------------------------------------
# 1. Validar dependências obrigatórias
# ------------------------------------------------------------------------------
for cmd in kwriteconfig6 kreadconfig6; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "[ERRO] Dependência obrigatória não encontrada: '$cmd' (pacote kconfig / KDE Plasma 6)." >&2
        exit 1
    fi
done

# ------------------------------------------------------------------------------
# 2. Backup seguro dos arquivos de configuração do Plasma
# ------------------------------------------------------------------------------
backup_config_file() {
    local target="$1"
    local ts="$2"
    if [ -f "$target" ] && [ "$MODE" = "backup" ]; then
        local bak="${target}.bak.${ts}"
        cp -a "$target" "$bak"
        echo "  [i] Backup salvo em: $bak"
    fi
}

BACKUP_TS="$(date +%Y%m%d%H%M%S)"
backup_config_file "$PLASMASHELLRC" "$BACKUP_TS"
backup_config_file "$APPLETSRC" "$BACKUP_TS"

# ------------------------------------------------------------------------------
# 2.5. Instalar mini-plasmoid org.yaoshu.showdesktop (barrinha Win11 de 12px)
# ------------------------------------------------------------------------------
SHOWDESKTOP_SRC="$FILES_DIR/org.yaoshu.showdesktop"
SHOWDESKTOP_DST="$HOME/.local/share/plasma/plasmoids/org.yaoshu.showdesktop"
if [ -d "$SHOWDESKTOP_SRC" ]; then
    mkdir -p "$(dirname "$SHOWDESKTOP_DST")"
    if [ -d "$SHOWDESKTOP_DST" ] && diff -rq "$SHOWDESKTOP_SRC" "$SHOWDESKTOP_DST" >/dev/null 2>&1; then
        echo "  [=] Já sincronizado: $SHOWDESKTOP_DST"
    else
        if [ -e "$SHOWDESKTOP_DST" ]; then
            if [ "$MODE" = "backup" ]; then
                bak="${SHOWDESKTOP_DST}.bak.${BACKUP_TS}"
                cp -a "$SHOWDESKTOP_DST" "$bak"
                echo "  [i] Backup salvo em: $bak"
            fi
            rm -rf "$SHOWDESKTOP_DST"
        fi
        cp -a "$SHOWDESKTOP_SRC" "$SHOWDESKTOP_DST"
        echo "  [✓] Instalado ($MODE): $SHOWDESKTOP_DST"
        if command -v kbuildsycoca6 >/dev/null 2>&1; then
            kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
        fi
    fi
fi

# ------------------------------------------------------------------------------
# 2.6. Instalar watcher systemd (0% CPU) para barras/wallpapers em monitores novos
# ------------------------------------------------------------------------------
if [ "$NO_PANEL_SYNC" = false ] && [ -f "$FILES_DIR/.local/bin/yaoshu-sync-panels" ]; then
    mkdir -p "$HOME/.local/bin" "$HOME/.config/systemd/user"
    cp -f "$FILES_DIR/.local/bin/yaoshu-sync-panels" "$HOME/.local/bin/yaoshu-sync-panels"
    chmod +x "$HOME/.local/bin/yaoshu-sync-panels"
    cp -f "$FILES_DIR/.config/systemd/user/yaoshu-panel-sync.path" "$HOME/.config/systemd/user/yaoshu-panel-sync.path"
    cp -f "$FILES_DIR/.config/systemd/user/yaoshu-panel-sync.service" "$HOME/.config/systemd/user/yaoshu-panel-sync.service"
    echo "  [✓] Instalado watcher de monitores: yaoshu-sync-panels + yaoshu-panel-sync.path"
    if command -v systemctl >/dev/null 2>&1; then
        systemctl --user daemon-reload >/dev/null 2>&1 || true
        systemctl --user enable --now yaoshu-panel-sync.path >/dev/null 2>&1 || true
        echo "  [✓] Ativado: yaoshu-panel-sync.path (systemd --user)"
    fi
fi

# ------------------------------------------------------------------------------
# 3. Verificar disponibilidade dos plasmoids my-yao-shu instalados
# ------------------------------------------------------------------------------
has_plasmoid() {
    local id="$1"
    [ -d "$HOME/.local/share/plasma/plasmoids/$id" ] \
        || [ -d "/usr/share/plasma/plasmoids/$id" ] \
        || [ -f "/usr/lib/qt6/plugins/plasma/applets/${id}.so" ]
}

HAS_CONTROL_CENTER=false
HAS_CALENDAR=false
HAS_DESKTOP_CLOCK=false
SYSTRAY_WIDGET="org.kde.plasma.systemtray"

if has_plasmoid "org.yaoshu.controlcenter"; then
    HAS_CONTROL_CENTER=true
    echo "  [✓] Plasmoid detectado: org.yaoshu.controlcenter"
    if has_plasmoid "org.yaoshu.systemtray"; then
        SYSTRAY_WIDGET="org.yaoshu.systemtray"
        echo "  [✓] Plasmoid detectado: org.yaoshu.systemtray"
    fi
else
    echo "  [AVISO] Plasmoid 'org.yaoshu.controlcenter' não encontrado em ~/.local/share/plasma/plasmoids/."
    echo "          Instale o módulo 'plasma-control-center' antes para usar o Control Center unificado."
    echo "          Fallback ativo: mantendo os 4 itens essenciais visíveis no systemtray."
fi

if has_plasmoid "org.yaoshu.calendar"; then
    HAS_CALENDAR=true
    CLOCK_WIDGET="org.yaoshu.calendar"
    echo "  [✓] Plasmoid detectado: org.yaoshu.calendar"
else
    CLOCK_WIDGET="org.kde.plasma.digitalclock"
    echo "  [AVISO] Plasmoid 'org.yaoshu.calendar' não encontrado em ~/.local/share/plasma/plasmoids/."
    echo "          Instale o módulo 'plasma-calendar' antes para usar o calendário YaoShu."
    echo "          Fallback ativo: usando 'org.kde.plasma.digitalclock' nos painéis."
fi

ADD_DESKTOP_CLOCK=false
if [ "$NO_DESKTOP_CLOCK" = false ]; then
    if has_plasmoid "org.yaoshu.desktopclock"; then
        HAS_DESKTOP_CLOCK=true
        ADD_DESKTOP_CLOCK=true
        echo "  [✓] Plasmoid detectado: org.yaoshu.desktopclock"
    else
        echo "  [AVISO] Plasmoid 'org.yaoshu.desktopclock' não encontrado em ~/.local/share/plasma/plasmoids/."
        echo "          Instale o módulo 'plasma-desktop-clock' antes para exibir o relógio minimalista no desktop."
    fi
else
    echo "  [i] Relógio na Área de Trabalho desativado (--no-desktop-clock)."
fi

# Configuração da gaveta (^) do System Tray conforme presença do Control Center
# Nota: manter 'org.kde.plasma.notifications' e 'org.kde.plasma.clipboard' em extraItems
# (porém em hiddenItems) garante que os toast popups e o Klipper (copiar/colar + Meta+V) sigam ativos.
if [ "$HAS_CONTROL_CENTER" = true ]; then
    SYSTRAY_SHOWN_ITEMS=""
    SYSTRAY_EXTRA_ITEMS="org.kde.plasma.notifications,org.kde.plasma.clipboard,org.kde.plasma.devicenotifier"
    SYSTRAY_HIDDEN_ITEMS="org.kde.plasma.notifications,org.kde.plasma.clipboard,org.kde.plasma.devicenotifier,firewall-applet,org.kde.plasma.battery,org.kde.plasma.keyboardlayout,org.kde.plasma.cameraindicator,org.kde.plasma.networkmanagement,org.kde.plasma.bluetooth,org.kde.plasma.volume,org.kde.plasma.brightness,org.kde.plasma.mediacontroller"
else
    SYSTRAY_SHOWN_ITEMS="org.kde.plasma.bluetooth,org.kde.plasma.networkmanagement,org.kde.plasma.volume,org.kde.plasma.notifications"
    SYSTRAY_EXTRA_ITEMS="org.kde.plasma.bluetooth,org.kde.plasma.networkmanagement,org.kde.plasma.volume,org.kde.plasma.notifications,org.kde.plasma.devicenotifier,org.kde.plasma.clipboard,org.kde.plasma.keyboardlayout,org.kde.plasma.battery,org.kde.plasma.cameraindicator"
    SYSTRAY_HIDDEN_ITEMS="firewall-applet,org.kde.plasma.brightness,org.kde.plasma.dwellclicker,org.kde.plasma.devicenotifier,org.kde.plasma.battery,org.kde.plasma.cameraindicator,org.kde.plasma.keyboardlayout,org.kde.plasma.clipboard"
fi

# ------------------------------------------------------------------------------
# 4. Orquestração ao vivo via DBus (org.kde.PlasmaShell.evaluateScript)
# ------------------------------------------------------------------------------
if command -v qdbus6 >/dev/null 2>&1 && qdbus6 org.kde.plasmashell /PlasmaShell >/dev/null 2>&1; then
    echo "  -> Aplicando layout multi-monitor via PlasmaShell.evaluateScript (qdbus6)..."

    PLASMA_JS=$(cat <<EOF
var RESET_PANELS = ${RESET_PANELS};
var HAS_CONTROL_CENTER = ${HAS_CONTROL_CENTER};
var CLOCK_WIDGET = "${CLOCK_WIDGET}";
var SYSTRAY_WIDGET = "${SYSTRAY_WIDGET}";
var ADD_DESKTOP_CLOCK = ${ADD_DESKTOP_CLOCK};
var SYSTRAY_SHOWN_ITEMS = "${SYSTRAY_SHOWN_ITEMS}";
var SYSTRAY_EXTRA_ITEMS = "${SYSTRAY_EXTRA_ITEMS}";
var SYSTRAY_HIDDEN_ITEMS = "${SYSTRAY_HIDDEN_ITEMS}";

function hasBottomPanelOnScreen(screenIdx) {
    var ps = panels();
    for (var i = 0; i < ps.length; i++) {
        if (ps[i].screen === screenIdx && ps[i].location === "bottom") {
            return true;
        }
    }
    return false;
}

if (RESET_PANELS) {
    var existing = panels();
    for (var r = 0; r < existing.length; r++) {
        existing[r].remove();
    }
    print("INFO: Painéis anteriores removidos (--reset-panels).");
}

// Painel Tela 0 (Principal)
if (!hasBottomPanelOnScreen(0)) {
    var p0 = new Panel;
    p0.screen = 0;
    p0.location = "bottom";
    p0.height = 44;
    p0.floating = false;
    p0.lengthMode = "fill";

    p0.addWidget("org.kde.plasma.panelspacer");
    p0.addWidget("org.kde.plasma.kickoff");
    p0.addWidget("org.kde.plasma.icontasks");
    p0.addWidget("org.kde.plasma.panelspacer");
    p0.addWidget("org.kde.plasma.marginsseparator");
    p0.addWidget(SYSTRAY_WIDGET);
    if (HAS_CONTROL_CENTER) {
        p0.addWidget("org.yaoshu.controlcenter");
    }
    p0.addWidget(CLOCK_WIDGET);
    p0.addWidget("org.yaoshu.showdesktop");
    print("OK: Painel inferior criado na Tela 0 (44px).\n");
} else {
    print("WARN: Painel inferior já existe na Tela 0; preservado sem duplicação (use --reset-panels para recriar).");
}

// Painéis das Telas Secundárias (screen >= 1, quando multi-monitor)
for (var s = 1; s < screenCount; s++) {
    if (!hasBottomPanelOnScreen(s)) {
        var psSec = new Panel;
        psSec.screen = s;
        psSec.location = "bottom";
        psSec.height = 40;
        psSec.floating = false;
        psSec.lengthMode = "fill";

        psSec.addWidget("org.kde.plasma.panelspacer");
        psSec.addWidget("org.kde.plasma.kickoff");
        psSec.addWidget("org.kde.plasma.icontasks");
        psSec.addWidget("org.kde.plasma.panelspacer");
        psSec.addWidget("org.kde.plasma.marginsseparator");
        psSec.addWidget(CLOCK_WIDGET);
        print("OK: Painel inferior criado na Tela " + s + " (40px).");
    } else {
        print("WARN: Painel inferior já existe na Tela " + s + "; preservado sem duplicação (use --reset-panels para recriar).");
    }
}

// Configurar painéis, icontasks e sub-containment do systemtray
var allPanels = panels();
for (var pi = 0; pi < allPanels.length; pi++) {
    var panel = allPanels[pi];
    if (panel.location === "bottom") {
        panel.floating = false;
        panel.lengthMode = "fill";
    }

    var widgets = panel.widgets();
    for (var wi = 0; wi < widgets.length; wi++) {
        var w = widgets[wi];
        if (w.type === "org.kde.plasma.icontasks") {
            w.currentConfigGroup = ["General"];
            w.writeConfig("showOnlyCurrentScreen", true);
            w.writeConfig("indicateAudioStreams", false);
            w.writeConfig("tooltipControls", false);
            if (panel.screen === 0) {
                w.writeConfig("launchers", "preferred://filemanager,preferred://browser");
            } else {
                w.writeConfig("launchers", "");
            }
        } else if (w.type === "org.kde.plasma.systemtray") {
            w.currentConfigGroup = [];
            var systrayId = w.readConfig("SystrayContainmentId");
            if (systrayId) {
                var systray = desktopById(systrayId);
                if (systray) {
                    systray.currentConfigGroup = ["General"];
                    systray.writeConfig("showAllItems", false);
                    systray.writeConfig("iconSpacing", 0);
                    systray.writeConfig("scaleIconsToFit", false);
                    systray.writeConfig("shownItems", SYSTRAY_SHOWN_ITEMS);
                    systray.writeConfig("extraItems", SYSTRAY_EXTRA_ITEMS);
                    systray.writeConfig("hiddenItems", SYSTRAY_HIDDEN_ITEMS);
                    print("OK: SystemTray (containment " + systrayId + ") configurado.\n");
                }
            } else {
                // Plasma 6.8+: systemtray aninhado grava diretamente em [General] do applet
                w.currentConfigGroup = ["General"];
                w.writeConfig("showAllItems", false);
                w.writeConfig("iconSpacing", 0);
                w.writeConfig("scaleIconsToFit", false);
                w.writeConfig("shownItems", SYSTRAY_SHOWN_ITEMS);
                w.writeConfig("extraItems", SYSTRAY_EXTRA_ITEMS);
                w.writeConfig("hiddenItems", SYSTRAY_HIDDEN_ITEMS);
                print("OK: SystemTray (aninhado Plasma 6.8+) configurado.\n");
            }
        }
    }
}

// Desktops: preservar wallpaperPlugin e adicionar org.yaoshu.desktopclock na Tela 0
var allDesktops = desktops();
for (var di = 0; di < allDesktops.length; di++) {
    var d = allDesktops[di];
    var savedWallpaper = d.wallpaperPlugin;
    if (savedWallpaper) {
        d.wallpaperPlugin = savedWallpaper;
    }

    if (ADD_DESKTOP_CLOCK && d.screen === 0) {
        var hasClock = false;
        var dWidgets = d.widgets();
        for (var dw = 0; dw < dWidgets.length; dw++) {
            if (dWidgets[dw].type === "org.yaoshu.desktopclock") {
                hasClock = true;
                break;
            }
        }
        if (!hasClock) {
            var geo = screenGeometry(0);
            var clockW = 380;
            var clockH = 136;
            var clockX = 48;
            var clockY = 42;
            if (geo && geo.width > clockW + 48) {
                clockX = Math.round(geo.width - clockW - 48);
            }
            d.addWidget("org.yaoshu.desktopclock", clockX, clockY, clockW, clockH);
            print("OK: org.yaoshu.desktopclock adicionado na Área de Trabalho da Tela 0 (topo direito).");
        } else {
            print("INFO: org.yaoshu.desktopclock já presente na Área de Trabalho da Tela 0.");
        }
    }
}
EOF
)

    JS_OUTPUT="$(qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$PLASMA_JS" 2>&1 || true)"
    if [ -n "$JS_OUTPUT" ]; then
        while IFS= read -r line; do
            case "$line" in
                OK:*)
                    echo "  [✓] ${line#OK: }"
                    ;;
                WARN:*)
                    echo "  [AVISO] ${line#WARN: }"
                    ;;
                INFO:*)
                    echo "  [i] ${line#INFO: }"
                    ;;
                "")
                    ;;
                *)
                    echo "  [PlasmaShell] $line"
                    ;;
            esac
        done <<< "$JS_OUTPUT"
    fi

    # Aguarda flush em disco dos IDs criados pelo plasmashell
    sleep 1
else
    echo "  [AVISO] Serviço DBus 'org.kde.plasmashell' indisponível (ou qdbus6 ausente)."
    echo "          Pulando criação dinâmica via evaluateScript e aplicando persistência em disco."
fi

# ------------------------------------------------------------------------------
# 5. Persistência segura no disco (plasmashellrc e desktop-appletsrc)
#    Para evitar que o plasmashell ativo sobrescreva as chaves ao desligar,
#    paramos o serviço antes de gravar no disco e garantimos seu reinício via trap.
#    Todas as buscas grep usam '|| true' para segurança sob 'set -euo pipefail'.
# ------------------------------------------------------------------------------
PLASMA_STOPPED_FOR_WRITE=false
restart_plasma_if_stopped() {
    if [ "$PLASMA_STOPPED_FOR_WRITE" = true ]; then
        PLASMA_STOPPED_FOR_WRITE=false
        systemctl --user start plasma-plasmashell.service >/dev/null 2>&1 || true
    fi
}
trap restart_plasma_if_stopped EXIT

if [ "$NO_RESTART" = false ] && command -v systemctl >/dev/null 2>&1 && systemctl --user is-active --quiet plasma-plasmashell.service 2>/dev/null; then
    echo "  -> Pausando plasma-plasmashell.service para gravar configurações em disco sem sobrescrita..."
    systemctl --user stop plasma-plasmashell.service
    PLASMA_STOPPED_FOR_WRITE=true
fi

if [ -f "$PLASMASHELLRC" ]; then
    echo "  -> Persistindo geometria e superfície ($SURFACE -> panelOpacity=$PANEL_OPACITY) em plasmashellrc..."
    mapfile -t PANEL_NUMS < <({ grep -oP '\[PlasmaViews\]\[Panel \K[0-9]+' "$PLASMASHELLRC" 2>/dev/null || true; } | sort -u)
    if [ "${#PANEL_NUMS[@]}" -gt 0 ]; then
        for panel_num in "${PANEL_NUMS[@]}"; do
            [ -z "$panel_num" ] && continue
            kwriteconfig6 --file "$PLASMASHELLRC" --group "PlasmaViews" --group "Panel $panel_num" --key "floating" 0
            kwriteconfig6 --file "$PLASMASHELLRC" --group "PlasmaViews" --group "Panel $panel_num" --key "panelLengthMode" 0
            kwriteconfig6 --file "$PLASMASHELLRC" --group "PlasmaViews" --group "Panel $panel_num" --key "panelOpacity" "$PANEL_OPACITY"
            echo "  [✓] Panel $panel_num: floating=0, panelLengthMode=0, panelOpacity=$PANEL_OPACITY"
        done
    else
        echo "  [i] Nenhuma seção [PlasmaViews][Panel N] encontrada em plasmashellrc."
    fi
else
    echo "  [i] Arquivo não encontrado: $PLASMASHELLRC"
fi

if [ -f "$APPLETSRC" ]; then
    echo "  -> Persistindo desktopcontainment, icontasks e systemtray em desktop-appletsrc..."

    # 5.1. Ocultar ícones da Área de Trabalho (org.kde.plasma.folder -> org.kde.desktopcontainment)
    mapfile -t ALL_CONTAINMENTS < <({ grep -oP '\[Containments\]\[\K[0-9]+(?=\])' "$APPLETSRC" 2>/dev/null || true; } | sort -u)
    declare -A UPDATED_SYSTRAY_CIDS=()

    for c in "${ALL_CONTAINMENTS[@]}"; do
        [ -z "$c" ] && continue
        plugin="$(kreadconfig6 --file "$APPLETSRC" --group Containments --group "$c" --key plugin 2>/dev/null || true)"
        if [ "$plugin" = "org.kde.plasma.folder" ]; then
            kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --key plugin "org.kde.desktopcontainment"
            echo "  [✓] Containment $c: org.kde.plasma.folder -> org.kde.desktopcontainment"
        fi
    done

    # 5.2. Persistir icontasks e localizar SystrayContainmentId dos applets systemtray
    mapfile -t APPLET_CONTAINMENTS < <({ grep -oP '\[Containments\]\[\K[0-9]+(?=\]\[Applets\])' "$APPLETSRC" 2>/dev/null || true; } | sort -u)

    for c in "${APPLET_CONTAINMENTS[@]}"; do
        [ -z "$c" ] && continue
        mapfile -t APPLETS < <({ grep -oP "\[Containments\]\[${c}\]\[Applets\]\[\K[0-9]+(?=\])" "$APPLETSRC" 2>/dev/null || true; } | sort -u)
        for a in "${APPLETS[@]}"; do
            [ -z "$a" ] && continue
            plugin="$(kreadconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --key plugin 2>/dev/null || true)"

            if [ "$plugin" = "org.kde.plasma.icontasks" ]; then
                c_screen="$(kreadconfig6 --file "$APPLETSRC" --group Containments --group "$c" --key lastScreen --default 0 2>/dev/null || echo 0)"
                kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group Configuration --group General --key showOnlyCurrentScreen true
                kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group Configuration --group General --key indicateAudioStreams false
                kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group Configuration --group General --key tooltipControls false
                if [ "$c_screen" = "0" ]; then
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group Configuration --group General --key launchers "preferred://filemanager,preferred://browser"
                else
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group Configuration --group General --key launchers ""
                fi
                echo "  [✓] IconTasks (Containment $c / screen=$c_screen / Applet $a) persistido."
            elif [ "$plugin" = "org.kde.plasma.systemtray" ]; then
                systray_cid="$(kreadconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group Configuration --key SystrayContainmentId 2>/dev/null || true)"
                if [ -n "$systray_cid" ]; then
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$systray_cid" --group General --key showAllItems false
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$systray_cid" --group General --key iconSpacing 0
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$systray_cid" --group General --key scaleIconsToFit false
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$systray_cid" --group General --key shownItems "$SYSTRAY_SHOWN_ITEMS"
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$systray_cid" --group General --key extraItems "$SYSTRAY_EXTRA_ITEMS"
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$systray_cid" --group General --key hiddenItems "$SYSTRAY_HIDDEN_ITEMS"
                    UPDATED_SYSTRAY_CIDS["$systray_cid"]=1
                    echo "  [✓] SystemTray persistido em [Containments][$systray_cid][General] (via Applet $a)."
                else
                    # Plasma 6.8+: systemtray armazena [General] diretamente sob o Applet
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group General --key showAllItems false
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group General --key iconSpacing 0
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group General --key scaleIconsToFit false
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group General --key shownItems "$SYSTRAY_SHOWN_ITEMS"
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group General --key extraItems "$SYSTRAY_EXTRA_ITEMS"
                    kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group General --key hiddenItems "$SYSTRAY_HIDDEN_ITEMS"
                    echo "  [✓] SystemTray persistido em [Containments][$c][Applets][$a][General] (Plasma 6.8+, seta ^ compacta)."
                fi
            elif [ "$plugin" = "org.kde.plasma.showdesktop" ]; then
                kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --key plugin "org.yaoshu.showdesktop"
                kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group Configuration --group General --key icon --delete
                echo "  [✓] Applet $a migrado: org.kde.plasma.showdesktop -> org.yaoshu.showdesktop (12px)."
            elif [ "$plugin" = "org.yaoshu.controlcenter" ] || [ "$plugin" = "org.yaoshu.calendar" ]; then
                # Remove dimensões popupWidth/popupHeight travadas para o popup abraçar o conteúdo dinamicamente
                kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group Configuration --key popupWidth --delete
                kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group Applets --group "$a" --group Configuration --key popupHeight --delete
                echo "  [✓] Dimensões dinâmicas liberadas para $plugin (Containment $c / Applet $a)."
            fi
        done
    done

    # 5.3. Cobertura para containments diretos org.kde.plasma.private.systemtray não visitados acima
    for c in "${ALL_CONTAINMENTS[@]}"; do
        [ -z "$c" ] && continue
        if [ -n "${UPDATED_SYSTRAY_CIDS[$c]+x}" ]; then
            continue
        fi
        plugin="$(kreadconfig6 --file "$APPLETSRC" --group Containments --group "$c" --key plugin 2>/dev/null || true)"
        if [ "$plugin" = "org.kde.plasma.private.systemtray" ]; then
            kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group General --key showAllItems false
            kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group General --key shownItems "$SYSTRAY_SHOWN_ITEMS"
            kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group General --key extraItems "$SYSTRAY_EXTRA_ITEMS"
            kwriteconfig6 --file "$APPLETSRC" --group Containments --group "$c" --group General --key hiddenItems "$SYSTRAY_HIDDEN_ITEMS"
            echo "  [✓] SystemTray persistido diretamente em [Containments][$c][General]."
        fi
    done
else
    echo "  [i] Arquivo não encontrado: $APPLETSRC"
fi

# ------------------------------------------------------------------------------
# 6. Iniciar / Reiniciar plasma-plasmashell.service para aplicar alterações em disco
# ------------------------------------------------------------------------------
if [ "$NO_RESTART" = false ]; then
    if [ "$PLASMA_STOPPED_FOR_WRITE" = true ]; then
        echo "  -> Iniciando plasma-plasmashell.service..."
        systemctl --user start plasma-plasmashell.service
        PLASMA_STOPPED_FOR_WRITE=false
        echo "  [✓] plasma-plasmashell.service iniciado."
    elif command -v systemctl >/dev/null 2>&1 && systemctl --user is-active --quiet plasma-plasmashell.service 2>/dev/null; then
        echo "  -> Reiniciando plasma-plasmashell.service..."
        systemctl --user restart plasma-plasmashell.service
        echo "  [✓] plasma-plasmashell.service reiniciado."
    else
        echo "  [i] plasma-plasmashell.service não está ativo (ou systemctl indisponível); reinício ignorado."
    fi
else
    echo "  [i] Reinício do plasmashell ignorado (--no-restart)."
fi

echo "==> [plasma-panels] Concluído!"
