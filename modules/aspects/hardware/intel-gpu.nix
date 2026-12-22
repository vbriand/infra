{
  den.aspects.hardware.intel-gpu = {
    nixos =
      { pkgs, ... }:
      {
        # Video acceleration (VA-API) on Broadwell and newer Intel GPUs.
        hardware.graphics = {
          enable = true;
          extraPackages = [ pkgs.intel-media-driver ];
        };
        # libva would otherwise pick the older i965 driver on some of them.
        environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";
      };
  };
}
