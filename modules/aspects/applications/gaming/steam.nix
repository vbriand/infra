{
  den,
  inputs,
  lib,
  ...
}:
{
  flake-file.inputs = {
    steam-config-nix = {
      url = "github:different-name/steam-config-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # Wraps a list of game aspects so they only apply where Steam is present,
  # e.g. `includes = whenSteam (with den.aspects.applications.gaming.games; [ sulfur ]);`
  _module.args.whenSteam =
    games:
    den.lib.policy.when ({ hasAspect, ... }: hasAspect den.aspects.applications.gaming.steam) (
      map den.lib.policy.include games
    );

  den.aspects.applications.gaming.steam = {
    includes = with den.aspects; [
      applications.gaming.boilr
      applications.gaming.gamemode
      applications.gaming.millennium
      secrets
    ];

    settings.userIdSecret = lib.mkOption {
      description = ''
        sops key name of the secret holding the user's Steam account ID (the
        folder name under Steam's `userdata`). When set, that folder is linked
        at `~/.local/state/steam/userdata`, a stable path other tools can use
        without knowing the ID.
      '';
      default = null;
      type = lib.types.nullOr lib.types.str;
      example = "ids/steam";
    };

    nixos = { pkgs, ... }: {
      programs = {
        steam = {
          enable = true;
          remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
          dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
          localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
          extraCompatPackages = with pkgs; [
            proton-ge-bin_edge
            steamtinkerlaunch
          ];
        };
      };

      environment = {
        systemPackages = with pkgs; [
          samrewritten
        ];
      };
    };

    # `user` or `home.user`, whichever this home binds (docs/den-gotchas.md).
    homeManager =
      {
        config,
        home ? null,
        user ? home.user,
        pkgs,
        ...
      }:
      let
        inherit (user.settings.applications.gaming.steam) userIdSecret;
      in
      {
        imports = [
          inputs.steam-config-nix.homeModules.default
          # Every Steam game runs under GameMode unless it sets `gamemode = false`.
          # `mkAfter` keeps gamemoderun last, i.e. inside gamescope after its `--`.
          {
            options.programs.steam.config.apps = lib.mkOption {
              type = lib.types.attrsOf (
                lib.types.submoduleWith {
                  modules = [
                    (
                      { config, ... }:
                      {
                        options.gamemode = lib.mkEnableOption "GameMode for this game" // {
                          default = true;
                        };
                        config.wrappers = lib.mkIf config.gamemode (lib.mkAfter [ "gamemoderun" ]);
                      }
                    )
                  ];
                }
              );
            };
          }
        ];

        # To find the internal name of a compatibility tool, one might manually
        # select it in the game's options, then open ~/.local/share/Steam/config/config.vdf
        # and search for the game's id in the "CompatToolMapping" object.
        programs.steam.config = {
          # Voir pour explorer une manière de définir les "launch options" dans apps.<id>.DefaultLaunchOption dans le fichier ~/.local/share/Steam/userdata/<steam-user-id>/config/localconfig.vdf
          enable = true;
          onSteamRunning = "close";
          defaultCompatTool = "Proton-GE";
        };

        sops.secrets = lib.mkIf (userIdSecret != null) { ${userIdSecret} = { }; };

        # The account ID is only known once sops-nix has decrypted it, so the
        # link is made by a user service ordered after it, not at build time.
        systemd.user.services.steam-userdata-link = lib.mkIf (userIdSecret != null) {
          Unit = {
            Description = "Link the Steam account's userdata folder at a stable path";
            After = [ "sops-nix.service" ];
            Wants = [ "sops-nix.service" ];
          };
          Service = {
            Type = "oneshot";
            ExecStart = toString (
              pkgs.writeShellScript "steam-userdata-link" ''
                id=$(< ${lib.escapeShellArg config.sops.secrets.${userIdSecret}.path})
                mkdir -p ${lib.escapeShellArg "${config.xdg.stateHome}/steam"}
                ln -sfn "$HOME/.steam/steam/userdata/$id" ${lib.escapeShellArg "${config.xdg.stateHome}/steam/userdata"}
              ''
            );
          };
          Install.WantedBy = [ "default.target" ];
        };
      };
  };
}
