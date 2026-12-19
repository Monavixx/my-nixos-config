{ den, inputs, ... }: {
  den.aspects.dsh = {
    includes = [
      den.aspects.agenix
      den.aspects.llm-agents
    ];

    homeManager =
      {
        pkgs,
        config,
        lib,
        user,
        ...
      }:
      let
        groqSecretPath = config.age.secrets.${user.groqApiKeySecret}.path;
        opencodeGoSecretPath = config.age.secrets.${user.opencodeGoApiKeySecret}.path;

        dsh = pkgs.symlinkJoin {
          name = "dsh-wrapped";
          paths = [ inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.dsh ];

          nativeBuildInputs = [ pkgs.makeWrapper ];

          postBuild = ''
            wrapProgram "$out/bin/dsh" \
              --run ${lib.escapeShellArg ''
                if [ ! -r "${groqSecretPath}" ]; then
                  echo "dsh: Groq API key file is missing or unreadable" >&2
                  exit 1
                fi
                if [ ! -r "${opencodeGoSecretPath}" ]; then
                  echo "dsh: Opencode Go API key file is missing or unreadable" >&2
                  exit 1
                fi
                GROQ_API_KEY=$(${pkgs.coreutils}/bin/cat -- "${groqSecretPath}") || exit
                export GROQ_API_KEY
                OPENCODE_API_KEY=$(${pkgs.coreutils}/bin/cat -- "${opencodeGoSecretPath}") || exit
                export OPENCODE_API_KEY
              ''}
          '';
        };
      in
      {
        age.secrets.${user.groqApiKeySecret}.file = ../../../../secrets/${user.groqApiKeySecret}.age;
        age.secrets.${user.opencodeGoApiKeySecret}.file =
          ../../../../secrets/${user.opencodeGoApiKeySecret}.age;
        home.packages = [ dsh ];
      };
  };
}
