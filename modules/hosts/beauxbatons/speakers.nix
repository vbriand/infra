# Sound from beauxbatons' built-in speakers (#129). Two MAX98925 amps, behind
# the ALC298 codec, drive them, and no kernel fixup sets those up. This writes
# the settings Samsung's Windows driver gives them, once per boot: they last
# through codec power saving and suspend, until the amps lose power. The kernel
# itself mutes the speakers while headphones are plugged in.
{ tabproSLinux, ... }:
{
  den.aspects.beauxbatons.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      # Windows' own gain, +19 dB. Windows also protects the speakers in
      # software and Linux doesn't, so a higher gain (31 at most) can damage them.
      environment.etc."tabpro-s/speakers.conf".text = "GAIN=25\n";

      systemd.services.speaker-amps = {
        description = "Set up the built-in speakers' amps";
        # udev reaches this target once the sound card exists. Wanting it from
        # here would reach it before the driver loads, when DeviceAllow finds
        # no char-alsa to allow, so opening the codec's device would fail.
        wantedBy = [ "sound.target" ];
        after = [ "sound.target" ];
        restartTriggers = [ config.environment.etc."tabpro-s/speakers.conf".source ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          Restart = "on-failure";
          RestartSec = 3;
          ExecStart = "${lib.getExe pkgs.python3} ${tabproSLinux pkgs}/audio/w700-speakers";

          # Not root: opening the codec's device takes the audio group and
          # CAP_SYS_RAWIO, whose raw I/O calls the syscall filter blocks. The
          # script also tries to turn off the codec's power saving, which only
          # root can: that fails without harm, and the speakers don't need it.
          DynamicUser = true;
          AmbientCapabilities = [ "CAP_SYS_RAWIO" ];
          SupplementaryGroups = [ "audio" ];
          CapabilityBoundingSet = [ "CAP_SYS_RAWIO" ];
          DevicePolicy = "closed";
          DeviceAllow = [ "char-alsa rw" ];
          IPAddressDeny = "any";
          LockPersonality = true;
          MemoryDenyWriteExecute = true;
          ProcSubset = "pid";
          ProtectClock = true;
          ProtectControlGroups = true;
          ProtectHome = true;
          ProtectHostname = true;
          ProtectKernelLogs = true;
          ProtectKernelModules = true;
          ProtectKernelTunables = true;
          ProtectProc = "invisible";
          RestrictAddressFamilies = "none";
          RestrictNamespaces = true;
          RestrictRealtime = true;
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
