{
  # The Steam library and the Mods folder, both on the /mnt/games disk below.
  den.hosts.x86_64-linux.hogwarts.settings = {
    applications.gaming.ludusavi.daily-backup.extraSteamLibraries = [
      "/mnt/games/SteamLibrary"
    ];
    applications.gaming.modsFolder = "/mnt/games/mods";
  };

  # The system disk comes from disks.btrfs-root; only the games disk is
  # declared here.
  den.aspects.hogwarts = {
    nixos =
      { pkgs, ... }:
      {
        # Not configured yet: only the tools, for disks.btrfs-root's subvolumes.
        environment.systemPackages = with pkgs; [
          snapper
          snapper-gui
        ];

        fileSystems."/mnt/games" = {
          device = "/dev/disk/by-id/nvme-WD_BLACK_SN850X_4000GB_224519803434-part2";
          fsType = "btrfs";
          options = [ "compress=zstd" ];
        };
      };
  };
}
