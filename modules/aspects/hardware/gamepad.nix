{
  den.aspects.hardware.gamepad = {
    # Xbox controllers through Microsoft's wireless adapter. Its xone driver
    # is patched for now in modules/hosts/bootable.nix.
    nixos.hardware.xone.enable = true;
  };
}
