#!/usr/bin/env bash

color_alpha() {
    local color
    local opacity="${2:-50}"
    local alpha

    color=$(normalize_color "${1:-}") || return 1

    # Validation du pourcentage
    if [[ ! "$opacity" =~ ^[0-9]{1,3}$ ]] ||
        ((opacity < 0 || opacity > 100)); then
        printf 'Erreur : opacité invalide (0 à 100).\n' >&2
        return 1
    fi

    # Conversion du pourcentage en fraction
    alpha=$(awk -v opacity="$opacity" \
        'BEGIN { printf "%.2f", opacity / 100 }')

    pastel set alpha "$alpha" "$color" | pastel format hex
}
