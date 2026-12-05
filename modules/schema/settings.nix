# Per-aspect settings on hosts and users. An aspect declares `settings` next to
# its classes and reads them back in a class module as
# `user.settings.<aspect path>` or `home.host.settings.<aspect path>`.
{ den, lib, ... }:
let
  settings = {
    options.settings = lib.mkOption {
      type = import ./_settings-type.nix { inherit den lib; };
      default = { };
      description = "Per-aspect typed settings, at each aspect's path under den.aspects.";
    };
  };
in
{
  den.reservedKeys = [ "settings" ];

  den.schema.host.imports = [ settings ];
  den.schema.user.imports = [ settings ];
}
