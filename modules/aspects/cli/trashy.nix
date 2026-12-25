{ inputs, ... }:
{
  den.aspects.trashy.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ inputs.trashy.defaultPackage.${pkgs.stdenv.hostPlatform.system} ];
      home.shellAliases = {
        rm = "echo 'Use tp instead. Use \\\\rm for permanent deletion.'; false";
        tp = "trashy put";
        trash-put = "trashy put";
        trash-list = "trashy list";
        trash-restore = "trashy restore";
        trash-empty = "trashy empty";
      };

      systemd.user.services.trash-cleanup = {
        Unit.Description = "Clean trash older than 30 days";
        Service = {
          Type = "oneshot";
          ExecStart = pkgs.writeShellScript "trash-cleanup" ''
            set -eu
            before=$(${pkgs.trash-cli}/bin/trash-list | wc -l)
            ${pkgs.trash-cli}/bin/trash-empty 30
            after=$(${pkgs.trash-cli}/bin/trash-list | wc -l)
            removed=$((before - after))
            if [ "$removed" -gt 0 ]; then
              ${pkgs.libnotify}/bin/notify-send 'Trash cleanup' "Removed $removed item(s) older than 30 days"
            fi
          '';
        };
      };

      systemd.user.timers.trash-cleanup = {
        Unit.Description = "Daily trash cleanup";
        Timer = {
          OnCalendar = "daily";
          Persistent = true;
        };

        Install.WantedBy = [ "timers.target" ];
      };
    };
}
