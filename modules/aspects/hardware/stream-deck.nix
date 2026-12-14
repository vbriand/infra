{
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
