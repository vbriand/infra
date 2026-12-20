# Unit tests for the btrfs-root disk layout's settings, run by `nix flake check`.
{ den, settingsRejected, ... }:
{
  perSystem =
    {
      unitTestChecks,
      ...
    }:
    let
      accepts =
        device:
        !(settingsRejected { inherit (den.aspects) disks; } { disks.btrfs-root = { inherit device; }; });

      tests = {
        testDeviceAcceptsByIdPath = {
          expr = accepts "/dev/disk/by-id/nvme-Samsung_SSD_990_EVO_Plus_2TB_S7U7NU0Y417341K";
          expected = true;
        };
        testDeviceAcceptsNull = {
          expr = accepts null;
          expected = true;
        };
        testDeviceRejectsKernelName = {
          expr = accepts "/dev/sda";
          expected = false;
        };
        testDeviceRejectsRelativePath = {
          expr = accepts "disk/by-id/nvme-Samsung_SSD_990_EVO_Plus_2TB_S7U7NU0Y417341K";
          expected = false;
        };
        testDeviceRejectsPathLeavingById = {
          expr = accepts "/dev/disk/by-id/../../sda";
          expected = false;
        };
      };
    in
    {
      checks = unitTestChecks {
        subject = "btrfs-root";
        kind = "settings";
        inherit tests;
      };
    };
}
