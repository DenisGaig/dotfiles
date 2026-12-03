#!/usr/bin/env bash

color_inspect() {
    local color
    local alpha_hex
    local alpha_decimal
    local alpha_percent

    color=$(normalize_color "$1") || return 1

    printf '\n'
    printf '  Couleur : %s\n\n' "$color"

    pastel color "$color"

    printf '\nConversions :\n'
    printf '  HEX   : %s\n' "$color"
    printf '  RGB   : %s\n' "$(pastel format rgb "$color")"
    printf '  HSL   : %s\n' "$(pastel format hsl "$color")"
    printf '  LAB   : %s\n' "$(pastel format lab "$color")"
    printf '  OKLab : %s\n' "$(pastel format oklab "$color")"
    printf '  OKLCH : %s\n' "$(pastel format oklch "$color")"

    # Analyse du canal alpha si présent
    if [[ "$color" =~ ^#[[:xdigit:]]{8}$ ]]; then
        alpha_hex="${color:7:2}"

        # Conversion hexadécimale vers décimale
        printf -v alpha_decimal '%d' "0x$alpha_hex"

        # Conversion en pourcentage
        alpha_percent=$(awk -v a="$alpha_decimal" \
            'BEGIN { printf "%.1f", a / 255 * 100 }')

        printf '  Alpha : %s %% (0x%s)\n' \
            "$alpha_percent" "$alpha_hex"
    fi
}
