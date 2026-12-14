{ lib, ... }:
{
  den.aspects.hardware.display = {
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
