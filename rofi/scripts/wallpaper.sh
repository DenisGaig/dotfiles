#!/usr/bin/env bash

set -u

WALLPAPER_DIR="$HOME/Images/wallpaper"
CACHE_DIR="$HOME/.cache/rofi/wallpaper-thumbs"
CURRENT_WALLPAPER="$HOME/.cache/current_wallpaper"

# Vérification des dépendances
for cmd in find magick rofi wal awww; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        notify-send "Wallpaper" "Commande introuvable : $cmd"
        exit 1
    fi
done

mkdir -p "$CACHE_DIR"

# Récupération des images
mapfile -d '' -t images < <(
    find "$WALLPAPER_DIR" -maxdepth 1 -type f \
        \( -iname "*.jpg" -o -iname "*.jpeg" \
        -o -iname "*.png" -o -iname "*.gif" \) \
        -print0 | sort -z
)

if ((${#images[@]} == 0)); then
    notify-send "Wallpaper" "Aucune image trouvée"
    exit 1
fi

# Génération des miniatures
generate_thumbnail() {
    local source="$1"
    local dest="$2"

    if [[ ! -f "$dest" || "$source" -nt "$dest" ]]; then
        magick "$source[0]" \
            -resize 300x200^ \
            -gravity center \
            -extent 300x200 \
            "$dest" 2>/dev/null
    fi
}

for img in "${images[@]}"; do
    filename=$(basename "$img")
    thumbnail="$CACHE_DIR/${filename}.png"
    generate_thumbnail "$img" "$thumbnail" &
done

wait

# Sélection de l'image
select_wallpaper() {
    local index

    index=$(
        for img in "${images[@]}"; do
            filename=$(basename "$img")
            thumbnail="$CACHE_DIR/${filename}.png"
            printf '%s\0icon\x1f%s\n' "$filename" "$thumbnail"
        done | rofi -dmenu -i -p "🖼 " \
            -theme "$HOME/.config/rofi/wallpaper.rasi" \
            -show-icons -format i
    )

    [[ "$index" =~ ^[0-9]+$ ]] || return 1
    [[ "$index" -lt "${#images[@]}" ]] || return 1

    printf '%s\n' "${images[$index]}"
}

# Choix du fond d'écran
case "${1:-}" in
--random)
    selected_wallpaper="${images[RANDOM % ${#images[@]}]}"
    ;;
*)
    selected_wallpaper=$(select_wallpaper) || exit 0
    ;;
esac

# Génération de la palette
if ! wal -i "$selected_wallpaper" -n -q -s; then
    notify-send "Wallpaper" "Échec de la génération de la palette"
    exit 1
fi

# Application du fond d'écran sur tous les écrans
if ! awww img \
    --transition-type random \
    --transition-duration 1.5 \
    "$selected_wallpaper"; then
    notify-send "Wallpaper" "Impossible d'appliquer le fond d'écran"
    exit 1
fi

# Mémorisation du fond actuel
echo "$selected_wallpaper" >"$CURRENT_WALLPAPER"

# Actualisation de Waybar
pkill -SIGUSR2 waybar 2>/dev/null || true
