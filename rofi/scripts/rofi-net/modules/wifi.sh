#!/usr/bin/env bash
# modules/wifi.sh — liste les réseaux wifi et permet de s'y connecter.
# Adapté de ~/.config/waybar/wifi-menu.sh

# shellcheck source=../lib.sh
RN_DIR="${RN_DIR:-$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)}"
source "$RN_DIR/lib.sh"

# Liste des réseaux.
# --escape no : pas d'antislash devant les ':' ; le SSID est mis en
# dernier champ pour que `read` récupère tout le reste, ':' compris.
# Les SSID vides (réseaux masqués) sont ignorés.
list_networks() {
    nmcli -t --escape no -f SIGNAL,SECURITY,SSID device wifi list |
        while IFS=: read -r signal security ssid; do
            [ -z "$ssid" ] && continue
            printf '%s\t(%s%%) %s\n' "$ssid" "$signal" "$security"
        done
}

SELECTED=$(list_networks | rn_menu "󰤨  WiFi" | cut -f1)

# Échap dans rofi : on quitte
[ -z "$SELECTED" ] && exit 0

# Connexion déjà enregistrée dans NetworkManager ?
if nmcli -t --escape no -f NAME connection show | grep -Fxq -- "$SELECTED"; then
    nmcli connection up "$SELECTED" &&
        rn_notify "Connecté à $SELECTED" ||
        rn_notify "Échec de la connexion à $SELECTED"
    exit 0
fi

# Nouveau réseau : mot de passe d'abord, connexion ensuite
PASSWORD=$(rn_password "󰌾  Mot de passe")
[ -z "$PASSWORD" ] && exit 0

nmcli device wifi connect "$SELECTED" password "$PASSWORD" &&
    rn_notify "Connecté à $SELECTED" ||
    rn_notify "Échec de la connexion à $SELECTED"
