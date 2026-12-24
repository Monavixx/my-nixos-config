{ inputs, ... }:
{
  den.aspects.home-manager = {
    nixos = { pkgs, ... }: {
      home-manager = {
        backupCommand = "${inputs.trashy.defaultPackage.${pkgs.system}}/bin/trashy put";
        useGlobalPkgs = true;
        useUserPackages = true;
      };
    };
  };
}
