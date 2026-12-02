{
  den.aspects.yazi.homeManager =
    { config, pkgs, ... }:
    let
      download = config.xdg.userDirs.download;

      yaziWrapper = pkgs.writeShellScript "yazi-wrapper.sh" ''
        #!/usr/bin/env bash
        set -e

        multiple="$1"
        directory="$2"
        save="$3"
        path="$4"
        out="$5"

        cmd="${pkgs.yazi}/bin/yazi"
        termcmd="${pkgs.kitty}/bin/kitty --class filechooser -e"

        if [ "$save" = "1" ]; then
          # Save file mode: pre-fill path or open parent directory
          $termcmd $cmd --chooser-file="$out" "$path"
        elif [ "$directory" = "1" ]; then
          # Select directory mode
          $termcmd $cmd --chooser-file="$out" --cwd-file="$out" "$path"
        else
          # Open single or multiple files
          $termcmd $cmd --chooser-file="$out" "$path"
        fi

        # Remove output file if user exited without selecting anything
        if [ ! -s "$out" ]; then
          rm -f "$out"
        fi
      '';
    in
    {
      programs.yazi = {
        enable = true;
        keymap = {
          mgr.prepend_keymap = [
            {
              on = [
                "g"
                "d"
              ];
              run = "cd ${download}";
              desc = "go to ${download}";
            }
          ];
        };
      };
      xdg.portal = {
        extraPortals = [ pkgs.xdg-desktop-portal-termfilechooser ];
        config.common."org.freedesktop.impl.portal.FileChooser" = [ "termfilechooser" ];
      };
      xdg.configFile."xdg-desktop-portal-termfilechooser/config" = {
        force = true;
        text = ''
          [filechooser]
          cmd=${yaziWrapper}
          default_dir=$HOME
          open_mode=suggested
          save_mode=last
        '';
      };
    };
}
