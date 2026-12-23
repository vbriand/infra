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
    # The System disk, laid out by disks.btrfs-root.
    settings.disks.btrfs-root.device = "/dev/disk/by-id/nvme-Samsung_SSD_990_EVO_Plus_2TB_S7U7NU0Y417341K";
    # Only roles its users also have apply to them (modules/classes.nix).
    roles = [ "gaming" ];
    # The TV server on hogwarts' home network, for Kodi's PVR.
    settings.applications.media.kodi.tvheadend.host = "libreelec";
    # Signs what it builds, so the hosts it Upgrades take what it pushes.
    settings.nh.signingKey = {
      publicKey = "hogwarts-1:TBFOPRV94MqEYKvuVOOPDtUW5EY63N8z7cRgZDV+UK0=";
      secret = "keys/nix-signing/hogwarts";
    };
  };

  # beauxbatons host, a Galaxy TabPro S Upgraded from hogwarts (ADR 0002);
  # valou is listed on it in modules/users/valou/entity.nix.
  den.hosts.x86_64-linux.beauxbatons = {
    displays.main = {
      connector = "eDP-1";
      edid = "SDC 41001 0 50 2015 0";
      scale = 1.5;
      modes.native = {
        width = 2160;
        height = 1440;
        refreshRate = 60;
      };
    };
    keyboard.layout = "fr";
    # The System disk, laid out by disks.btrfs-root.
    settings.disks.btrfs-root.device = "/dev/disk/by-id/ata-LITEON_CV1-8B128_002603102J4Q";
    settings.nh.upgradedFrom = "hogwarts";
  };

  # valou's standalone home on hogwarts. On beauxbatons their home is built
  # inside the host instead (ADR 0002).
  den.homes.x86_64-linux."valou@hogwarts" = { };
}
