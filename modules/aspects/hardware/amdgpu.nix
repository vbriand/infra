{
  den.aspects.hardware.amdgpu = {
    nixos = {
      # GPU metrics and overclocking: installs lact and runs its daemon as
      # lactd.service. No `settings`, so /etc/lact/config.yaml stays writable
      # by the GUI.
      services.lact.enable = true;
      # Let LACT overclock https://github.com/ilya-zlobintsev/LACT/blob/master/docs/Overclocking-(AMD).md
      hardware.amdgpu.overdrive.enable = true;

      environment.variables.AMD_VULKAN_ICD = "RADV"; # Enforce RADV Vulkan implementation https://docs.mesa3d.org/drivers/radv.html
    };
  };
}
