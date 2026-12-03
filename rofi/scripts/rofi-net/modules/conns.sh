#!/usr/bin/env bash
# modules/conns.sh — interfaces réseau et passerelle ; la sélection copie l'IP.

RN_DIR="${RN_DIR:-$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)}"
# shellcheck source=../lib.sh
source "$RN_DIR/lib.sh"

# Une ligne par entrée : "nom  état  IPv4". Dernier champ = IPv4/masque ou "-".
list_conns() {
    local gw name state addrs ip4

    gw=$(ip route show default | awk '/^default/ {print $3; exit}')
    [ -n "$gw" ] && printf '%-12s %-8s %s\n' "passerelle" "-" "$gw"

    ip -br addr | while read -r name state addrs; do
        [ "$name" = "lo" ] && continue
        # première adresse IPv4 de la ligne (les IPv6 contiennent ':')
        ip4=$(tr ' ' '\n' <<<"$addrs" | grep -m1 -E '^[0-9]+(\.[0-9]+){3}/')
        printf '%-12s %-8s %s\n' "$name" "$state" "${ip4:--}"
    done
}

SELECTED=$(list_conns | rn_menu "󰛳  Connexions")
[ -z "$SELECTED" ] && exit 0

# IP = dernier champ de la ligne, sans le /masque
IP=$(awk '{print $NF}' <<<"$SELECTED")
IP=${IP%%/*}

if [[ ! "$IP" =~ ^[0-9]+(\.[0-9]+){3}$ ]]; then
    rn_notify "Pas d'adresse IPv4 sur cette ligne"
    exit 0
fi

rn_copy "$IP"
