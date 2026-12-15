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

    homeManager =
      { home, pkgs, ... }:
      {
        home.packages = with pkgs; [
          nixfmt

          # # It is sometimes useful to fine-tune packages, for example, by applying
          # # overrides. You can do that directly here, just don't forget the
          # # parentheses. Maybe you want to install Nerd Fonts with a limited number of
          # # fonts?
          # (pkgs.nerdfonts.override { fonts = [ "FantasqueSansMono" ]; })

          # # You can also create simple shell scripts directly inside your
          # # configuration. For example, this adds a command 'my-hello' to your
          # # environment:
          # (pkgs.writeShellScriptBin "my-hello" ''
          #   echo "Hello, ${config.home.username}!"
          # '')
        ];
      };

    provides.hogwarts = {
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
