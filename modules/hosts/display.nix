# The host's displays and their Display modes (see GLOSSARY.md). A host that
# sets `displays.main` must give it a `modes.native`; `modes.esports` is optional.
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
      options.displays.main = lib.mkOption {
        description = "The host's Main display, where games are shown.";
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
                  default = throw "displays.main.modes.native is required: every display has a Native mode";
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
