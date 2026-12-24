{ inputs, lib, ... }:
{
  den.aspects.secureBoot = {
    settings.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable Lanzaboote for Secure Boot. Leave disabled until sbctl keys exist on the machine.";
    };

    nixos =
      { host, lib, pkgs, ... }:
      {
        imports =
          lib.optionals host.settings.secureBoot.enable [
            inputs.lanzaboote.nixosModules.lanzaboote
            {
              boot = {
                loader.systemd-boot.enable = lib.mkForce false;
                lanzaboote = {
                  enable = true;
                  pkiBundle = "/var/lib/sbctl";
                };
              };
            }
          ];

        environment.systemPackages = [ pkgs.sbctl ];
      };
  };
}
