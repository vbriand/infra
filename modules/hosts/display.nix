# The host's Display and its Display modes (see GLOSSARY.md). Every host that
# sets `display` must give it a `modes.native`; `modes.esports` is optional.
{ lib, ... }:
let
  mode = lib.types.submodule {
    options = {
      width = lib.mkOption { type = lib.types.ints.positive; };
      height = lib.mkOption { type = lib.types.ints.positive; };
      refreshRate = lib.mkOption { type = lib.types.ints.positive; };
    };
  };
in
{
  den.schema.host.imports = [
    {
      options.display = lib.mkOption {
        description = "The Display a host's games are shown on.";
        default = null;
        type = lib.types.nullOr (
          lib.types.submodule {
            options = {
              connector = lib.mkOption {
                type = lib.types.str;
                example = "DP-3";
              };
              modes = {
                native = lib.mkOption {
                  type = mode;
                  default = throw "display.modes.native is required: every Display has a Native mode";
                  defaultText = "required";
                };
                esports = lib.mkOption {
                  type = lib.types.nullOr mode;
                  default = null;
                };
              };
            };
          }
        );
      };
    }
  ];
}
