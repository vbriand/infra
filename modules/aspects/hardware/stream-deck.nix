{
  # StreamController keeps its pages and buttons in its own data folder, so they
  # are not declared here. To send Print (which Lost Ark needs)
  # from a keyboard without that key, use an Easy Hotkey action set to `sysrq`:
  # the Hotkey action can only record a key that is pressed.
  den.aspects.hardware.stream-deck = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          pkgs.streamcontroller
        ];
      };
  };
}
