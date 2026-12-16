{ den, lib, ... }:
{
  den.aspects.applications.gaming.boilr = {
    includes = with den.aspects; [
      applications.gaming.steamgriddb
      secrets
    ];

    nixos = { pkgs, ... }: {
      environment = {
        systemPackages = with pkgs; [
          boilr
        ];
      };
    };

    # Reached from a host's includes, so the user comes from `home`: a
    # `user` argument isn't bound there and would skip this module.
    homeManager =
      { config, home, ... }:
      let
        # The key belongs to `steamgriddb`, which this aspect includes.
        inherit (home.user.settings.applications.gaming.steamgriddb) apiKeySecret;
      in
      {
        sops = lib.mkIf (apiKeySecret != null) {
          templates."boilr/config.toml" = {
            content = ''
              debug = false
              config_version = 1
              blacklisted_games = [3465099058, 3189141097, 2359371798, 3459535138, 3863540611, 2901383340, 3703033866, 3851515050, 3262922216, 3903359044]

              [steamgrid_db]
              enabled = true
              auth_key = "${config.sops.placeholder.${apiKeySecret}}"
              prefer_animated = false
              banned_images = []
              only_download_boilr_images = false
              allow_nsfw = false

              [steam]
              create_collections = false
              optimize_for_big_picture = false
              stop_steam = true
              start_steam = true

              [bottles]
              enabled = true

              [epic_games]
              enabled = false
              safe_launch = []

              [flatpak]
              enabled = false

              [gog]
              enabled = false
              create_symlinks = true

              [heroic]
              enabled = true
              launch_games_through_heroic = []
              default_launch_through_heroic = true

              [itch]
              enabled = false
              create_symlinks = true

              [legendary]
              enabled = false

              [lutris]
              enabled = false
              executable = "lutris"
              flatpak = true
              flatpak_image = "net.lutris.Lutris"
              installed = true

              [origin]
              enabled = false

              [uplay]
              enabled = false

              [minigalaxy]
              enabled = false
              create_symlinks = false
            '';
            path = "${config.xdg.configHome}/boilr/config.toml";
          };
        };
      };
  };
}
