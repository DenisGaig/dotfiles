#!/usr/bin/env bash

require_command() {
    if ! command -v "$1" >/dev/null 2>&1; then
        printf 'Erreur : commande manquante : %s\n' "$1" >&2
        return 1
    fi
}

normalize_color() {
    local color="${1:-}"
    local normalized

    if [[ -z "$color" ]]; then
        printf 'Erreur : couleur manquante.\n' >&2
        return 1
    fi

    require_command pastel || return 1

    if ! normalized=$(pastel format hex "$color" 2>/dev/null) ||
        [[ -z "$normalized" ]]; then
        printf 'Erreur : couleur invalide : %s\n' "$color" >&2
        return 1
    fi

    printf '%s\n' "$normalized"
}
