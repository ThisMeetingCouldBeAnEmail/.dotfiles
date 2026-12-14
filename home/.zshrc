# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:/usr/local/bin:$PATH

export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME=""

plugins=( 
    git
    zsh-autosuggestions
    zsh-syntax-highlighting
)

source $ZSH/oh-my-zsh.sh

eval "$(starship init zsh)"


# Display Pokemon-colorscripts
# Project page: https://gitlab.com/phoneybadger/pokemon-colorscripts#on-other-distros-and-macos
#pokemon-colorscripts --no-title -s -r #without fastfetch
#pokemon-colorscripts --no-title -s -r | fastfetch -c $HOME/.config/fastfetch/config-pokemon.jsonc --logo-type file-raw --logo-height 10 --logo-width 5 --logo -

# fastfetch. Will be disabled if above colorscript was chosen to install
fastfetch

# Set-up icons for files/directories in terminal using lsd
alias ls='lsd'
alias l='ls -l'
alias la='ls -a'
alias lla='ls -la'
alias lg='ls -l --git'
alias lt='ls --tree'


# apple palette for fzf, bat, btop, lazygit and delta (themes live in ~/.config)
command -v bat >/dev/null || alias bat='batcat'
export FZF_DEFAULT_OPTS="--height=45% --layout=reverse --border=rounded --info=inline-right \
  --prompt='❯ ' --pointer='▌' --marker='●' --separator='─' \
  --color=fg:#f2f2f7,bg:-1,hl:#ff9f0a,fg+:#ffffff,bg+:#2c2c2e,hl+:#ff9f0a \
  --color=border:#48484a,label:#8e8e93,prompt:#0a84ff,pointer:#0a84ff,marker:#32d74b \
  --color=spinner:#bf5af2,info:#636366,header:#64d2ff,query:#f2f2f7,gutter:-1"
export FZF_CTRL_T_OPTS="--preview 'batcat --color=always --line-range :200 {} 2>/dev/null'"
command -v fzf >/dev/null && source <(fzf --zsh)

# file names in apple colours (lsd, eza, ls, tab completion), man pages through bat
c() { printf '38;2;%d;%d;%d' 0x${1:1:2} 0x${1:3:2} 0x${1:5:2}; }
export LS_COLORS="di=1;$(c '#0a84ff'):ln=$(c '#64d2ff'):so=$(c '#bf5af2'):pi=$(c '#ffd60a'):ex=$(c '#32d74b'):\
bd=$(c '#ff9f0a'):cd=$(c '#ff9f0a'):or=$(c '#ff453a'):mi=$(c '#ff453a'):su=$(c '#ff375f'):sg=$(c '#ff375f'):\
tw=1;$(c '#0a84ff'):ow=1;$(c '#0a84ff'):fi=$(c '#f2f2f7'):\
*.tar=$(c '#ff375f'):*.gz=$(c '#ff375f'):*.zip=$(c '#ff375f'):*.xz=$(c '#ff375f'):*.zst=$(c '#ff375f'):*.7z=$(c '#ff375f'):*.deb=$(c '#ff375f'):\
*.png=$(c '#bf5af2'):*.jpg=$(c '#bf5af2'):*.jpeg=$(c '#bf5af2'):*.svg=$(c '#bf5af2'):*.gif=$(c '#bf5af2'):*.webp=$(c '#bf5af2'):\
*.mp3=$(c '#ff9f0a'):*.flac=$(c '#ff9f0a'):*.mp4=$(c '#ff9f0a'):*.mkv=$(c '#ff9f0a'):\
*.md=$(c '#ffd60a'):*.pdf=$(c '#ff453a'):*.conf=$(c '#aeaeb2'):*.json=$(c '#aeaeb2'):*.yaml=$(c '#aeaeb2'):*.yml=$(c '#aeaeb2'):*.toml=$(c '#aeaeb2'):\
*.log=$(c '#636366'):*.bak=$(c '#636366'):*.tmp=$(c '#636366'):*~=$(c '#636366')"
unfunction c
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
export MANPAGER="sh -c 'col -bx | batcat -l man -p'"
export MANROFFOPT="-c"
