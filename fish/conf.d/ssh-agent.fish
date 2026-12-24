# SSH agent géré par systemd

# Sert à éviter de devoir taper la passphrase à chaque fois
# https://wiki.archlinux.org/title/SSH_keys#SSH_agent

set -gx SSH_AUTH_SOCK "$XDG_RUNTIME_DIR/ssh-agent.socket"
