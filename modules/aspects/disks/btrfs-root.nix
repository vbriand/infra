# A whole-disk system layout: a 1 GiB ESP at /boot and a btrfs partition split
# into subvolumes. The btrfs top level is never mounted, so no subvolume shows
# up a second time under it, and every subvolume mounts with the same
# `compress`, since btrfs takes it from the first mount of the filesystem. The
# `btrfs-mounts` check (modules/hosts/btrfs-mounts.nix) keeps both true.
{ inputs, lib, ... }:
{
  flake-file.inputs = {
    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  den.aspects.disks.btrfs-root = {
    settings.device = lib.mkOption {
      description = ''
        The host's system disk, wiped by an install. When null, the layout
        configures nothing.
      '';
      default = null;
      # A stable name: one entry of /dev/disk/by-id, not a kernel name such as
      # /dev/sda that can point at another disk after a reboot.
      type = lib.types.nullOr (
        lib.types.addCheck lib.types.str (
          path:
          let
            name = lib.removePrefix "/dev/disk/by-id/" path;
          in
          lib.hasPrefix "/dev/disk/by-id/" path
          && builtins.match "[^/]+" name != null
          && !(lib.elem name [
            "."
            ".."
          ])
        )
      );
      example = "/dev/disk/by-id/nvme-Samsung_SSD_990_EVO_Plus_2TB_S7U7NU0Y417341K";
    };

    nixos =
      { host, ... }:
      let
        inherit (host.settings.disks.btrfs-root) device;
        # The same on every subvolume: btrfs applies only the first mount's.
        compression = "compress=zstd";
      in
      {
        imports = [ inputs.disko.nixosModules.disko ];

        # The disk and partition names make the partition labels the mounts
        # use (disk-main-root): renaming them breaks an installed host's boot.
        disko.devices.disk = lib.mkIf (device != null) {
          main = {
            inherit device;
            type = "disk";
            content = {
              type = "gpt";
              partitions = {
                ESP = {
                  priority = 1;
                  size = "1G";
                  type = "EF00";
                  content = {
                    type = "filesystem";
                    format = "vfat";
                    mountpoint = "/boot";
                    mountOptions = [ "umask=0077" ];
                  };
                };
                root = {
                  size = "100%";
                  content = {
                    type = "btrfs";
                    extraArgs = [
                      "-f"
                      "-L"
                      "NixOS"
                    ];
                    # No `mountpoint` here: it would mount the top level.
                    subvolumes = {
                      "/rootfs" = {
                        mountpoint = "/";
                        mountOptions = [
                          compression
                          "relatime"
                        ];
                      };
                      "/home" = {
                        mountpoint = "/home";
                        mountOptions = [
                          compression
                          "relatime"
                        ];
                      };
                      "/nix" = {
                        mountpoint = "/nix";
                        mountOptions = [
                          compression
                          "noatime"
                        ];
                      };
                      "/log" = {
                        mountpoint = "/var/log";
                        mountOptions = [
                          compression
                          "relatime"
                        ];
                      };
                    };
                  };
                };
              };
            };
          };
        };
      };
  };
}
