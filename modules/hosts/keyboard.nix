# The host's Keyboard layout (see GLOSSARY.md).
{ lib, ... }:
{
  den.schema.host.imports = [
    {
      options.keyboard.layout = lib.mkOption {
        description = ''
          The host's Keyboard layout: the layout printed on its keys, as an
          xkb `layout-variant` name. When null, none is declared.
        '';
        default = null;
        type = lib.types.nullOr lib.types.str;
        example = "us-intl";
      };
    }
  ];
}
