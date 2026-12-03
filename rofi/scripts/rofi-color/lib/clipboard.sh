#!/usr/bin/env bash

color_copy() {
    require_command wl-copy || return 1

    if [[ -z "${1:-}" ]]; then
        printf 'Erreur : aucune valeur à copier.\n' >&2
        return 1
    fi

    printf '%s' "$1" | wl-copy
    printf 'Copié : %s\n' "$1"
}
