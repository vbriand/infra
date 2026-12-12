{ lib, ... }:
let
  brightness =
    when:
    lib.mkOption {
      description = ''
        The Main display's brightness ${when}, as a DDC/CI percentage (VCP 0x10)
        of what the panel can do. Brightness is only changed when both Game
        and Desktop brightness are set.
      '';
      default = null;
      type = lib.types.nullOr (lib.types.ints.between 0 100);
      example = 40;
    };
in
{
  den.aspects.hardware.monitor = {
    # Set on the User on a host: the same share looks different on each panel.
    settings.brightness = {
      games = brightness "while one of the user's games runs under GameMode (Game brightness)";
      desktop = brightness "the rest of the time (Desktop brightness)";
    };

    # Lets every user of the host change its displays' brightness over DDC/CI.
    # Hosts include this aspect, and a `user` class there doesn't reach their
    # users (docs/den-gotchas.md), so the group is set from the host.
    nixos =
      { host, ... }:
      {
        hardware.i2c.enable = true;

        users.users = lib.mapAttrs' (
          _: user: lib.nameValuePair user.userName { extraGroups = [ "i2c" ]; }
        ) host.users;
      };
  };
}
