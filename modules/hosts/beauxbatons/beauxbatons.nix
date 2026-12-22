{ den, ... }:
{
  den.aspects.beauxbatons = {
    includes = with den.aspects; [
      host-base
      # Its Upgrades are pushed from hogwarts (ADR 0002).
      applications.networking.ssh.server
      hardware.intel-gpu
      hardware.tablet
    ];
  };
}
