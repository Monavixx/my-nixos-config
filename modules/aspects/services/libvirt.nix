{
  den.aspects.libvirt = {
    nixos =
      { lib, pkgs, ... }:
      let
        virsh = lib.getExe' pkgs.libvirt "virsh";
        grep = lib.getExe pkgs.gnugrep;
      in
      {
        virtualisation.libvirtd = {
          enable = true;
          qemu.swtpm.enable = true;
        };

        programs.virt-manager.enable = true;

        networking.firewall.trustedInterfaces = [ "virbr0" ];

        systemd.services.libvirt-default-network = {
          description = "Start libvirt default network";
          after = [ "libvirtd.service" ];
          wantedBy = [ "multi-user.target" ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            User = "root";
          };
          script = ''
            if ! ${virsh} net-list --name | ${grep} -Fxq default; then
              ${virsh} net-start default
            fi
            ${virsh} net-autostart default
          '';
          preStop = ''
            if ${virsh} net-list --name | ${grep} -Fxq default; then
              ${virsh} net-destroy default
            fi
          '';
        };
      };
    user = {
      extraGroups = [ "libvirtd" ];
    };
  };
}
