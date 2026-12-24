{
  den.aspects.rebuild.homeManager =
    { pkgs, user, ... }:
    let
      rebuild = pkgs.writeShellScriptBin "rebuild" ''
        set -euo pipefail
        cd ${pkgs.lib.escapeShellArg user.flakeRoot} && git add .
        nh os switch
      '';
    in
    {
      home.packages = [ rebuild ];
    };
}
