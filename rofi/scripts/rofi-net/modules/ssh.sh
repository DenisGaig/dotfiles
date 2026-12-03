#!/usr/bin/env bash
# modules/ssh.sh — liste les hôtes de ~/.ssh/config et ouvre une session ssh
# dans un terminal. Les `Include` simples (un niveau) sont suivis.

RN_DIR="${RN_DIR:-$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)}"
# shellcheck source=../lib.sh
source "$RN_DIR/lib.sh"

SSH_CONFIG="${RN_SSH_CONFIG:-$HOME/.ssh/config}"
# Terminal utilisé (même convention que ton `kitty -- nmtui` dans waybar)
RN_TERMINAL="${RN_TERMINAL:-kitty}"

command -v ssh >/dev/null 2>&1 || {
    rn_notify "ssh introuvable"
    exit 1
}
[ -r "$SSH_CONFIG" ] || {
    rn_notify "Fichier introuvable : $SSH_CONFIG"
    exit 1
}

# Fichiers à lire : la config + ses `Include` (chemins relatifs à ~/.ssh)
config_files() {
    local inc f
    printf '%s\n' "$SSH_CONFIG"
    while read -r inc; do
        inc="${inc/#\~/$HOME}"
        [[ "$inc" != /* ]] && inc="$HOME/.ssh/$inc"
        # shellcheck disable=SC2086  # le glob doit s'étendre
        for f in $inc; do [ -f "$f" ] && printf '%s\n' "$f"; done
    done < <(awk 'tolower($1)=="include" {for(i=2;i<=NF;i++) print $i}' "$SSH_CONFIG")
}

# Alias des lignes `Host` : sans motifs (* ? !) ni commentaires
list_aliases() {
    config_files | while read -r f; do
        awk 'tolower($1)=="host" {
           for (i = 2; i <= NF; i++) {
             if ($i ~ /^#/) break
             if ($i !~ /[*?!]/) print $i
           }
         }' "$f"
    done | sort -u
}

# Une ligne par alias : "alias  user@hostname:port" (résolu par `ssh -G`)
list_hosts() {
    local h
    while read -r h; do
        ssh -n -G "$h" 2>/dev/null | awk -v alias="$h" '
      $1 == "hostname" { host = $2 }
      $1 == "user"     { user = $2 }
      $1 == "port"     { port = $2 }
      END { printf "%-20s %s@%s:%s\n", alias, user, host, port }'
    done < <(list_aliases)
}

HOSTS=$(list_hosts)
[ -z "$HOSTS" ] && {
    rn_notify "Aucun hôte trouvé dans $SSH_CONFIG"
    exit 0
}

SELECTED=$(rn_menu "󰣀  SSH" <<<"$HOSTS" | awk '{print $1}')
[ -z "$SELECTED" ] && exit 0

# Garde-fou : l'alias ne doit pas pouvoir être pris pour une option de ssh
if [[ ! "$SELECTED" =~ ^[A-Za-z0-9_][A-Za-z0-9._-]*$ ]]; then
    rn_notify "Alias invalide : $SELECTED"
    exit 1
fi

# setsid -f : le terminal survit à la fermeture de rofi
setsid -f "$RN_TERMINAL" -- ssh "$SELECTED"
