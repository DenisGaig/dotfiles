#!/bin/sh

if [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ]; then
    # Session Hyprland
    hyprctl dispatch exit

elif [ -n "$MANGO_INSTANCE_SIGNATURE" ]; then
    # Session MangoWC
    mmsg dispatch quit

else
    notify-send "Logout" "Compositeur non identifié"
    exit 1
fi

# pkill Hyprland
# sleep 1
# systemctl restart sddm
