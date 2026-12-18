# Defines all hosts + homes; each User is listed on its hosts in
# modules/users/<name>/entity.nix. Their aspects live in other files.
{
  # hogwarts host; valou is listed on it in modules/users/valou/entity.nix.
  den.hosts.x86_64-linux.hogwarts = {
    # Dell AW3926QW, a dual-mode panel (schema in display.nix).
    displays.main = {
      connector = "DP-3";
      edid = "DEL 41721 808728396 37 2026 0";
      serial = "B69R7K4";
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
    keyboard.layout = "us-intl";
    # The system disk, laid out by disks.btrfs-root.
    settings.disks.btrfs-root.device = "/dev/disk/by-id/nvme-Samsung_SSD_990_EVO_Plus_2TB_S7U7NU0Y417341K";
    # Only roles its users also have apply to them (modules/classes.nix).
    roles = [ "gaming" ];
    # The TV server on hogwarts' home network, for Kodi's PVR.
    settings.applications.media.kodi.tvheadend.host = "libreelec";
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
