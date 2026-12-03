#!/usr/bin/env bash

# Affiche un échantillon coloré avec son code HEX
color_swatch() {
    local color="$1"
    local text_color

    text_color=$(pastel textcolor "$color" | pastel format hex)

    pastel paint --on "$color" "$text_color" "  $color  "
}

# Affiche un bloc de couleur sans retour à la ligne
color_swatch_block() {
    local color="$1"
    local text_color

    text_color=$(pastel textcolor "$color" | pastel format hex) || return 1

    pastel paint -n --on "$color" "$text_color" "              "
}

# Génère une harmonie de couleurs
color_palette() {
    local color
    local harmony="${2:-}"
    local color1
    local color2

    color=$(normalize_color "${1:-}") || return 1

    case "$harmony" in
    complementary)
        pastel rotate 180 "$color" | pastel format hex
        ;;

    analogous)
        color1=$(pastel rotate -- -30 "$color" | pastel format hex) || return 1
        color2=$(pastel rotate 30 "$color" | pastel format hex) || return 1

        printf '%s\n%s\n%s\n' "$color" "$color1" "$color2"
        ;;

    triadic)
        color1=$(pastel rotate -- -120 "$color" | pastel format hex) || return 1
        color2=$(pastel rotate 120 "$color" | pastel format hex) || return 1

        printf '%s\n%s\n%s\n' "$color" "$color1" "$color2"
        ;;

    *)
        printf 'Harmonie inconnue : %s\n' "$harmony" >&2
        return 1
        ;;
    esac
}
# Affiche une palette horizontalement
color_palette_preview() {
    local color="$1"
    local harmony="$2"
    local palette
    local -a colors

    palette=$(color_palette "$color" "$harmony") || return 1

    mapfile -t colors <<<"$palette"

    # Première ligne : échantillons colorés
    for color in "${colors[@]}"; do
        color_swatch_block "$color" || return 1
        printf '  '
    done

    printf '\n'

    # Deuxième ligne : codes HEX
    for color in "${colors[@]}"; do
        printf '  %-14s' "$color"
    done

    printf '\n'
}

# Génère une couleur aléatoire au format HEX
color_random() {
    pastel random | sed -n '1p' | pastel format hex
}
