{ den, lib, ... }:
{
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
        ...
      }:
      let
        # The key belongs to `steamgriddb`, which this aspect includes.
        inherit (user.settings.applications.gaming.steamgriddb) apiKeySecret;
      in
      {
        # The file is read-only: changes made in EasyGrid's settings screen
        # aren't saved.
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
            path = "${config.xdg.dataHome}/Steam/millennium/config/steam-easygrid/luthor112.steam-easygrid.config.json";
          };
        };
      };
  };
}
