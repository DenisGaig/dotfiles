#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
COLOR_TOOL="$HOME/.config/rofi/scripts/rofi-color/color-tool.sh"
THEME="$SCRIPT_DIR/color-tool.rasi"

# Affiche un message dans Rofi
message() {
    rofi -e "$1" -config "$THEME"
}

# Demande une saisie
input() {
    local prompt="$1"
    local initial="${2:-}"

    printf '%s' "$initial" |
        rofi -dmenu -p "$prompt" -config "$THEME"
}

# Menu de sélection
select_menu() {
    local prompt="$1"
    shift

    printf '%s\n' "$@" |
        rofi -dmenu -i -p "$prompt" -config "$THEME"
}

# Affiche une liste de couleurs et permet de sélectionner ou copier
select_color() {
    local colors="$1"
    local color
    local selected
    local count
    local -a entries=()

    # Compter les couleurs
    count=$(grep -c '.' <<<"$colors")

    # Ajouter l'option uniquement pour plusieurs couleurs
    if ((count > 1)); then
        entries+=(
            '<span foreground="#50fa7b">󰆏</span>  Copier toutes les couleurs'
        )
    fi

    # Construction de la liste des couleurs
    while IFS= read -r color; do
        [[ -z "$color" ]] && continue

        entries+=(
            "<span foreground=\"$color\">████</span>  $color"
        )
    done <<<"$colors"

    selected=$(printf '%s\n' "${entries[@]}" |
        rofi -dmenu -i -markup-rows -p "CHOISIR UNE COULEUR" \
            -config "$THEME") || return 0

    # Copier toutes les couleurs
    if [[ "$selected" == *"Copier toutes les couleurs"* ]]; then
        "$COLOR_TOOL" copy "$colors" >/dev/null || {
            message "Impossible de copier la palette."
            return 0
        }

        message "Toutes les couleurs ont été copiées."
        return 0
    fi

    # Récupérer le code HEX de la ligne sélectionnée
    selected=$(grep -oE '#[[:xdigit:]]{6,8}' <<<"$selected" | tail -n 1)

    [[ -z "$selected" ]] && return 0

    "$COLOR_TOOL" copy "$selected" >/dev/null
    message "Copié : $selected"
}

# Affiche une valeur et permet de la copier
select_value() {
    local value="$1"
    local selected

    selected=$(printf '%s\n' "$value" |
        rofi -dmenu -i -p "ENTRÉE POUR COPIER" \
            -config "$THEME") || return 0

    [[ -z "$selected" ]] && return 0

    "$COLOR_TOOL" copy "$selected" >/dev/null
    message "Copié : $selected"
}

# Sous-menu Palette
palette_menu() {
    local color
    local harmony
    local palette

    color=$(input "COULEUR DE DÉPART") || return 0
    [[ -z "$color" ]] && return 0

    # Normalisation et validation
    color=$("$COLOR_TOOL" convert "$color" hex) || {
        message "Couleur invalide : $color"
        return 0
    }

    harmony=$(select_menu "HARMONIE" \
        "Complémentaire" \
        "Analogue" \
        "Triadique") || return 0

    case "$harmony" in
    "Complémentaire") harmony="complementary" ;;
    "Analogue") harmony="analogous" ;;
    "Triadique") harmony="triadic" ;;
    *) return 0 ;;
    esac

    palette=$("$COLOR_TOOL" palette "$color" "$harmony") || {
        message "Impossible de générer la palette."
        return 0
    }

    select_color "$palette"
}

# Sous-menu Mix
mix_menu() {
    local color1
    local color2
    local fraction
    local mixed

    color1=$(input "PREMIÈRE COULEUR") || return 0
    [[ -z "$color1" ]] && return 0

    color2=$(input "DEUXIÈME COULEUR") || return 0
    [[ -z "$color2" ]] && return 0

    fraction=$(input "PROPORTION DE LA PREMIÈRE COULEUR" "0.5") || return 0
    [[ -z "$fraction" ]] && fraction="0.5"

    mixed=$("$COLOR_TOOL" mix "$color1" "$color2" "$fraction") || {
        message "Impossible de mélanger les couleurs. Vérifie les valeurs saisies."
        return 0
    }

    select_color "$mixed"
}

# Sous-menu Dégradé
gradient_menu() {
    local color
    local steps
    local target
    local gradient

    color=$(input "COULEUR DE DÉPART") || return 0
    [[ -z "$color" ]] && return 0

    steps=$(input "NOMBRE DE COULEURS" "5") || return 0
    [[ -z "$steps" ]] && steps="5"

    target=$(input "COULEUR GRISE CIBLE" "#808080") || return 0
    [[ -z "$target" ]] && target="#808080"

    gradient=$("$COLOR_TOOL" gradient "$color" "$steps" "$target") || {
        message "Impossible de générer le dégradé. Vérifie les valeurs saisies."
        return 0
    }

    select_color "$gradient"
}

# Sous-menu Inspection
inspect_menu() {
    local color
    local hex
    local rgb
    local hsl
    local lab
    local oklab
    local oklch
    local text_color
    local alpha_hex
    local alpha_decimal
    local alpha_percent
    local -a rows=()

    color=$(input "COULEUR À INSPECTER") || return 0
    [[ -z "$color" ]] && return 0

    # Normalisation et validation
    hex=$("$COLOR_TOOL" convert "$color" hex) || {
        message "Couleur invalide : $color"
        return 0
    }

    # Récupération des conversions
    rgb=$("$COLOR_TOOL" convert "$hex" rgb) || return 0
    hsl=$("$COLOR_TOOL" convert "$hex" hsl) || return 0
    lab=$("$COLOR_TOOL" convert "$hex" lab) || return 0
    oklab=$("$COLOR_TOOL" convert "$hex" oklab) || return 0
    oklch=$("$COLOR_TOOL" convert "$hex" oklch) || return 0

    # Choix d'une couleur de texte contrastée
    text_color=$(pastel textcolor "$hex" | pastel format hex) || return 0

    # Construction des lignes
    rows+=(
        "<span background=\"$hex\" foreground=\"$text_color\">       ÉCHANTILLON : $hex       </span>"
        "<span foreground=\"#bd93f9\">HEX</span>    $hex"
        "<span foreground=\"#8be9fd\">RGB</span>    $rgb"
        "<span foreground=\"#ff79c6\">HSL</span>    $hsl"
        "<span foreground=\"#50fa7b\">LAB</span>    $lab"
        "<span foreground=\"#ffb86c\">OKLab</span>  $oklab"
        "<span foreground=\"#8be9fd\">OKLCH</span>  $oklch"
    )

    # Affichage de l'alpha uniquement si inférieur à 100 %
    if [[ "$hex" =~ ^#[[:xdigit:]]{8}$ ]]; then
        alpha_hex="${hex:7:2}"
        printf -v alpha_decimal '%d' "0x$alpha_hex"

        alpha_percent=$(awk -v a="$alpha_decimal" \
            'BEGIN { printf "%.1f", a / 255 * 100 }')

        if ((alpha_decimal < 255)); then
            rows+=("<span foreground=\"#ff79c6\">ALPHA</span>  ${alpha_percent} % (0x${alpha_hex})")
        fi
    fi

    # Affichage dans Rofi
    printf '%s\n' "${rows[@]}" |
        rofi -dmenu -i -markup-rows \
            -no-custom \
            -p "INSPECTION" \
            -config "$THEME" >/dev/null
}

# Sous-menu Conversion
convert_menu() {
    local color
    local format
    local converted

    color=$(input "COULEUR À CONVERTIR") || return 0
    [[ -z "$color" ]] && return 0

    format=$(select_menu "FORMAT DE SORTIE" \
        "HEX" \
        "RGB" \
        "HSL" \
        "LAB" \
        "OKLab" \
        "OKLch") || return 0

    case "$format" in
    HEX) format="hex" ;;
    RGB) format="rgb" ;;
    HSL) format="hsl" ;;
    LAB) format="lab" ;;
    OKLab) format="oklab" ;;
    OKLch) format="oklch" ;;
    *) return 0 ;;
    esac

    converted=$("$COLOR_TOOL" convert "$color" "$format") || {
        message "Impossible de convertir cette couleur."
        return 0
    }

    select_value "$converted"
}

alpha_menu() {
    local color
    local original
    local opacity
    local result
    local choice

    color=$(input "COULEUR À MODIFIER") || return 0
    [[ -z "$color" ]] && return 0

    original=$("$COLOR_TOOL" convert "$color" hex) || {
        message "Couleur invalide."
        return 0
    }

    while true; do
        opacity=$(input "OPACITÉ (0 à 100 %)" "50") || return 0
        [[ -z "$opacity" ]] && return 0

        result=$("$COLOR_TOOL" alpha "$original" "$opacity") || {
            message "Impossible de modifier la transparence. Vérifie l'opacité."
            continue
        }

        choice=$(printf '%s\n' \
            "<span foreground=\"$original\">████</span>  Original : $original" \
            "<span foreground=\"$result\">████</span>  Résultat : $result" \
            '<span foreground="#bd93f9">󰑓</span>  Modifier l’opacité' |
            rofi -dmenu -i -markup-rows -p "APERÇU DE LA TRANSPARENCE" \
                -config "$THEME") || return 0

        case "$choice" in
        *"Modifier l’opacité"*)
            continue
            ;;
        *"Résultat :"*)
            "$COLOR_TOOL" copy "$result" >/dev/null
            message "Copié : $result"
            return 0
            ;;
        *)
            return 0
            ;;
        esac
    done
}

# Sous-menu Copie
copy_menu() {
    local color

    color=$(input "COULEUR À COPIER") || return 0
    [[ -z "$color" ]] && return 0

    # Normalise et valide la couleur
    color=$("$COLOR_TOOL" convert "$color" hex) || {
        message "Couleur invalide : $color"
        return 0
    }

    "$COLOR_TOOL" copy "$color" >/dev/null || {
        message "Impossible de copier la couleur."
        return 0
    }

    message "Copié : $color"
}

# Sous-menu Historique
history_menu() {
    local colors
    local choice

    colors=$("$COLOR_TOOL" history show) || {
        message "Impossible de lire l'historique."
        return 0
    }

    if [[ -z "$colors" || "$colors" == "Historique vide." ]]; then
        message "Historique vide."
        return 0
    fi

    choice=$(select_menu "HISTORIQUE" \
        "Afficher les couleurs" \
        "Vider l'historique") || return 0

    case "$choice" in
    "Afficher les couleurs")
        select_color "$colors"
        ;;
    "Vider l'historique")
        history_clear_menu
        ;;
    esac
}

# Sous-menu pour vider l'historique
history_clear_menu() {
    local choice

    choice=$(select_menu "VIDER L'HISTORIQUE ?" \
        "Non, conserver l'historique" \
        "Oui, supprimer toutes les couleurs") || return 0

    case "$choice" in
    "Oui, supprimer toutes les couleurs")
        "$COLOR_TOOL" history clear >/dev/null || {
            message "Impossible de vider l'historique."
            return 0
        }

        message "Historique vidé."
        ;;
    *)
        return 0
        ;;
    esac
}

# Sous-menu Couleur aléatoire
random_menu() {
    local color

    color=$("$COLOR_TOOL" random) || {
        message "Impossible de générer une couleur aléatoire."
        return 0
    }

    select_color "$color"
}

contrast_menu() {
    local foreground
    local background
    local new_foreground
    local new_background
    local result
    local line
    local entry
    local choice

    local -a entries=()

    # Saisie initiale des couleurs
    foreground=$(input "COULEUR DU TEXTE") || return 0
    [[ -z "$foreground" ]] && return 0

    foreground=$("$COLOR_TOOL" convert "$foreground" hex) || {
        message "Couleur du texte invalide."
        return 0
    }

    background=$(input "COULEUR DU FOND") || return 0
    [[ -z "$background" ]] && return 0

    background=$("$COLOR_TOOL" convert "$background" hex) || {
        message "Couleur du fond invalide."
        return 0
    }

    while true; do
        result=$("$COLOR_TOOL" contrast "$foreground" "$background") || {
            message "Impossible de calculer le contraste."
            return 0
        }

        entries=()

        # Aperçu du texte sur son véritable arrière-plan
        entries+=(
            "<span foreground=\"$foreground\" background=\"$background\" weight=\"bold\">  Aa Exemple de texte  </span>"
            "<span foreground=\"$foreground\">████</span>  Texte : $foreground"
            "<span foreground=\"$background\">████</span>  Fond : $background"
        )

        # Présentation des résultats WCAG
        while IFS= read -r line; do
            case "$line" in
            "Rapport de contraste :"*)
                entries+=(
                    "<span weight=\"bold\">$line</span>"
                )
                ;;

            *": Conforme")
                entry="${line%: Conforme}"
                entries+=(
                    "$entry : <span foreground=\"#50fa7b\" weight=\"bold\">✓ Conforme</span>"
                )
                ;;

            *": Non conforme")
                entry="${line%: Non conforme}"
                entries+=(
                    "$entry : <span foreground=\"#ff5555\" weight=\"bold\">✗ Non conforme</span>"
                )
                ;;
            esac
        done <<<"$result"

        entries+=(
            '<span foreground="#bd93f9">󰑓</span>  Modifier les couleurs'
        )

        choice=$(printf '%s\n' "${entries[@]}" |
            rofi -dmenu -i -markup-rows -p "CONTRASTE WCAG" \
                -config "$THEME") || return 0

        case "$choice" in
        *"Modifier les couleurs"*)
            new_foreground=$(input "COULEUR DU TEXTE" "$foreground") || return 0
            [[ -z "$new_foreground" ]] && return 0

            new_foreground=$("$COLOR_TOOL" convert "$new_foreground" hex) || {
                message "Couleur du texte invalide."
                continue
            }

            new_background=$(input "COULEUR DU FOND" "$background") || return 0
            [[ -z "$new_background" ]] && return 0

            new_background=$("$COLOR_TOOL" convert "$new_background" hex) || {
                message "Couleur du fond invalide."
                continue
            }

            foreground="$new_foreground"
            background="$new_background"
            ;;

        *)
            return 0
            ;;
        esac
    done
}

# Menu principal
menu() {
    local choice

    choice=$(printf '%s\n' \
        '<span foreground="#bd93f9">󰏘</span>  Inspecter une couleur' \
        '<span foreground="#8be9fd">󰑐</span>  Convertir une couleur' \
        '<span foreground="#ffb86c">󰖪</span>  Modifier la transparence' \
        '<span foreground="#50fa7b">󰏘</span>  Nuancier' \
        '<span foreground="#ff79c6">󰉢</span>  Générer une palette' \
        '<span foreground="#bd93f9">󰪶</span>  Mélanger deux couleurs' \
        '<span foreground="#ff79c6">󰓎</span>  Générer un dégradé' \
        '<span foreground="#50fa7b">󰒡</span>  Couleur aléatoire' \
        '<span foreground="#ffb86c">󰏘</span>  Calculer le contraste WCAG' \
        '<span foreground="#8be9fd">󰋚</span>  Historique' \
        '<span foreground="#ffb86c">󰆏</span>  Copier une couleur' |
        rofi -dmenu -i -markup-rows \
            -p "COLOR TOOL" \
            -config "$THEME") || exit 0

    case "$choice" in
    *"Inspecter"*)
        inspect_menu
        ;;
    *"Convertir"*)
        convert_menu
        ;;
    *"transparence"*)
        alpha_menu
        ;;
    *"Nuancier"*)
        "$SCRIPT_DIR/color-grid.sh"
        ;;
    *"Générer une palette"*)
        palette_menu
        ;;
    *"Mélanger"*)
        mix_menu
        ;;
    *"dégradé"*)
        gradient_menu
        ;;
    *"aléatoire"*)
        random_menu
        ;;
    *"contrast"*)
        contrast_menu
        ;;
    *"Historique"*)
        history_menu
        ;;
    *"Copier"*)
        copy_menu
        ;;
    esac
}

menu
