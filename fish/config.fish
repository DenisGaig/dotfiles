if status is-interactive
    # Commands to run in interactive sessions can go here
end

# Remove the gretting message.
set -U fish_greeting

# Set the default browser for help fish command.
set -gx BROWSER "brave"

# Color theme.
fish_config theme choose "Dracula Official"

# Propmt stylisé du terminal
starship init fish | source

# Couleurs dans man
set -gx GROFF_NO_SGR 1
set -gx MANPAGER "less -R --use-color -Dd+172 -Du+175"

# alias
alias ll="eza -lha --icons=auto --sort=name --group-directories-first"
alias ls="eza --icons=auto"
alias lt="eza --tree --level=2 --long --icons --git"
alias zed='zeditor'
alias ks="~/.dotfiles/kitty/scripts/ks.sh"
# alias wall='~/.dotfiles/hypr/scripts/random-wallpaper.sh'
alias ya="yazi"
alias mkdir="mkdir -pv"
alias mv="mv -iv"
alias ln="ln -iv"
alias ..="cd .."
alias ...="cd ../../.."
alias ....="cd ../../../.."
alias cd..="cd .."
alias cp="cp -iv"

# alias pour le fuzzy finder tv
alias tvd='cd (tv dirs)'
alias tvf='nv (tv files)'
alias tvt='nv (tv text)'

# alias pour pacman tools
alias plu='pacman-last-update' # date dernière mise a jour
alias pmaj='pacman-list-update' # liste des mises à jour disponibles

# alias de sécurité
alias rm="rm -I --preserve-root"
alias chown="chown --preserve-root"
alias chmod="chmod --preserve-root"
alias chgrp="chgrp --preserve-root"

alias nv="nvim"
alias za="zathura"
#alias nvim-pack="NVIM_APPNAME=nvim-pack nvim" # variable pour changer les chemins XDG pour nvim-pack

# alias youtube à utilser avec ytmp3 'url'
alias yt='yt-dlp -x --audio-format mp3 --embed-metadata --embed-thumbnail --sleep-requests 1 --sleep-interval 5 --cookies-from-browser "firefox:/home/denis/.config/librewolf/librewolf/4iifn97s.default-release" -o "/data/storage/musique/%(title)s.%(ext)s"'
# funcsave yt

# Git alias
alias g="git"
alias gl="git log"
alias gs="git status"
alias ga="git add"
alias gc="git commit -m"
alias gpu="git push"
alias gpl="git pull"
alias gd="git diff"
alias gco="git checkout"
alias gb="git branch"
alias gf="git fetch"
alias gm="git merge"
alias gremo="git remote -v"

alias lg="lazygit"

abbr reload 'source ~/.dotfiles/fish/config.fish'
abbr -a c clear
abbr svu 'sv user'
abbr svs 'sv system'
abbr meteo 'curl wttr.in/medreac?lang=fr'
abbr met 'curl wttr.in/medreac?0q&lang=fr'
abbr fast 'fastfetch -c examples/13'

# ============ FZF ===========
# Utilise CTRL+T pour rechercher des fichiers
# et ATL+C pour rechercher des dossiers et fait automatiquement cd dossier
# =================================

fzf --fish | source
bind --erase \cr # désactive la commande par défaut Ctrl+R pour celle de Atuin
bind --erase -M insert \cr

# => Suite de la configuration de fzf dans ~/.config/fish/conf.d/fzf.fish

# ==== ZOXIDE ET ATUIN ==========
zoxide init fish | source
atuin init fish | source

# tv init fish | source # active television tv (fuzzy finder) avec ctrl+t à la place de fzf

# ===== MISE (gestionnaire de version node, pnpm...) =====
mise activate fish | source

# ======= PATH NPM ET PNPM ==========
# pnpm
set -gx PNPM_HOME "/home/denis/.local/share/pnpm"
if not string match -q -- $PNPM_HOME $PATH
  set -gx PATH "$PNPM_HOME" $PATH
end
# pnpm end
# set -x PATH ~/.npm-global/bin $PATH
fish_add_path ~/.npm-global/bin # fish_add_path n’ajoute pas un dossier déjà présent dans le PATH

# ===== CONFIG DE LIBVIRT pour les VMs ======
set -gx LIBVIRT_DEFAULT_URI qemu:///system

# ===== Charge clé API de Codestral =====
if test -f ~/.dotfiles/fish/secrets.fish
    source ~/.dotfiles/fish/secrets.fish
end
