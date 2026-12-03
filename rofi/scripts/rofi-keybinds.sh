#!/usr/bin/env bash
#
# rofi-keybinds.sh (version mango)
# Dépendances : awk, sed, rofi
# Convention : "#: description" sur la ligne juste avant un bind=...

set -euo pipefail

MANGO_FILES=("${HOME}/.config/mango/keybinds.conf") # ajoute d'autres fichiers si besoin
REMAPS_FILE="${HOME}/.config/keybinds/keybinds.txt"
KEY_COLOR="#f17634"

escape_markup() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'; }

mango_binds() {
    local existing=()
    for f in "${MANGO_FILES[@]}"; do [[ -f "$f" ]] && existing+=("$f"); done
    ((${#existing[@]})) || return 0

    awk -v color="$KEY_COLOR" '
    function esc(s) { gsub(/&/, "\\&amp;", s); gsub(/</, "\\&lt;", s); gsub(/>/, "\\&gt;", s); return s }
    /^#:/ { desc = substr($0, 3); sub(/^[ \t]+/, "", desc); next }
    /^keymode=/ { mode = substr($0, 9); next }
    /^bind[a-z]*=/ {
        line = $0
        sub(/^bind[a-z]*=/, "", line)
        i = index(line, ","); mods = substr(line, 1, i - 1); line = substr(line, i + 1)
        j = index(line, ","); key  = substr(line, 1, j - 1); rest = substr(line, j + 1)

        action = rest; sub(/,.*/, "", action)
        mods = toupper(mods)

        # Regroupe les binds view/tag/tagsilent sur les touches 1 à 9
        if (key ~ /^[0-9]$/ && action ~ /^(view|tag|tagsilent)$/) {
            id = mods SUBSEP action
            if (id in seen) { desc = ""; next }
            seen[id] = 1
            key = "1…9"
            if (desc == "") {
                if (action == "view") desc = "Aller au workspace"
                else desc = "Envoyer la fenêtre au workspace"
            }
        }

        if (desc == "") {
            desc = rest
            sub(/[ ,]+$/, "", desc)
            if (desc ~ /^spawn/) sub(/,/, " ", desc); else gsub(/,/, " ", desc)
        }
        gsub(/\+/, " + ", mods)
        if (mods == "NONE") mods = "—"
        tag = (mode == "" || mode == "default") ? "Mango" : "Mango:" mode
        printf "[%s] <span foreground=\"%s\"><b>%s + %s</b></span>  →  %s\n", tag, color, esc(mods), esc(key), esc(desc)
        desc = ""
    }' "${existing[@]}"
}

other_binds() {
    [[ -f "$REMAPS_FILE" ]] || return 0
    awk -v color="$KEY_COLOR" '
    function esc(s) { gsub(/&/, "\\&amp;", s); gsub(/</, "\\&lt;", s); gsub(/>/, "\\&gt;", s); return s }
    /^[ \t]*$/ || /^#/ { next }
    {
        tag = ""; rest = $0
        if (match($0, /^\[[^]]*\] */)) {
            tag = substr($0, 1, RLENGTH); sub(/ +$/, "", tag)
            rest = substr($0, RLENGTH + 1)
        }
        desc = ""
        if ((q = index(rest, " \"")) > 0) {            # [kitty] CTRL + = "description"
            keys = substr(rest, 1, q - 1)
            desc = substr(rest, q + 2); sub(/"[ \t]*$/, "", desc)
        } else if ((q = index(rest, " -> ")) > 0) {   # [remap] MAJ -> ESC
            keys = substr(rest, 1, q - 1)
            desc = substr(rest, q + 4)
        } else {
            keys = rest
        }
        out = esc(tag) " <span foreground=\"" color "\"><b>" esc(keys) "</b></span>"
        if (desc != "") out = out "  →  " esc(desc)
        print out
    }' "$REMAPS_FILE"
}

{
    mango_binds
    other_binds
} | rofi -dmenu -i -p "Keybinds" -no-custom -markup-rows -theme rofi-keybinds
