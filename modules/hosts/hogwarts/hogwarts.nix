{ den, ... }:
{
  den.aspects.hogwarts = {
    includes = with den.aspects; [
      bootable
      disks.btrfs-root
      applications.development.editors.emacs
      applications.shells.fish
      flatpak
      applications.gaming.communication
      applications.terminals.ghostty
      applications.security.gpg
      nh
      secrets.passwords
      applications.networking.ssh
      applications.networking.syncthing
      hardware.amdgpu
      hardware.audio
      hardware.display
      hardware.gamepad
      hardware.mouse
      hardware.stream-deck
    ];

    # A workaround for this GPU and Main display's stutter, not for every AMD
    # GPU, so it stays here rather than in hardware.amdgpu.
    nixos.boot.kernelParams = [
      # Disable Panel self refresh and memory stutter mode to hopefully prevent micro stutters
      # https://wiki.archlinux.org/title/AMDGPU#Frozen_or_unresponsive_display_(flip_done_timed_out)
      "amdgpu.dcdebugmask=0x12"
    ];
  };
}
