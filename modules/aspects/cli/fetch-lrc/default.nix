{
  den.aspects.fetch-lrc = {
    homeManager = { pkgs, ... }: {
      home.packages = [
        (pkgs.callPackage ./_package.nix { })
      ];
    };
  };
}
