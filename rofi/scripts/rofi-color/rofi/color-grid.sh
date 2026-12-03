#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

COLOR_TOOL="$HOME/.config/color-tool/color-tool.sh"
THEME="$SCRIPT_DIR/color-grid.rasi"

# Vérification des dépendances
for cmd in pastel rofi; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        printf 'Commande manquante : %s\n' "$cmd" >&2
        exit 1
    fi
done

# Choix du niveau de saturation
saturation=$(
    printf '%s\n' \
        "Vif (85%)" \
        "Doux (55%)" \
        "Désaturé (25%)" \
        "Gris (0%)" |
        rofi -dmenu \
            -i \
            -no-custom \
            -p "SATURATION" \
            -config "$THEME"
) || exit 0

case "$saturation" in
"Vif (85%)") saturation=85 ;;
"Doux (55%)") saturation=55 ;;
"Désaturé (25%)") saturation=25 ;;
"Gris (0%)") saturation=0 ;;
*) exit 0 ;;
esac

# Génération de la grille
declare -a colors=()

# 12 teintes : 0 à 330 degrés
# 8 niveaux de luminosité : 92 à 22 %
for hue in {0..330..30}; do
    for lightness in 92 82 72 62 52 42 32 22; do
        color=$(pastel format hex \
            "hsl(${hue}, ${saturation}%, ${lightness}%)") || exit 1

        colors+=(
            "<span background=\"$color\" foreground=\"$color\">      </span>"
        )
    done
done

# Affichage dans Rofi
selected=$(
    printf '%s\n' "${colors[@]}" |
        rofi -dmenu \
            -i \
            -markup-rows \
            -no-custom \
            -p "NUANCIER" \
            -config "$THEME"
) || exit 0

# Extraction de la couleur sélectionnée
if [[ "$selected" =~ (#[[:xdigit:]]{6}) ]]; then
    color="${BASH_REMATCH[1]}"
else
    exit 1
fi

# Copie dans le presse-papiers via Color Tool
"$COLOR_TOOL" copy "$color" >/dev/null

rofi -e "Couleur copiée : $color" -config "$THEME"
