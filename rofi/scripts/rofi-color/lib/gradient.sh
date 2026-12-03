#!/usr/bin/env bash

color_gradient() {
    local start
    local target
    local steps="${2:-5}"
    local fraction
    local color

    start=$(normalize_color "${1:-}") || return 1
    target=$(normalize_color "${3:-#808080}") || return 1

    # Vérification du nombre de couleurs
    if [[ ! "$steps" =~ ^[0-9]+$ ]] || ((steps < 2)); then
        printf 'Erreur : le nombre de couleurs doit être un entier supérieur ou égal à 2.\n' >&2
        return 1
    fi

    # Génération du dégradé, extrémités comprises
    for ((i = 0; i < steps; i++)); do
        fraction=$(awk -v i="$i" -v steps="$steps" \
            'BEGIN { printf "%.6f", 1 - i / (steps - 1) }')

        color=$(pastel mix \
            --colorspace=Lab \
            --fraction="$fraction" \
            "$start" "$target" |
            pastel format hex) || return 1

        printf '%s\n' "$color"
    done
}
