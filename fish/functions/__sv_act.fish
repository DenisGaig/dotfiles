function __sv_act --description "Action systemctl + notification (utilisée par sv)" \
    --argument-names action scope unit

    set -l cmd systemctl
    test $scope = user; and set cmd systemctl --user
    test $scope = system; and set cmd sudo systemctl

    $cmd $action $unit
    set -l rc $status

    if test $rc -eq 0
        notify-send -a sv "sv : $action" "$unit ($scope)"
    else
        notify-send -u critical -a sv "sv : $action échoué" "$unit ($scope)"
    end
end
