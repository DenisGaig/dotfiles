#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Chargement des modules
for module in common inspect convert palette clipboard mix alpha gradient history contrast; do
    source "$SCRIPT_DIR/lib/$module.sh"
done

usage() {
    cat <<'EOF'
Color Tool — outil de manipulation des couleurs avec Pastel

Usage:
  color-tool.sh inspect <couleur>
  color-tool.sh convert <couleur> <format>
  color-tool.sh palette <couleur> <harmonie> [--preview]
  color-tool.sh copy <valeur>
  color-tool.sh random [--preview]
  color-tool.sh mix <couleur1> <couleur2> [fraction] [--preview]
  color-tool.sh alpha <couleur> [opacité]
  color-tool.sh grid
  color-tool.sh gradient <couleur> [nombre] [gris]
  color-tool.sh contrast <texte> <fond>

Commandes :

  inspect       Affiche les propriétés et conversions d'une couleur
  convert       Convertit une couleur dans un autre format
  palette       Génère une harmonie de couleurs
  copy          Copie une valeur dans le presse-papiers
  mix           Mélange deux couleurs
  alpha         Ajoute une opacité à une couleur
  random        Génère une couleur aléatoire
  history       Affiche ou efface l'historique des couleurs
  grid          Ouvre le nuancier interactif Rofi
  gradient      Génère un dégradé vers une couleur grise
  contrast      Vérifie le contraste et la conformité WCAG

Formats :
  hex, rgb, hsl, hsv, lab, lch, cmyk, name, oklch, oklab

Harmonies :
  complementary
  analogous
  triadic

Exemples :
  color-tool.sh inspect "#cba6f7"
  color-tool.sh convert "#cba6f7" hsl
  color-tool.sh palette "#cba6f7" analogous
  color-tool.sh palette "#cba6f7" triadic
  color-tool.sh copy "#cba6f7"
  color-tool.sh grid
  color-tool.sh gradient "#bd93f9"
  color-tool.sh gradient "#bd93f9" 8
  color-tool.sh gradient "#bd93f9" 8 "#b0b0b0"
EOF
}

main() {
    local command="${1:-}"

    case "$command" in
    inspect)
        color_inspect "${2:?Couleur manquante}"
        ;;

    convert)
        color_convert "${2:?Couleur manquante}" "${3:?Format manquant}"
        ;;

    palette)
        local colors

        colors=$(color_palette \
            "${2:?Couleur manquante}" \
            "${3:?Harmonie manquante}") || return 1

        while IFS= read -r color; do
            [[ -n "$color" ]] && color_history_add "$color" || return 1
        done <<<"$colors"

        if [[ "${4:-}" == "--preview" ]]; then
            color_palette_preview "$2" "$3"
        else
            printf '%s\n' "$colors"
        fi
        ;;

    copy)
        color_copy "${2:?Valeur manquante}"
        ;;

    random)
        local color
        color=$(color_random) || return 1

        color_history_add "$color" || return 1

        if [[ "${2:-}" == "--preview" ]]; then
            color_swatch "$color"
        else
            printf '%s\n' "$color"
        fi
        ;;

    mix)
        local fraction="0.5"
        local preview=false
        local color

        if [[ -n "${4:-}" && "$4" != "--preview" ]]; then
            fraction="$4"
        fi

        if [[ "${4:-}" == "--preview" || "${5:-}" == "--preview" ]]; then
            preview=true
        fi

        color=$(color_mix "$2" "$3" "$fraction") || return 1

        color_history_add "$color" || return 1

        if [[ "$preview" == true ]]; then
            color_swatch "$color"
        else
            printf '%s\n' "$color"
        fi
        ;;

    alpha)
        local color

        color=$(color_alpha \
            "${2:?Couleur manquante}" \
            "${3:-50}") || return 1

        color_history_add "$color" || return 1

        printf '%s\n' "$color"
        ;;

    history)
        case "${2:-show}" in
        show)
            color_history_show
            ;;
        clear)
            color_history_clear
            ;;
        *)
            printf 'Usage : color-tool.sh history [show|clear]\n' >&2
            return 1
            ;;
        esac
        ;;

    grid)
        "$SCRIPT_DIR/rofi/color-grid.sh"
        ;;

    gradient)
        local colors

        colors=$(color_gradient \
            "${2:?Couleur manquante}" \
            "${3:-5}" \
            "${4:-#808080}") || return 1

        while IFS= read -r color; do
            [[ -n "$color" ]] && color_history_add "$color" || return 1
        done <<<"$colors"

        printf '%s\n' "$colors"
        ;;

    contrast)
        color_contrast \
            "${2:?Couleur du texte manquante}" \
            "${3:?Couleur du fond manquante}"
        ;;

    help | -h | --help | "")
        usage
        ;;

    *)
        printf 'Commande inconnue : %s\n\n' "$command" >&2
        usage
        return 1
        ;;
    esac
}

main "$@"
