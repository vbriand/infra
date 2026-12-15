{
  den,
  inputs,
  lib,
  ...
}:
{
  den.aspects.valou = {
    includes = with den.aspects; [
      den.batteries.define-user
      den.batteries.primary-user
      applications.shells.fish
      applications.terminals.ghostty
      nh
      applications.media.kodi
      secrets
      applications.networking.syncthing
      applications.browsers.zen-browser
      applications.networking.ssh
    ];

    user =
      { config, ... }:
      {
        hashedPasswordFile = config.sops.secrets."passwords/valou".path;
      };

    provides.hogwarts = {
      # Aspects valou gets on hogwarts only, unlike the includes above.
      includes = with den.aspects; [
        hardware.audio.effects
        applications.development.editors.emacs
        applications.development.editors.vscode
        applications.development.editors.zed
        applications.development.vcs.git
        applications.development.vcs.better-commits
        applications.gaming
        applications.gaming.ludusavi.daily-backup
        desktops.plasma
      ];

      # valou's apps on hogwarts, still system packages until #65.
      nixos =
        { pkgs, ... }:
        {
          environment.systemPackages = with pkgs; [
            bat
            (bottles.override { removeWarningPopup = true; })
            caprine
            git
            hardinfo2 # System information and benchmarks for Linux systems
            obsidian
            tealdeer
            wget
          ];

          programs = {
            firefox.enable = true;
            thunderbird.enable = true;
          };
        };
    };

    # user can provide NixOS configurations
    # to any host it is included on
    provides.to-hosts = {
      includes = with den.aspects; [
        i18n.input-method
      ];
      nixos = { pkgs, ... }: { };
    };
  };
}
