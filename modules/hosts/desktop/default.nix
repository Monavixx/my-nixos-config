{ den, ... }:
{
  den.hosts.x86_64-linux.desktop = {
    users.monavixx = import ../../users/monavixx/_user.nix;
    settings.secureBoot.enable = true;
  };

  den.aspects.desktop = {
    includes = [
      den.aspects.workstation
      den.aspects.steam
    ];
    nixos =
      {
        config,
        pkgs,
        lib,
        ...
      }:
      {
        imports = [ ./_hardware-configuration.nix ];

        environment.systemPackages = with pkgs; [
          itch
        ];

        fileSystems."/".options = [ "noatime" ];
        fileSystems."/home".options = [ "noatime" ];
        fileSystems."/hdd".options = [ "noatime" ];

        services.xserver.videoDrivers = [ "nvidia" ];
        boot.initrd.kernelModules = [
          "nvidia"
          "nvidia_modeset"
          "nvidia_uvm"
          "nvidia_drm"
        ];
        boot.blacklistedKernelModules = [
          "nouveau"
        ];
        hardware = {
          nvidia = {
            package = config.boot.kernelPackages.nvidiaPackages.legacy_580.overrideAttrs (old: {
              patches = (old.patches or [ ]) ++ [
                (pkgs.fetchpatch {
                  url = "https://raw.githubusercontent.com/CachyOS/kernel-patches/54512f714f1a14813933fa7d3974fa47d09783ca/7.4/misc/nvidia-580xx/0003-Fix-build-on-Linux-7.4.patch";
                  # the patch is relative to kernel/, but nixpkgs patches from one level up
                  stripLen = 1;
                  extraPrefix = "kernel/";
                  hash = "sha256-T5QX5/IUTwz8jRD+ZwgwfZWo4I3k8U/gSFD4LeCwphk=";
                })
              ];
            });
            modesetting.enable = true;

            # Nvidia power management. Experimental, and can cause sleep/suspend to fail.
            # Enable this if you have graphical corruption issues or application crashes after waking
            # up from sleep. This fixes it by saving the entire VRAM memory to /tmp/ instead
            # of just the bare essentials.
            powerManagement.enable = false;

            powerManagement.finegrained = false;
            open = false;

            # Enable the Nvidia settings menu,
            # accessible via `nvidia-settings`.
            nvidiaSettings = true;
          };
          graphics = {
            enable = true;
          };
        };
        powerManagement.cpuFreqGovernor = "performance";
      };

    provides.to-users.homeManager = { pkgs, ... }: {
      home.packages = with pkgs; [
        guitarix
        prismlauncher
      ];
      # UWSM's env.d fragments are sourced for the compositor and exported to the
      # systemd user manager, so UWSM-launched apps inherit them as well.
      xdg.configFile."uwsm/env.d/nvidia".text = ''
        export GBM_BACKEND=nvidia-drm
        export __GLX_VENDOR_LIBRARY_NAME=nvidia
        export LIBVA_DRIVER_NAME=nvidia
      '';
      xdg.configFile."hypr/host.lua".source = ./hyprland.lua;
    };
    provides.monavixx.user = {
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIB6qWrskdM6wzmnCovjAuAir8FangNK/7tNLJQ1cD38"
      ];
    };
  };
}
