# Facts about the person behind a user, read by any aspect that needs them.
{ lib, ... }:
{
  den.schema.user.imports = [
    {
      options.identity = lib.mkOption {
        description = "Who the user is.";
        default = { };
        type = lib.types.submodule {
          options = {
            displayName = lib.mkOption {
              description = "Full name, as shown to others (git author, ...).";
              type = lib.types.str;
              default = "";
              example = "Jane Doe";
            };
            email = lib.mkOption {
              description = "Primary email address.";
              type = lib.types.str;
              default = "";
              example = "jane@example.com";
            };
            gpgKey = lib.mkOption {
              description = "GPG key ID to sign with, or null for none.";
              type = lib.types.nullOr lib.types.str;
              default = null;
              example = "2708255FFF876F95";
            };
          };
        };
      };
    }
  ];
}
