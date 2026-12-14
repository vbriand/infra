{
  den.aspects.hardware.mouse = {
    nixos =
      { pkgs, ... }:
      {
        # Configures gaming mice (buttons, DPI, LEDs) through libratbag.
        services.ratbagd.enable = true;
        environment.systemPackages = [
          pkgs.piper # Mouse configuration GUI
        ];
      };
  };
}
