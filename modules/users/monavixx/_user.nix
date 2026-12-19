{
  email = "dperelygin0@gmail.com";
  fullName = "Monavixx";
  emailPasswordSecret = "dp0-gmail-app-password";
  groqApiKeySecret = "groq";
  opencodeGoApiKeySecret = "opencode-go-api";
  flakeRoot = "/home/monavixx/nixos";
  autostartHyprland = true;
  rqbit = {
    instances.default = {
      httpPort = 3030;
      listenPort = 4240;
      downloadDir = "downloads";
    };
  };
}
