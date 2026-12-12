# The host's displays and their Display modes (see GLOSSARY.md). Every display
# needs `edid` and `modes.native`; only the Main display has `modes.esports`.
{ lib, ... }:
let
  mode = lib.types.submodule {
    options = {
      width = lib.mkOption { type = lib.types.ints.positive; };
      height = lib.mkOption { type = lib.types.ints.positive; };
      refreshRate = lib.mkOption { type = lib.types.ints.positive; };
    };
  };

  native = lib.mkOption {
    type = mode;
    default = throw "modes.native is required: every display has a Native mode";
    defaultText = "required";
  };

  # KWin recognises a display by its EDID, not its connector.
  edid = lib.mkOption {
    description = ''
      The display's EDID identifier as KWin writes it in kwinoutputconfig.json
      (`edidIdentifier`): manufacturer, product, serial, week and year.
    '';
    type = lib.types.str;
    example = "DEL 41721 808728396 37 2026 0";
  };
in
{
  den.schema.host.imports = [
    {
      options.displays = {
        main = lib.mkOption {
          description = "The host's Main display, where games and the login prompt are shown.";
          default = null;
          type = lib.types.nullOr (
            lib.types.submodule {
              options = {
                connector = lib.mkOption {
                  type = lib.types.str;
                  example = "DP-3";
                };
                inherit edid;
                serial = lib.mkOption {
                  description = ''
                    The serial number ddcutil matches with `--sn` to reach this
                    display over DDC/CI: the EDID's text serial, not the binary
                    one in `edid`. When null, nothing controls it over DDC/CI.
                  '';
                  default = null;
                  type = lib.types.nullOr lib.types.str;
                  example = "B69R7K4";
                };
                scale = lib.mkOption {
                  description = "The desktop's scale factor on this display.";
                  type = lib.types.numbers.positive;
                  default = 1;
                };
                modes = {
                  inherit native;
                  esports = lib.mkOption {
                    type = lib.types.nullOr mode;
                    default = null;
                  };
                };
              };
            }
          );
        };

        side = lib.mkOption {
          description = "The host's Side displays, by connector.";
          default = { };
          type = lib.types.attrsOf (
            lib.types.submodule {
              options = {
                inherit edid;
                position = lib.mkOption {
                  description = "Which side of the Main display it sits on.";
                  type = lib.types.enum [
                    "left"
                    "right"
                  ];
                };
                modes = { inherit native; };
              };
            }
          );
        };
      };
    }
  ];
}
