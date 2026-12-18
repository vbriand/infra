{ den, ... }:
{
  # What every host valou logs into gets, so a new host (beauxbatons, ADR
  # 0002) adds it once. A host includes it and keeps only its own hardware.
  den.aspects.host-base = {
    includes = with den.aspects; [
      bootable
      disks.btrfs-root
      applications.security.gpg
      secrets.passwords
      hardware.audio

      # Also in valou's base aspect, but each has a host side of its own:
      # fish as every user's interactive shell, ghostty's terminfo for root
      # and sudo shells, nh's store cleanup and Syncthing's firewall ports.
      applications.shells.fish
      applications.terminals.ghostty
      nh
      applications.networking.syncthing
    ];
  };
}
