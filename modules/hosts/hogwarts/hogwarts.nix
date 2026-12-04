{ den, inputs, ... }:
{
  den.aspects.hogwarts = {
    includes = with den.aspects; [
      bootable
      applications.development.editors.emacs
      applications.shells.fish
      flatpak
      applications.gaming.communication
      applications.terminals.ghostty
      applications.security.gpg
      nh
      secrets
      applications.networking.ssh
      applications.networking.syncthing
      hardware.monitor
    ];

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        boot.kernelParams = [
          # Disable Panel self refresh and memory stutter mode to hopefully prevent micro stutters
          # https://wiki.archlinux.org/title/AMDGPU#Frozen_or_unresponsive_display_(flip_done_timed_out)
          "amdgpu.dcdebugmask=0x12"
        ];

        hardware.xone.enable = true;

        # Enable overclocking https://github.com/ilya-zlobintsev/LACT/blob/master/docs/Overclocking-(AMD).md
        hardware.amdgpu.overdrive.enable = true;

        environment = {
          systemPackages = with pkgs; [
            bat
            (bottles.override { removeWarningPopup = true; })
            caprine
            git
            hardinfo2 # System information and benchmarks for Linux systems
            lact # GPU metrics and overclocking
            obsidian
            piper # Mouse configuration GUI
            snapper
            snapper-gui
            streamcontroller
            tealdeer
            wayland-utils # Wayland utilities
            wget
            wl-clipboard # Command-line copy/paste utilities for Wayland
          ];
          variables = {
            AMD_VULKAN_ICD = "RADV"; # Enforce RADV Vulkan implementation https://docs.mesa3d.org/drivers/radv.html
            MESA_SHADER_CACHE_MAX_SIZE = "12G";
          };
        };

        i18n.inputMethod = {
          enable = true;
          type = "fcitx5";
          fcitx5 = {
            # Disable setting the GTK_IM_MODULE & QT_IM_MODULE environment variables to
            # avoid getting a warning and a potential blinking issue on KDE Plasma.
            # https://fcitx-im.org/wiki/Using_Fcitx_5_on_Wayland#KDE_Plasma
            waylandFrontend = true;
            settings = {
              inputMethod = {
                GroupOrder."0" = "Default";
                "Groups/0" = {
                  Name = "Default";
                  "Default Layout" = "us-intl";
                  DefaultIM = "keyboard-fr-ergol";
                };
                "Groups/0/Items/0".Name = "keyboard-us-intl";
                "Groups/0/Items/1".Name = "keyboard-fr-ergol";
              };
              globalOptions = {
                Behavior = {
                  ActiveByDefault = false;
                };
                Hotkey = {
                  EnumerateWithTriggerKeys = true;
                };
                "Hotkey/TriggerKeys"."0" = "Control+Alt+space";
              };
            };
          };
        };

        services = {
          ratbagd.enable = true;
          xserver = {
            enable = true; # Enable the X11 and/or Wayland windowing system.
            excludePackages = [ pkgs.xterm ];
          };
        };

        systemd.services = {
          lact = {
            description = "AMDGPU Control Daemon";
            after = [ "multi-user.target" ];
            wantedBy = [ "multi-user.target" ];
            serviceConfig = {
              ExecStart = "${lib.getExe pkgs.lact} daemon";
            };
            enable = true;
          };
        };

        # https://nix-community.github.io/home-manager/index.xhtml#_why_do_i_get_an_error_message_about_literal_ca_desrt_dconf_literal_or_literal_dconf_service_literal
        programs.dconf.enable = true;

        # https://www.reddit.com/r/linuxquestions/comments/lmhqkm/zramctl_reports_81mb_used_swapon_reports_900mb/
        zramSwap.enable = true;
      };

    # Host provides default home environment for its users
    # (appears to be broken at the moment)
    /*
      provides.to-users = { user, ... }: {
        hardware.i2c.enable = true; # Allow changing the monitor's brightness
        users.users.${user.name}.extraGroups = [ "i2c" ];
        homeManager =
          { pkgs, ... }:
          {
            home.packages = [ pkgs.vim ];
          };
      };
    */
  };
}
