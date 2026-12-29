# Brightness control for beauxbatons' Main display, an AMOLED panel (Samsung
# SDC A029) that ignores the standard controls, PWM and eDP AUX (#130). A daemon
# follows the kernel's intel_backlight device, which Plasma's slider sets, and
# writes each level to the panel's timing controller over /dev/drm_dp_aux0.
#
# amoled-profile.json holds those writes. It was computed from this very
# panel's factory calibration, so it is wrong for any other, even of the same
# model. The generator's output opens with the panel's unlock key, which is
# removed here: the daemon has just sent it, and a second one locks the panel
# again, which then ignores every write. To regenerate the profile, see #130: it
# needs a Windows driver, Samsung's SAMOPanel.sys, that must never be committed.
{
  den.aspects.beauxbatons.nixos =
    { lib, pkgs, ... }:
    let
      # Runs as root on the panel's raw AUX channel: review the daemon's diff
      # before moving the pin.
      src = pkgs.fetchFromGitHub {
        owner = "maxfridbe";
        repo = "galaxy-tabpro-s-linux";
        rev = "1a834211266b7265fca99412caec7927be576118";
        hash = "sha256-1YO5A9M/PbBrMFff3YkwzvqBjqVjq1iSzO9Zs1QVzSo=";
      };
    in
    {
      systemd.services.amoled-brightness = {
        description = "Brightness control for the AMOLED Main display";
        wantedBy = [ "graphical.target" ];
        # Starts from the level systemd restores, not the one the kernel boots with.
        after = [ "systemd-backlight@backlight:intel_backlight.service" ];
        environment.TABPRO_S_AMOLED_PROFILE = "${./amoled-profile.json}";
        serviceConfig = {
          ExecStart = "${lib.getExe pkgs.python3} ${src}/brightness/tabpro-s-brightness";
          Restart = "always";
          RestartSec = 3;

          # Root only to open the AUX channel, which root owns: no capability,
          # no other device, no network, and a read-only system. Not PrivateNetwork:
          # it mounts another sysfs, where inotify misses what the slider writes.
          CapabilityBoundingSet = "";
          DevicePolicy = "closed";
          DeviceAllow = [ "/dev/drm_dp_aux0 rw" ];
          IPAddressDeny = "any";
          LockPersonality = true;
          MemoryDenyWriteExecute = true;
          NoNewPrivileges = true;
          PrivateTmp = true;
          ProcSubset = "pid";
          ProtectClock = true;
          ProtectControlGroups = true;
          ProtectHome = true;
          ProtectHostname = true;
          ProtectKernelLogs = true;
          ProtectKernelModules = true;
          ProtectKernelTunables = true;
          ProtectProc = "invisible";
          ProtectSystem = "strict";
          RestrictAddressFamilies = "none";
          RestrictNamespaces = true;
          RestrictRealtime = true;
          RestrictSUIDSGID = true;
          SystemCallArchitectures = "native";
          SystemCallFilter = [
            "@system-service"
            "~@privileged @resources"
          ];
          UMask = "0077";
        };
      };
    };
}
