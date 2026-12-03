#!/usr/bin/env bash
# modules/tailscale.sh — appareils du tailnet : état, compte propriétaire, IP.
# La sélection copie l'IP Tailscale (IPv4) de l'appareil.

RN_DIR="${RN_DIR:-$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)}"
# shellcheck source=../lib.sh
source "$RN_DIR/lib.sh"

for cmd in tailscale jq; do
    command -v "$cmd" >/dev/null 2>&1 || {
        rn_notify "Commande introuvable : $cmd"
        exit 1
    }
done

JSON=$(tailscale status --json 2>/dev/null) || {
    rn_notify "tailscale status a échoué (démon arrêté ?)"
    exit 1
}

STATE=$(jq -r '.BackendState // "?"' <<<"$JSON")
[ "$STATE" != "Running" ] && {
    rn_notify "Tailscale n'est pas actif (état : $STATE)"
    exit 1
}

# Une ligne TSV par appareil : état, nom, compte, IPv4.
# Moi en premier, puis les appareils en ligne, puis les hors ligne (ordre alphabétique).
# Compte absent de la table User (appareil à tags, par ex.) : "?".
list_devices() {
    jq -r '
    . as $s
    | [ ($s.Self // empty | . + {self: true}),
        ($s.Peer // {} | to_entries[].value | . + {self: false}) ]
    | sort_by([ (if .self then 0 else 1 end),
                (if .Online then 0 else 1 end),
                ((.HostName // "") | ascii_downcase) ])
    | .[]
    | [ (if .Online then "●" else "○" end),
        ((.HostName // "?") + (if .self then " (moi)" else "" end)),
        ((.TailscaleIPs // [] | map(select(contains(":") | not)) | .[0]) // "-") ]
    | @tsv
  ' <<<"$JSON"
}

SELECTED=$(list_devices |
    while IFS=$'\t' read -r st host user ip; do
        printf '%s  %-24s %-28s %s\n' "$st" "$host" "$user" "$ip"
    done | rn_menu "󰖂  Tailscale")

[ -z "$SELECTED" ] && exit 0

IP=$(awk '{print $NF}' <<<"$SELECTED")
if [[ ! "$IP" =~ ^[0-9]+(\.[0-9]+){3}$ ]]; then
    rn_notify "Pas d'IPv4 Tailscale pour cet appareil"
    exit 0
fi

rn_copy "$IP"
