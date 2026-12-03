#!/usr/bin/env bash

color_mix() {
    local color1
    local color2
    local fraction="${3:-0.5}"
    local mixed

    color1=$(normalize_color "${1:-}") || return 1
    color2=$(normalize_color "${2:-}") || return 1

    # Vérification du format de la fraction
    if [[ ! "$fraction" =~ ^([0-9]+([.][0-9]*)?|[.][0-9]+)$ ]]; then
        printf 'Erreur : fraction invalide : %s\n' "$fraction" >&2
        return 1
    fi

    # Vérification de l'intervalle [0, 1]
    if ! awk -v f="$fraction" 'BEGIN { exit !(f >= 0 && f <= 1) }'; then
        printf 'Erreur : la fraction doit être comprise entre 0 et 1.\n' >&2
        return 1
    fi

    mixed=$(pastel mix --fraction="$fraction" "$color1" "$color2" |
        pastel format hex) || return 1

    printf '%s\n' "$mixed"
}
