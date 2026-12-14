{ den, lib, ... }:
{
  # A game's subfolder of the host's Mods folder (named after the game's
  # aspect), or null when the host has none, e.g. `gameModsFolder home "psychonauts"`.
  _module.args.gameModsFolder =
    home: game:
    let
      root = home.host.settings.applications.gaming.modsFolder;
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
      nixos =
        { pkgs, ... }:
        let
          # TeamSpeak deletes old builds from its server as soon as a new one
          # ships, so nixpkgs' beta5.2 no longer downloads. Until
          # NixOS/nixpkgs#601375 lands, fetch beta5.3 from the Internet
          # Archive, as that PR does. Any other nixpkgs version (stable 6.0.0
          # included, which versionOlder ranks below a beta) means the
          # override is stale.
          deletedVersion = "6.0.0-beta5.2";
          archivedVersion = "6.0.0-beta5.3";
          teamspeak6-client =
            if pkgs.teamspeak6-client.version == deletedVersion then
              pkgs.teamspeak6-client.overrideAttrs {
                version = archivedVersion;
                src = pkgs.fetchurl {
                  url = "https://web.archive.org/web/20261212135413/https://files.teamspeak-services.com/pre_releases/client/${archivedVersion}/teamspeak-client.tar.xz";
                  hash = "sha256-huSjPe8suSKbhvvaNLsRKYVfu76YcM6oIUGZFL83jTU=";
                };
              }
            else
              throw "nixpkgs now has teamspeak6-client ${pkgs.teamspeak6-client.version}: remove the ${archivedVersion} override in modules/aspects/applications/gaming/gaming.nix";
        in
        {
          environment = {
            systemPackages = [
              pkgs.discord
              teamspeak6-client
            ];
          };
        };
    };
  };
}
