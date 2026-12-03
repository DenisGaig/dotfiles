#!/usr/bin/env bash

COLOR_HISTORY="${XDG_STATE_HOME:-$HOME/.local/state}/color-tool/history"

# Ajoute une couleur à l'historique
color_history_add() {
    local color

    color=$(normalize_color "${1:-}") || return 1

    mkdir -p "$(dirname "$COLOR_HISTORY")" || return 1

    # Évite les doublons consécutifs
    if [[ -f "$COLOR_HISTORY" ]] &&
        [[ "$(tail -n 1 "$COLOR_HISTORY")" == "$color" ]]; then
        return 0
    fi

    printf '%s\n' "$color" >>"$COLOR_HISTORY"
}

# Affiche l'historique, du plus récent au plus ancien
color_history_show() {
    if [[ ! -s "$COLOR_HISTORY" ]]; then
        printf 'Historique vide.\n'
        return 0
    fi

    tac "$COLOR_HISTORY"
}

# Vide l'historique
color_history_clear() {
    mkdir -p "$(dirname "$COLOR_HISTORY")" || return 1
    : >"$COLOR_HISTORY"
    printf 'Historique vidé.\n'
}
