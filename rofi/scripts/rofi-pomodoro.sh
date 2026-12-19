#!/usr/bin/env bash

# Thème rofi
RN_THEME="${RN_THEME:-$HOME/.config/rofi/rofi-pomodoro.rasi}"

duree=$(printf '%s\n' 15 25 50 | rofi -dmenu -p "Minutes" -theme "$RN_THEME" -mesg "⏳ POMODORO - Choisis une durée ")
[[ -z $duree ]] && exit 0
[[ $duree =~ ^[0-9]+$ ]] || {
    notify-send "Pomodoro" "Durée invalide"
    exit 1
}
notify-send "Pomodoro" "Démarré : ${duree} min"

if systemctl --user is-active --quiet pomodoro.timer; then
    notify-send "Pomodoro" "Un minuteur est déjà en cours"
    exit 1
fi

systemd-run --user --quiet --unit=pomodoro \
    --timer-property=AccuracySec=1s --on-active="${duree}m" \
    notify-send -u critical "Pomodoro" "Terminé : ${duree} min"
