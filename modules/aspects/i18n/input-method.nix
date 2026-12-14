# fcitx5 with the host's Keyboard layout active by default, and the User's
# Typing layout a hotkey away (see GLOSSARY.md). It is configured system-wide,
# so a host gets one Typing layout (#66).
{ lib, ... }:
{
  den.aspects.i18n.input-method = {
    settings.typingLayout = lib.mkOption {
      description = ''
        The User's Typing layout, as an xkb `layout-variant` name. When null,
        the User has none and this aspect configures nothing.
      '';
      default = null;
      type = lib.types.nullOr lib.types.str;
      example = "fr-ergol";
    };

    nixos =
      { host, user, ... }:
      let
        keyboardLayout = host.keyboard.layout;
        inherit (user.settings.i18n.input-method) typingLayout;
        layouts = lib.unique [
          keyboardLayout
          typingLayout
        ];
      in
      lib.mkIf (typingLayout != null) {
        assertions = [
          {
            assertion = keyboardLayout != null;
            message = "${user.name}'s Typing layout needs ${host.name}'s Keyboard layout: set keyboard.layout on the host.";
          }
        ];

        i18n.inputMethod = {
          enable = true;
          type = "fcitx5";
          fcitx5 = {
            # Disable setting the GTK_IM_MODULE & QT_IM_MODULE environment variables to
            # avoid getting a warning and a potential blinking issue on KDE Plasma.
            # https://fcitx-im.org/wiki/Using_Fcitx_5_on_Wayland#KDE_Plasma
            waylandFrontend = true;
            settings = {
              inputMethod = {
                GroupOrder."0" = "Default";
                "Groups/0" = {
                  Name = "Default";
                  "Default Layout" = keyboardLayout;
                  DefaultIM = "keyboard-${typingLayout}";
                };
              }
              // lib.listToAttrs (
                lib.imap0 (
                  i: layout: lib.nameValuePair "Groups/0/Items/${toString i}" { Name = "keyboard-${layout}"; }
                ) layouts
              );
              globalOptions = {
                Behavior = {
                  ActiveByDefault = false;
                };
                Hotkey = {
                  EnumerateWithTriggerKeys = true;
                };
                "Hotkey/TriggerKeys"."0" = "Control+Alt+space";
              };
            };
          };
        };
      };
  };
}
