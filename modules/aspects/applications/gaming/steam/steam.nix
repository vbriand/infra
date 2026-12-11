{
  dayFirstDatesPlugin,
  den,
  inputs,
  lib,
  ...
}:
{
  flake-file.inputs = {
    millennium.url = "github:SteamClientHomebrew/Millennium?dir=packages/nix";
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
    includes = with den.aspects.applications.gaming; [
      boilr
      steamgriddb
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

    user.extraGroups = [ "gamemode" ];

    nixos = { pkgs, ... }: {
      nixpkgs.overlays = [ inputs.millennium.overlays.default ];

      programs = {
        steam = {
          enable = true;
          package = pkgs.millennium-steam;
          remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
          dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
          localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
          extraCompatPackages = with pkgs; [
            proton-ge-bin_edge
            steamtinkerlaunch
          ];
        };
        gamemode = {
          enable = true;
          enableRenice = true;
          settings = {
            general = {
              softrealtime = "auto";
              renice = 10;
            };
            custom = {
              start = with pkgs; [
                "${lib.getExe ddcutil} -d 1 setvcp 10 90"
                "${lib.getExe power-profiles-daemon} set performance"
                "${lib.getExe libnotify} 'GameMode started'"
              ];
              end = with pkgs; [
                "${lib.getExe libnotify} 'GameMode ended'"
                "${lib.getExe power-profiles-daemon} set balanced"
                "${lib.getExe ddcutil} -d 1 setvcp 10 44"
              ];
            };
          };
        };
      };

      environment = {
        systemPackages = with pkgs; [
          samrewritten
        ];
      };
    };

    # Reached from a host's includes, so the user comes from `home`: a
    # `user` argument isn't bound there and would skip this module.
    homeManager =
      {
        config,
        home,
        pkgs,
        ...
      }:
      let
        inherit (home.user.settings.applications.gaming.steamgriddb) apiKeySecret;
        inherit (home.user.settings.applications.gaming.steam) userIdSecret;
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

        # Steam formats its own dates month-first in English; this plugin puts
        # the day first. Millennium keeps the enabled plugins in a config file
        # it rewrites itself, so the plugin is added to that list rather than
        # the file being managed. Millennium creates the file on first launch.
        xdg.dataFile."millennium/plugins/day-first-dates".source = dayFirstDatesPlugin pkgs;
        home.activation.enableDayFirstDates =
          let
            jq = lib.getExe pkgs.jq;
          in
          config.lib.dag.entryAfter [ "writeBoundary" ] ''
            config=${lib.escapeShellArg "${config.xdg.configHome}/millennium/config.json"}
            if [[ -f $config ]] && ! ${jq} -e '.plugins.enabledPlugins | index("day-first-dates")' "$config" >/dev/null; then
              if [[ -v DRY_RUN ]]; then
                echo "Would enable the day-first-dates Millennium plugin in $config"
              else
                tmp=$(mktemp "$config.XXXXXX")
                chmod --reference="$config" "$tmp"
                if ${jq} '.plugins.enabledPlugins += ["day-first-dates"]' "$config" >"$tmp"; then
                  mv "$tmp" "$config"
                else
                  rm -f "$tmp"
                fi
              fi
            fi
          '';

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

        sops.templates = lib.mkIf (apiKeySecret != null) {
          "steam-easygrid/config.json" = {
            content = ''
              {
                  "api_key": "${config.sops.placeholder.${apiKeySecret}}",
                  "display_name_fallback": true,
                  "replace_custom_images": true,
                  "appids_excluded_from_replacement": [],
                  "prioritize_animated":  false,
                  "expand_headers": "",
                  "app_page_button": true,
                  "grids_config": {
                      "nsfw": "false",
                      "humor": "any",
                      "epilepsy": "any",
                      "types": "static,animated",
                      "mimes": "image/webp,image/png,image/jpeg",
                      "styles": "alternate,blurred,white_logo,material,no_logo",
                      "dimensions": "600x900,342x482,660x930,512x512,1024x1024"
                  },
                  "wide_grids_config": {
                      "nsfw": "false",
                      "humor": "any",
                      "epilepsy": "any",
                      "types": "static,animated",
                      "mimes": "image/webp,image/png,image/jpeg",
                      "styles": "alternate,blurred,white_logo,material,no_logo",
                      "dimensions": "460x215,920x430,512x512,1024x1024"
                  },
                  "heroes_config": {
                      "nsfw": "false",
                      "humor": "any",
                      "epilepsy": "any",
                      "types": "static,animated",
                      "mimes": "image/webp,image/png,image/jpeg",
                      "styles": "alternate,blurred,material"
                  },
                  "logos_config": {
                      "nsfw": "false",
                      "humor": "any",
                      "epilepsy": "any",
                      "types": "static,animated",
                      "mimes": "image/webp,image/png",
                      "styles": "official,white,black,custom"
                  },
                  "icons_config": {
                      "nsfw": "false",
                      "humor": "any",
                      "epilepsy": "any",
                      "types": "static,animated",
                      "mimes": "image/png,image/vnd.microsoft.icon",
                      "styles": "official,custom"
                  },
                  "grids_width_mult": 5,
                  "heroes_width_mult": 10,
                  "logos_width_mult": 7
              }
            '';
            path = "${config.xdg.dataHome}/millennium/plugins/steam-easygrid/config.json";
          };
        };
      };
  };
}
