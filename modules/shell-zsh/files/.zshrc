# ==============================================================================
# ZSH CONFIGURAÇÃO NATIVA & LEVE
# Repositório: my-yao-shu
# Prompt: <pasta_atual>> | Atalhos de Editor de Texto & Seleção Shift
# ==============================================================================

# Variáveis de Ambiente e PATH
export PATH="$HOME/.local/bin:$PATH"

# 1. Histórico de Comandos
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt appendhistory
setopt sharehistory
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_reduce_blanks

# 2. Autocompletion Interativo com Navegação por Setas (Tab)
autoload -Uz compinit && compinit -C -q 2>/dev/null
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# 3. Busca no Histórico por Prefixo (Setas Cima / Baixo)
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search

# 4. Prompt com Apenas a Pasta Atual e Git Integrado
autoload -Uz vcs_info
setopt prompt_subst
zstyle ':vcs_info:*' enable git
zstyle ':vcs_info:git:*' formats ' %F{blue}(%b)%F{green}'

# Definir o título da aba do terminal com apenas o nome da pasta atual (%1~)
set_terminal_title() {
  print -Pn "\e]2;%1~\a"
}
typeset -ga chpwd_functions precmd_functions
chpwd_functions+=(set_terminal_title)
precmd_functions+=(vcs_info set_terminal_title)

# Formato do prompt: <pasta_atual> (branch) > com cores ANSI adaptativas
PROMPT='%F{green}%1~${vcs_info_msg_0_}>%f '

# 5. Destaque Visual da Seleção (Adaptativo ao tema do terminal)
zle_highlight=(region:standout)

# 6. Atalhos de Seleção com Shift (Estilo Windows / VS Code / PowerShell)
shift-left() { (( ! REGION_ACTIVE )) && { MARK=$CURSOR; REGION_ACTIVE=1; }; zle backward-char; }
shift-right() { (( ! REGION_ACTIVE )) && { MARK=$CURSOR; REGION_ACTIVE=1; }; zle forward-char; }
shift-word-left() { (( ! REGION_ACTIVE )) && { MARK=$CURSOR; REGION_ACTIVE=1; }; zle backward-word; }
shift-word-right() { (( ! REGION_ACTIVE )) && { MARK=$CURSOR; REGION_ACTIVE=1; }; zle forward-word; }
shift-home() { (( ! REGION_ACTIVE )) && { MARK=$CURSOR; REGION_ACTIVE=1; }; zle beginning-of-line; }
shift-end() { (( ! REGION_ACTIVE )) && { MARK=$CURSOR; REGION_ACTIVE=1; }; zle end-of-line; }

zle -N shift-left
zle -N shift-right
zle -N shift-word-left
zle -N shift-word-right
zle -N shift-home
zle -N shift-end

# Movimentação comum sem Shift desativa a seleção
normal-left() { REGION_ACTIVE=0; zle backward-char; }
normal-right() { REGION_ACTIVE=0; zle forward-char; }
normal-word-left() { REGION_ACTIVE=0; zle backward-word; }
normal-word-right() { REGION_ACTIVE=0; zle forward-word; }
normal-home() { REGION_ACTIVE=0; zle beginning-of-line; }
normal-end() { REGION_ACTIVE=0; zle end-of-line; }

zle -N normal-left
zle -N normal-right
zle -N normal-word-left
zle -N normal-word-right
zle -N normal-home
zle -N normal-end

# Backspace apaga texto selecionado se houver seleção
smart-backspace() {
  if (( REGION_ACTIVE )); then
    zle kill-region
    REGION_ACTIVE=0
  else
    zle backward-delete-char
  fi
}
zle -N smart-backspace

# Mapeamentos de Navegação e Teclas
bindkey '^?' smart-backspace
bindkey '^H' backward-kill-word      # Ctrl + Backspace
bindkey '^[[3;5~' kill-word           # Ctrl + Delete

bindkey '^[[D' normal-left
bindkey '^[[C' normal-right
bindkey '^[[1;5D' normal-word-left   # Ctrl + Seta Esquerda
bindkey '^[[1;5C' normal-word-right  # Ctrl + Seta Direita
bindkey '^[[H' normal-home           # Home
bindkey '^[[F' normal-end            # End

bindkey '^[[1;2D' shift-left         # Shift + Seta Esquerda
bindkey '^[[1;2C' shift-right        # Shift + Seta Direita
bindkey '^[[1;6D' shift-word-left    # Ctrl + Shift + Seta Esquerda
bindkey '^[[1;6C' shift-word-right   # Ctrl + Shift + Seta Direita
bindkey '^[[1;2H' shift-home         # Shift + Home
bindkey '^[[1;2F' shift-end          # Shift + End

# Desfazer (Ctrl+Z) e Refazer (Ctrl+Shift+Z vindo do Kitty)
bindkey '^Z' undo
bindkey '\e[90;6u' redo

# 7. Copiar (Ctrl+C) e Colar (Ctrl+V) Inteligentes com Clipboard do Wayland
smart-copy-or-break() {
  if (( REGION_ACTIVE )); then
    local sel
    if (( CURSOR < MARK )); then
      sel="${BUFFER[CURSOR+1,MARK]}"
    else
      sel="${BUFFER[MARK+1,CURSOR]}"
    fi
    if command -v wl-copy >/dev/null 2>&1; then
      printf '%s' "$sel" | wl-copy
    fi
    REGION_ACTIVE=0
    zle redisplay
  else
    zle send-break
  fi
}
zle -N smart-copy-or-break
bindkey '\e[67;6u' smart-copy-or-break

smart-paste() {
  if command -v wl-paste >/dev/null 2>&1; then
    local clip
    clip="$(wl-paste --no-newline 2>/dev/null)"
    if [[ -n "$clip" ]]; then
      if (( REGION_ACTIVE )); then
        zle kill-region
        REGION_ACTIVE=0
      fi
      LBUFFER+="$clip"
    fi
  else
    zle yank
  fi
}
zle -N smart-paste
bindkey '^V' smart-paste
