#!/usr/bin/env bash
# lib.sh — fonctions communes à rofi-net (à sourcer, pas à exécuter)

# Thème rofi (réutilise celui de wifi-menu.sh)
RN_THEME="${RN_THEME:-$HOME/.config/rofi/rofi-net.rasi}"

# rn_menu PROMPT  — lit les lignes sur stdin, affiche le menu rofi,
# écrit la ligne choisie sur stdout (vide si Échap).
rn_menu() {
    rofi -dmenu -i -p "$1" -theme "$RN_THEME"
}

# rn_password PROMPT — saisie masquée via rofi
rn_password() {
    rofi -dmenu -password -p "$1" -theme "$RN_THEME" </dev/null
}

# rn_notify MESSAGE — notification si notify-send existe, sinon stderr
rn_notify() {
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "rofi-net" "$1"
    else
        printf 'rofi-net: %s\n' "$1" >&2
    fi
}

# rn_todo NOM — placeholder pour un module pas encore écrit
rn_todo() {
    rn_notify "Module « $1 » : pas encore implémenté"
}

# rn_copy TEXTE — copie dans le presse-papiers (wl-copy) et notifie
rn_copy() {
    if ! command -v wl-copy >/dev/null 2>&1; then
        rn_notify "wl-copy introuvable (paquet wl-clipboard)"
        return 1
    fi
    printf '%s' "$1" | wl-copy && rn_notify "Copié : $1"
}
