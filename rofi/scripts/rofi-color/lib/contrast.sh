#!/usr/bin/env bash

color_contrast() {
    local foreground
    local background
    local foreground_rgb
    local background_rgb

    local fg_r fg_g fg_b
    local bg_r bg_g bg_b

    # Normalisation des couleurs
    foreground=$(normalize_color "${1:-}") || return 1
    background=$(normalize_color "${2:-}") || return 1

    # Pour le moment, les couleurs transparentes sont refusées.
    if [[ "$foreground" =~ ^#[[:xdigit:]]{8}$ ||
        "$background" =~ ^#[[:xdigit:]]{8}$ ]]; then
        printf 'Erreur : les couleurs avec transparence ne sont pas encore prises en charge.\n' >&2
        return 1
    fi

    # Conversion en RGB sRGB
    foreground_rgb=$(pastel format rgb "$foreground") || return 1
    background_rgb=$(pastel format rgb "$background") || return 1

    # Extraction des composantes RGB
    if [[ "$foreground_rgb" =~ ^rgb\(([0-9]+),[[:space:]]*([0-9]+),[[:space:]]*([0-9]+)\)$ ]]; then
        fg_r="${BASH_REMATCH[1]}"
        fg_g="${BASH_REMATCH[2]}"
        fg_b="${BASH_REMATCH[3]}"
    else
        printf 'Erreur : format RGB inattendu pour la première couleur.\n' >&2
        return 1
    fi

    if [[ "$background_rgb" =~ ^rgb\(([0-9]+),[[:space:]]*([0-9]+),[[:space:]]*([0-9]+)\)$ ]]; then
        bg_r="${BASH_REMATCH[1]}"
        bg_g="${BASH_REMATCH[2]}"
        bg_b="${BASH_REMATCH[3]}"
    else
        printf 'Erreur : format RGB inattendu pour la seconde couleur.\n' >&2
        return 1
    fi

    # Calcul de la luminance relative et du rapport de contraste
    awk \
        -v fr="$fg_r" -v fg="$fg_g" -v fb="$fg_b" \
        -v br="$bg_r" -v bg="$bg_g" -v bb="$bg_b" '
        function linearize(c) {
            c = c / 255

            if (c <= 0.04045)
                return c / 12.92

            return ((c + 0.055) / 1.055) ^ 2.4
        }

        function luminance(r, g, b) {
            return 0.2126 * linearize(r) \
                 + 0.7152 * linearize(g) \
                 + 0.0722 * linearize(b)
        }

        BEGIN {
            fg_lum = luminance(fr, fg, fb)
            bg_lum = luminance(br, bg, bb)

            lighter = (fg_lum > bg_lum) ? fg_lum : bg_lum
            darker  = (fg_lum < bg_lum) ? fg_lum : bg_lum

            ratio = (lighter + 0.05) / (darker + 0.05)

            printf "Rapport de contraste : %.2f:1\n", ratio

            printf "AA - Texte normal : %s\n", \
                (ratio >= 4.5 ? "Conforme" : "Non conforme")

            printf "AAA - Texte normal : %s\n", \
                (ratio >= 7.0 ? "Conforme" : "Non conforme")

            printf "AA - Grand texte : %s\n", \
                (ratio >= 3.0 ? "Conforme" : "Non conforme")

            printf "AAA - Grand texte : %s\n", \
                (ratio >= 4.5 ? "Conforme" : "Non conforme")
        }
    '
}
