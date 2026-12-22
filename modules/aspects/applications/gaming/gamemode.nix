{ den, lib, ... }:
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
  # GameMode, which Steam runs every game under, and what it changes while a
  # game runs. Steam keeps the per-game opt-out, as it extends Steam's apps.
  den.aspects.applications.gaming.gamemode = {
    # Brightness is set over DDC/CI, which needs the `i2c` group that
    # `hardware.display` grants. A plain include: a `policy.when` guard on it
    # fails in standalone homes (docs/den-gotchas.md).
    includes = [ den.aspects.hardware.display ];

    # Set on the User on a host: the same share looks different on each panel.
    settings.brightness = {
      games = brightness "while one of the user's games runs under GameMode (Game brightness)";
      desktop = brightness "the rest of the time (Desktop brightness)";
    };

    user.extraGroups = [ "gamemode" ];

    nixos = { pkgs, ... }: {
      programs.gamemode = {
        enable = true;
        enableRenice = true;
        settings = {
          general = {
            softrealtime = "auto";
            renice = 10;
          };
          custom = {
            start = with pkgs; [
              "${lib.getExe power-profiles-daemon} set performance"
              "${lib.getExe libnotify} 'GameMode started'"
            ];
            end = with pkgs; [
              "${lib.getExe libnotify} 'GameMode ended'"
              "${lib.getExe power-profiles-daemon} set balanced"
            ];
          };
        };
      };
    };

    # `user` and `host`, or `home.user` and `home.host`, whichever this home
    # binds (docs/den-gotchas.md).
    homeManager =
      {
        home ? null,
        user ? home.user,
        host ? home.host,
        pkgs,
        ...
      }:
      let
        inherit (user.settings.applications.gaming.gamemode) brightness;
        main = host.displays.main;
        # Brightness is only set when the Main display is reachable over DDC/CI
        # and the user wants both values.
        controlsBrightness =
          main != null && main.serial != null && brightness.games != null && brightness.desktop != null;
        # The command setting the Main display's brightness over DDC/CI (VCP 0x10).
        brightnessCommand =
          value:
          "${lib.getExe pkgs.ddcutil} --sn ${lib.escapeShellArg main.serial} setvcp 10 ${toString value}";
      in
      {
        # The user's Game and Desktop brightness. GameMode runs these after the
        # host's hooks in /etc/gamemode.ini, so each user gets their own.
        xdg.configFile."gamemode.ini" = lib.mkIf controlsBrightness {
          text = lib.generators.toINI { listsAsDuplicateKeys = true; } {
            custom = {
              start = [ (brightnessCommand brightness.games) ];
              end = [ (brightnessCommand brightness.desktop) ];
            };
          };
        };
      };
  };
}
