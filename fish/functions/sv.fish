function sv --description "Interactive systemd service manager"
    # --- Argument : all (défaut) | system | user ---
    set -l scope all
    test (count $argv) -gt 0; and set scope $argv[1]
    contains -- $scope all system user; or begin
        echo "usage: sv [all|system|user]"
        return 1
    end

    set -l scopes
    switch $scope
        case all
            set scopes system user
        case '*'
            set scopes $scope
    end

    set -l services
    set -l count_active 0
    set -l count_inactive 0
    set -l count_failed 0
    set -l count_other 0
    set -l reset (set_color normal)

    for s in $scopes
        set -l flag
        test $s = user; and set flag --user

        # Un seul appel list-unit-files et un seul is-active par scope
        # (les templates foo@.service sont exclus pour garder l'alignement)
        set -l units (systemctl $flag list-unit-files \
            --type=service --no-legend --no-pager \
            | awk '{print $1}' | string match -v '*@.service')
        set -l states (systemctl $flag is-active $units 2>/dev/null)

        for i in (seq (count $units))
            set -l service $units[$i]
            set -l state $states[$i]
            test -n "$state"; or set state unknown

            set -l color
            switch $state
                case active
                    set color (set_color green)
                    set count_active (math $count_active + 1)
                case inactive
                    set color (set_color yellow)
                    set count_inactive (math $count_inactive + 1)
                case failed
                    set color (set_color red)
                    set count_failed (math $count_failed + 1)
                case activating
                    set color (set_color cyan)
                    set count_other (math $count_other + 1)
                case deactivating
                    set color (set_color magenta)
                    set count_other (math $count_other + 1)
                case '*'
                    set color (set_color brblack)
                    set count_other (math $count_other + 1)
            end

            set -l padded (string pad -r -w 12 -- $state)
            set -a services (string join \t $s "$color$padded$reset" $service)
            # set -a services (string join \t $s "$color$state$reset" $service)
        end
    end

    set -l header (printf 'Actifs: %d | Inactifs: %d | Échecs: %d | Autres: %d\nENTER: status | CTRL-G: logs | CTRL-R: restart | CTRL-S: start | CTRL-X: stop' \
        $count_active $count_inactive $count_failed $count_other | string collect)

    # fzf exécute preview et binds avec $SHELL : on force fish
    set -lx SHELL (command -v fish)

    printf '%s\n' $services |
        fzf \
            --ansi \
            --prompt="Services > " \
            --header="$header" \
            --delimiter='\t' \
            --with-nth=1,2,3 \
            --preview='
                if test {1} = system
                    systemctl status {3} --no-pager
                else
                    systemctl --user status {3} --no-pager
                end
            ' \
            --bind='enter:execute(
                if test {1} = system
                    systemctl status {3}
                else
                    systemctl --user status {3}
                end
            )' \
            --bind='ctrl-g:execute(
                if test {1} = system
                    journalctl --no-pager -n 100 -u {3} | less -R
                else
                    journalctl --user --no-pager -n 100 -u {3} | less -R
                end
            )' \
            --bind='ctrl-r:execute(__sv_act restart {1} {3})' \
            --bind='ctrl-s:execute(__sv_act start {1} {3})' \
            --bind='ctrl-x:execute(__sv_act stop {1} {3})'
end
