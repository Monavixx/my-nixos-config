{
  den.aspects.fprintd.nixos = {
    services.fprintd = {
      enable = true;
      enablePam = false;
    };
    # Fingerprint auth is intentionally limited to the Quickshell lock screen,
    # which uses its own quickshell-fprint PAM service.
  };
}
