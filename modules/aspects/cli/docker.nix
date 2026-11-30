{
  den.aspects.docker = {
    nixos = {
      virtualisation.docker = {
        rootless = {
          enable = true;
          setSocketVariable = true;
        };
      };
    };
  };
}
