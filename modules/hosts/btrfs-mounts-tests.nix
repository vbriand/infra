# Unit tests for `btrfsMountProblems`, run by `nix flake check`. The fixtures
# follow what disko generates for a host's `fileSystems`.
{ btrfsMountProblems, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      mount = fsType: device: mountPoint: options: {
        ${mountPoint} = {
          inherit
            device
            fsType
            mountPoint
            options
            ;
        };
      };
      btrfs = mount "btrfs";
      root = btrfs "/dev/disk/by-partlabel/disk-main-root";
      esp = mount "vfat" "/dev/disk/by-partlabel/disk-main-ESP" "/boot" [ "umask=0077" ];
      games = btrfs "/dev/disk/by-id/nvme-WD_BLACK_SN850X_4000GB_224519803434-part2" "/mnt/games" [
        "compress=zstd"
      ];

      passes = fileSystems: btrfsMountProblems (lib.mergeAttrsList fileSystems) == [ ];

      failures = lib.debug.runTests {
        # The top level mounted at /partition-root, as hogwarts once did.
        testFailsOnTopLevelBesideSubvolumes = {
          expr = passes [
            esp
            (root "/" [
              "compress=zstd"
              "subvol=/rootfs"
            ])
            (root "/home" [
              "compress=zstd"
              "subvol=/home"
            ])
            (root "/partition-root" [ "defaults" ])
          ];
          expected = false;
        };
        # / mounted without `compress`, as hogwarts once did, so btrfs
        # ignores /home's.
        testFailsOnMismatchedCompression = {
          expr = passes [
            esp
            (root "/" [ "subvol=/rootfs" ])
            (root "/home" [
              "compress=zstd"
              "subvol=/home"
            ])
          ];
          expected = false;
        };
        # hogwarts' games disk: no subvolumes, so its top level is the mount.
        testPassesOnWholeDiskWithoutSubvolumes = {
          expr = passes [ games ];
          expected = true;
        };
        # disks.btrfs-root, beside hogwarts' games disk.
        testPassesOnFixedLayout = {
          expr = passes [
            esp
            games
            (root "/" [
              "x-initrd.mount"
              "compress=zstd"
              "relatime"
              "subvol=/rootfs"
            ])
            (root "/home" [
              "compress=zstd"
              "relatime"
              "subvol=/home"
            ])
            (root "/nix" [
              "x-initrd.mount"
              "compress=zstd"
              "noatime"
              "subvol=/nix"
            ])
            (root "/var/log" [
              "x-initrd.mount"
              "compress=zstd"
              "relatime"
              "subvol=/log"
            ])
          ];
          expected = true;
        };
        # subvolid=5 is the top level too.
        testFailsOnTopLevelBySubvolid = {
          expr = passes [
            (root "/" [
              "compress=zstd"
              "subvol=/rootfs"
            ])
            (root "/mnt/top" [
              "compress=zstd"
              "subvolid=5"
            ])
          ];
          expected = false;
        };
      };
    in
    {
      checks.btrfs-mounts-helpers =
        if failures == [ ] then
          pkgs.writeText "btrfs-mounts-helpers" "ok"
        else
          throw "btrfs mounts tests failed:\n${lib.generators.toPretty { } failures}";
    };
}
