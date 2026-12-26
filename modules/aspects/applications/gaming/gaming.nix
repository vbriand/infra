{ den, lib, ... }:
{
  # A game's subfolder of the host's Mods folder (named after the game's
  # aspect), or null when the host has none, e.g. `gameModsFolder host "psychonauts"`.
  _module.args.gameModsFolder =
    host: game:
    let
      root = host.settings.applications.gaming.modsFolder;
    in
    if root == null then null else "${root}/${game}";

  den.aspects.applications.gaming = {
    settings.modsFolder = lib.mkOption {
      description = ''
        Absolute path where this host reaches the Mods folder: the mods that
        can't be fetched automatically, one subfolder per game. When null,
        games use none of its mods.
      '';
      default = null;
      type = lib.types.nullOr lib.types.externalPath;
      example = "/srv/games/mods";
    };

    includes = [
      den.aspects.applications.gaming.steam
    ];

    nixos = { pkgs, ... }: {
      boot.kernelModules = [ "ntsync" ];

      environment = {
        systemPackages = with pkgs; [
          heroic
          protonplus
        ];
        # Room for the shader caches games build, so they aren't rebuilt.
        variables.MESA_SHADER_CACHE_MAX_SIZE = "12G";
      };

      services = {
        ananicy = {
          enable = true;
          package = pkgs.ananicy-cpp;
          rulesProvider = pkgs.ananicy-rules-cachyos;
        };
      };
    };

    communication = {
      nixos = { pkgs, ... }: {
        environment.systemPackages = with pkgs; [
          discord
          teamspeak6-client
        ];
      };
    };
  };
}
