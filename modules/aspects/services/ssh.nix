{
  den.aspects.ssh = {
    nixos = {
      services.openssh = {
        enable = true;
        openFirewall = true;
        settings = {
          PermitRootLogin = "no";
          PasswordAuthentication = false;
          PubkeyAuthentication = true;
          KbdInteractiveAuthentication = false;
        };
      };
    };
    homeManager = {
      programs.ssh = {
        enable = true;
      };
    };
  };
}
