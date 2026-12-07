{ inputs, ... }:
{
  den.aspects.opencode = {
    homeManager = { pkgs, ... }: {
      home.packages = [
        inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.opencode2
      ];
    };
  };
}
