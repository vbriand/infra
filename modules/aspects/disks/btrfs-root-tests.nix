# Unit tests for the btrfs-root disk layout's settings, run by `nix flake check`.
{ den, settingsRejected, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      accepts =
        device:
        !(settingsRejected { inherit (den.aspects) disks; } { disks.btrfs-root = { inherit device; }; });

      failures = lib.debug.runTests {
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
      checks.btrfs-root-settings =
        if failures == [ ] then
          pkgs.writeText "btrfs-root-settings-tests" "ok"
        else
          throw "btrfs-root settings tests failed:\n${lib.generators.toPretty { } failures}";
    };
}
