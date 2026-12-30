{
  den,
  inputs,
  lib,
  ...
}:
{
  flake-file.inputs = {
    nixos-millennium = {
      url = "github:re1n0/nixos-millennium/release";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  den.aspects.applications.gaming.millennium = {
    includes = with den.aspects; [
      applications.gaming.steamgriddb
      secrets
    ];

    nixos = { pkgs, ... }: {
      programs.steam.package = pkgs.steamWithMillennium;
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
        # The key belongs to `steamgriddb`, which this aspect includes.
        inherit (user.settings.applications.gaming.steamgriddb) apiKeySecret;

        # Upstream compiles these plugins' CSS to the build log instead of the
        # file their script embeds, so the script crashes when Steam starts:
        # Extendium's icon is missing, for one. Write the file, until upstream's
        # build step changes.
        withCss =
          name: plugin:
          plugin.overrideAttrs (
            old:
            let
              compile = "rsass ./public/${name}.scss --style=compressed";
            in
            {
              buildPhase =
                if lib.hasInfix "${compile}\n" old.buildPhase then
                  lib.replaceStrings [ compile ] [ "${compile} > ./public/${name}.css" ] old.buildPhase
                else
                  throw "nixos-millennium changed how ${plugin.pname} compiles its CSS: if it now writes ./public/${name}.css, drop `withCss` for it in modules/aspects/applications/gaming/millennium.nix";
            }
          );

        # Upstream doesn't package these two, so they are updated by hand. The
        # module names a plugin's folder and its entry in the enabled list after
        # `pname`, which must equal the `name` in its plugin.json: Millennium
        # leaves the plugin disabled otherwise.
        hltb-for-millennium = pkgs.fetchzip rec {
          pname = "hltb-for-millennium";
          version = "2.3.1";
          # https://github.com/jcdoll/hltb-millennium-plugin
          url = "https://github.com/jcdoll/hltb-millennium-plugin/releases/download/v${version}/hltb-for-millennium-${version}.zip";
          hash = "sha256-ugyPMBftbRhwWTmuKx/LP7xVVN+L7cT8f4iFtZJFoU0=";
        };
        steam-easygrid = pkgs.fetchzip {
          pname = "steam-easygrid";
          version = "4.6.3";
          # https://github.com/luthor112/steam-easygrid, whose releases are tagged by commit
          url = "https://github.com/luthor112/steam-easygrid/releases/download/dev-0f4acb60b674f571608fee971e5c58b5fd0f1cc5/steam-easygrid.zip";
          hash = "sha256-Bbel5ea5+cLVIc9K2b4TztmtAv202aLbu1/etEQnwhg=";
          stripRoot = false;
        };
      in
      {
        # Its NixOS module is left out: it would add the project's binary cache.
        imports = [ inputs.nixos-millennium.homeManagerModules.default ];

        # The module owns Millennium's config file, with the update checks off. A
        # change made in Millennium's settings lasts until the next Upgrade.
        #
        # `mkBefore`: declaring extensions makes the module add its own Extendium,
        # and of two plugins with the same name it links the first.
        programs.steam.plugins = lib.mkBefore [
          (withCss "achievements" pkgs.millenniumPlugins.achievement-groups)
          (withCss "extendium" pkgs.millenniumPlugins.extendium)
          pkgs.millenniumPlugins.non-steam-playtimes
          hltb-for-millennium
          steam-easygrid
        ];

        # Declares which Steam extensions to install, not their versions:
        # Steam's browser downloads them from the Chrome Web Store when it starts.
        programs.steam.extensions = [
          "kdbmhfkmnlmbkgbabkdealhhbfhlmmon" # SteamDB
          "dnhpnfgdlenaccegplpojghhmaamnnfp" # Augmented Steam
          "ddkjiahejlhfcafbddmgiahcphecmpfh" # uBlock Origin Lite
          "ngonfifpkpeefnhelnfdkficaiihklid" # ProtonDB for Steam
          "cdjdnohbfomlobiemcceejdnobfgnpje" # CS2 Profile Stats
          "hebdfnoheiibmkfobehgdbmilckpjjhl" # Steam Achievement Guide
        ];

        # HLTB keeps its settings in Millennium's config folder, and fills in its
        # defaults for the rest. The file is read-only: changes made in HLTB's
        # settings screen aren't saved.
        xdg.configFile."millennium/settings.json".text = builtins.toJSON {
          horizontalOffset = 80;
          storePosition = "achievements";
        };

        sops.templates = lib.mkIf (apiKeySecret != null) {
          "steam-easygrid/config.json" = {
            content = builtins.toJSON {
              api_key = config.sops.placeholder.${apiKeySecret};
              display_name_fallback = true;
              replace_custom_images = false;
              appids_excluded_from_replacement = "";
              prioritize_animated = false;
              prioritize_authors = [ ];
              expand_headers = "";
              expand_hero_image = false;
              collection_button = true;
              disable_webp = true;
              reapply_app_page = true;
              hide_type_settings = false;
              auto_replace_grids = false;
              auto_backup = true;
              backup_folder = "";
              backup_keep = 5;
              grids_config = {
                nsfw = "false";
                humor = "any";
                epilepsy = "any";
                types = "static,animated";
                mimes = "image/webp,image/png,image/jpeg";
                styles = "alternate,blurred,white_logo,material,no_logo";
                dimensions = "600x900,342x482,660x930,512x512,1024x1024";
              };
              wide_grids_config = {
                nsfw = "false";
                humor = "any";
                epilepsy = "any";
                types = "static,animated";
                mimes = "image/webp,image/png,image/jpeg";
                styles = "alternate,blurred,white_logo,material,no_logo";
                dimensions = "460x215,920x430,512x512,1024x1024";
              };
              heroes_config = {
                nsfw = "false";
                humor = "any";
                epilepsy = "any";
                types = "static,animated";
                mimes = "image/webp,image/png,image/jpeg";
                styles = "alternate,blurred,material";
              };
              logos_config = {
                nsfw = "false";
                humor = "any";
                epilepsy = "any";
                types = "static,animated";
                mimes = "image/webp,image/png";
                styles = "official,white,black,custom";
              };
              icons_config = {
                nsfw = "false";
                humor = "any";
                epilepsy = "any";
                types = "static,animated";
                mimes = "image/png,image/vnd.microsoft.icon";
                styles = "official,custom";
              };
              grids_width_mult = 5;
              wide_grids_width_mult = 5;
              heroes_width_mult = 10;
              logos_width_mult = 7;
              icons_width_mult = 7;
              app_page_button = true;
              icons_enabled = true;
            };
          };
        };

        # A copy, not the link sops-nix would make: Steam's container doesn't
        # show the folder secrets are decrypted to. It puts the API key in the
        # home unencrypted, as EasyGrid's own storage in Steam's browser does.
        # EasyGrid reads the file only when that storage is empty, as on a new
        # install, and writes its settings back to it.
        systemd.user.services.steam-easygrid-config = lib.mkIf (apiKeySecret != null) {
          Unit = {
            Description = "Copy EasyGrid's config to where Steam's container can read it";
            After = [ "sops-nix.service" ];
          };
          Service = {
            Type = "oneshot";
            ExecStart = toString (
              pkgs.writeShellScript "steam-easygrid-config" ''
                ${lib.getExe' pkgs.coreutils "install"} -D --mode=600 \
                  ${lib.escapeShellArg config.sops.templates."steam-easygrid/config.json".path} \
                  ${lib.escapeShellArg "${config.xdg.dataHome}/Steam/millennium/config/steam-easygrid/luthor112.steam-easygrid.config.json"}
              ''
            );
          };
          # An Upgrade restarts sops-nix, which then starts this again.
          Install.WantedBy = [
            "default.target"
            "sops-nix.service"
          ];
        };
      };
  };
}
