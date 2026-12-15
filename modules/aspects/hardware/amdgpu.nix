{ lib, ... }:
{
  den.aspects.hardware.amdgpu = {
    nixos =
      { pkgs, ... }:
      {
        # Enable overclocking https://github.com/ilya-zlobintsev/LACT/blob/master/docs/Overclocking-(AMD).md
        hardware.amdgpu.overdrive.enable = true;

        environment = {
          systemPackages = [
            pkgs.lact # GPU metrics and overclocking
          ];
          variables.AMD_VULKAN_ICD = "RADV"; # Enforce RADV Vulkan implementation https://docs.mesa3d.org/drivers/radv.html
        };

        systemd.services = {
          lact = {
            description = "AMDGPU Control Daemon";
            after = [ "multi-user.target" ];
            wantedBy = [ "multi-user.target" ];
            serviceConfig = {
              ExecStart = "${lib.getExe pkgs.lact} daemon";
            };
            enable = true;
          };
        };
      };
  };
}
