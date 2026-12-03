#!/usr/bin/env bash
# modules/ping.sh — ping d'une cible choisie dans la liste ou saisie librement.

RN_DIR="${RN_DIR:-$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)}"
# shellcheck source=../lib.sh
source "$RN_DIR/lib.sh"

PING_COUNT=4   # nombre de paquets
PING_TIMEOUT=2 # secondes d'attente par paquet

# Cibles proposées : "libellé  cible" (la cible est le dernier champ)
list_targets() {
    local gw
    gw=$(ip route show default | awk '/^default/ {print $3; exit}')
    [ -n "$gw" ] && printf '%-12s %s\n' "passerelle" "$gw"
    printf '%-12s %s\n' "Internet" "1.1.1.1"  # teste le routage par IP
    printf '%-12s %s\n' "DNS" "archlinux.org" # teste la résolution de noms
}

# Une saisie libre dans rofi est renvoyée telle quelle ; sinon on prend
# le dernier champ de la ligne choisie.
TARGET=$(list_targets | rn_menu "󰓅  Ping" | awk '{print $NF}')
[ -z "$TARGET" ] && exit 0

# Garde-fou : la cible ne doit pas pouvoir être prise pour une option de ping
if [[ ! "$TARGET" =~ ^[A-Za-z0-9:][A-Za-z0-9._:-]*$ ]]; then
    rn_notify "Cible invalide : $TARGET"
    exit 1
fi

rn_notify "Ping de $TARGET…"

# LC_ALL=C : sortie en anglais, pour un parsing indépendant de la langue
OUT=$(LC_ALL=C ping -c "$PING_COUNT" -W "$PING_TIMEOUT" "$TARGET" 2>&1)
STATS=$(grep -E 'packet loss' <<<"$OUT")
RTT=$(grep -E 'min/avg/max' <<<"$OUT")

# Pas de ligne de statistiques : erreur (nom inconnu, réseau injoignable...)
if [ -z "$STATS" ]; then
    rn_notify "Ping $TARGET impossible : $(head -n1 <<<"$OUT")"
    exit 1
fi

LOSS=$(grep -oE '[0-9.]+% packet loss' <<<"$STATS")

if [ -n "$RTT" ]; then
    rn_notify "$TARGET — $LOSS"$'\n'"min/avg/max/mdev : ${RTT#*= }"
else
    rn_notify "$TARGET — $LOSS"
fi
