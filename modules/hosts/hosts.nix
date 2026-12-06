# Defines all hosts + users + homes.
# Then config their aspects in as many files you want.
{
  # valou user at hogwarts host.
  den.hosts.x86_64-linux.hogwarts = {
    # Dell AW3926QW, a dual-mode panel (schema in display.nix).
    displays.main = {
      connector = "DP-3";
      edid = "DEL 41721 808728396 37 2026 0";
      scale = 1.25;
      modes = {
        native = {
          width = 5120;
          height = 2160;
          refreshRate = 165;
        };
        esports = {
          width = 2560;
          height = 1080;
          refreshRate = 330;
        };
      };
    };
    displays.side."HDMI-A-1" = {
      edid = "ENC 9302 16843009 45 2013 0";
      position = "left";
      modes.native = {
        width = 1920;
        height = 1080;
        refreshRate = 60;
      };
    };
    roles = [ "gaming" ];
    # The TV server on hogwarts' home network, for Kodi's PVR.
    settings.applications.media.kodi.tvheadend.host = "libreelec";
    users = {
      valou = {
        roles = [ "gaming" ];
      };
    };
  };

  # Define a standalone home-manager for valou.
  den.homes.x86_64-linux."valou@hogwarts" = { };

  # Be sure to add nix-darwin input for this:
  # den.hosts.aarch64-darwin.apple.users.alice = { };

  # Other hosts can also have user valou.
  # den.hosts.x86_64-linux.south = {
  #   wsl = { }; # add nixos-wsl input for this.
  #   users.valou = { };
  #   users.orca = { };
  # };
}
