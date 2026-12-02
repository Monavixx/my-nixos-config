{ inputs, ... }:
{
  den.aspects.dux-files = {
    homeManager = { pkgs, ... }: {
      imports = [ inputs.dux-files.homeModules.dux-files ];
      programs.dux-files = {
        enable = true;
        portal.enable = true;
        systemd.enable = true;
        package = inputs.dux-files.packages.${pkgs.system}.dux-files.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
            pkgs.makeWrapper
          ];

          postInstall = (old.postInstall or "") + ''
            wrapProgram $out/bin/dfiles \
              --prefix PATH : ${
                pkgs.lib.makeBinPath [
                  pkgs.gvfs
                  pkgs.udisks2
                  pkgs.ffmpegthumbnailer
                  pkgs.ripgrep
                  pkgs.fd
                  pkgs.poppler
                ]
              }
          '';
        });
      };
    };
  };
}
