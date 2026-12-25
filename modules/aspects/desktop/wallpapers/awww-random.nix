{
  den.aspects.awww-random.homeManager =
    { config, lib, pkgs, ... }:
    let
      wallpaperDir = "${config.xdg.userDirs.pictures}/wallpapers";
      awwwRandom = pkgs.writeShellScriptBin "awww-random" (
        builtins.replaceStrings
          [ "@WALLPAPER_DIR@" ]
          [ (lib.escapeShellArg wallpaperDir) ]
          (builtins.readFile ./awww-random.sh)
      );
    in
    {
      home.packages = [ awwwRandom ];

      systemd.user.services.awww-random = {
        Unit = {
          Description = "Set a random wallpaper via awww";
          Wants = [ "awww-daemon.service" ];
          After = [
            "awww-daemon.service"
            "graphical-session.target"
          ];
          PartOf = [ "graphical-session.target" ];
          ConditionEnvironment = [ "WAYLAND_DISPLAY" ];
        };
        Service = {
          Type = "oneshot";
          ExecStart = lib.getExe awwwRandom;
        };
      };

      systemd.user.timers.awww-random = {
        Unit = {
          Description = "Run awww-random every 30 minutes";
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
        };
        Timer = {
          OnActiveSec = "1min";
          OnUnitActiveSec = "30min";
          Unit = "awww-random.service";
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
    };
}
