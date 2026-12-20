#!/usr/bin/env bash
# modules/lan.sh — machines du réseau local (IPv4, sous-réseau /24).
# Affichage immédiat depuis le cache voisins (`ip neigh`) ; une entrée de menu
# lance un balayage ping qui remplit ce cache. La sélection copie l'IP.
# Aucune dépendance à nmap/arp-scan, aucun droit root.

RN_DIR="${RN_DIR:-$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)}"
# shellcheck source=../lib.sh
source "$RN_DIR/lib.sh"

SWEEP_PARALLEL=50 # pings simultanés pendant le balayage
HOSTS_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/scripts/rofi-net/hosts"

# Passerelle et interface de la route par défaut
GW=$(ip -4 route show default | awk '{print $3; exit}')
IFACE=$(ip -4 route show default | awk '{for (i = 1; i <= NF; i++) if ($i == "dev") {print $(i+1); exit}}')
[ -z "$IFACE" ] && {
    rn_notify "Pas de route par défaut : réseau non connecté ?"
    exit 1
}

# Sous-réseau et IP locale de cette interface ("192.168.1.0/24 ... src 192.168.1.23")
read -r NET MYIP < <(ip -4 route show scope link dev "$IFACE" | awk '
  $1 ~ /\/24$/ { for (i = 1; i <= NF; i++) if ($i == "src") s = $(i+1); print $1, s; exit }')
[ -z "$NET" ] && {
    rn_notify "Sous-réseau /24 introuvable sur $IFACE (autres masques non gérés)"
    exit 1
}
BASE="${NET%.*}" # 192.168.1.0/24 -> 192.168.1

# Balayage : un ping par adresse du /24. Même sans réponse ICMP, une machine
# présente répond à la requête ARP et entre dans le cache voisins.
sweep() {
    rn_notify "Balayage de $NET…"
    seq 1 254 | xargs -P "$SWEEP_PARALLEL" -I{} ping -c 1 -W 1 "$BASE.{}" >/dev/null 2>&1
    rn_notify "Balayage terminé"
}

# Lignes "IP  MAC  état  repère", triées par IP. Les entrées sans MAC
# (FAILED / INCOMPLETE) sont ignorées.
list_hosts() {
    printf '%-15s %-17s %-10s %s\n' "${MYIP:--}" "-" "-" "moi"
    ip -4 neigh show dev "$IFACE" | awk -v gw="$GW" -v hf="$HOSTS_FILE" '
        BEGIN {
          while ((getline line < hf) > 0) {
            if (line ~ /^[[:space:]]*(#|$)/) continue
            mac = line; sub(/[[:space:]].*/, "", mac)
            name = line; sub(/^[^[:space:]]+[[:space:]]+/, "", name)
            names[tolower(mac)] = name
          }
        }
        {
          mac = ""
          for (i = 1; i <= NF; i++) if ($i == "lladdr") mac = $(i+1)
          if (mac == "" || $NF == "FAILED" || $NF == "INCOMPLETE") next
          tag = names[tolower(mac)]
          if (tag == "" && $1 == gw) tag = "passerelle"
          printf "%s\t%s\t%s\t%s\n", $1, mac, $NF, tag
        }' |
        sort -t. -k4,4n |
        while IFS=$'\t' read -r ip mac state tag; do
            printf '%-15s %-17s %-10s %s\n' "$ip" "$mac" "$state" "$tag"
        done
}

while true; do
    SELECTED=$({
        printf '󰑓  Scanner le réseau (%s)\n' "$NET"
        list_hosts
    } | rn_menu "󰩟  LAN")
    [ -z "$SELECTED" ] && exit 0

    case "$SELECTED" in
    *"Scanner le réseau"*)
        sweep
        continue
        ;; # on réaffiche la liste mise à jour
    esac

    IP=$(awk '{print $1}' <<<"$SELECTED")
    if [[ ! "$IP" =~ ^[0-9]+(\.[0-9]+){3}$ ]]; then
        rn_notify "Pas d'IPv4 sur cette ligne"
        exit 0
    fi
    rn_copy "$IP"
    exit 0
done
