{ inputs, lib, ... }:
let
  # The KWin output layout (the contents of kwinoutputconfig.json) for a host's
  # `displays`: the Main display first, then each Side display, left or right
  # of it, top-aligned. Side displays on the same side are laid out in
  # connector order. Only the Main display is on: SDDM's theme draws a login
  # prompt on every display that is.
  kwinOutputConfig =
    { main, side }:
    let
      sides = lib.mapAttrsToList (connector: display: display // { inherit connector; }) side;
      # Main first, so its outputIndex and priority are 0.
      displays = [ main ] ++ sides;
      indexed = lib.imap0 (index: display: display // { inherit index; }) displays;

      # Positions are in logical pixels, after scaling.
      logicalWidth = display: builtins.floor (display.modes.native.width / (display.scale or 1));
      row =
        lib.filter (d: d.position or null == "left") indexed
        ++ [ (lib.head indexed) ]
        ++ lib.filter (d: d.position or null == "right") indexed;
      xs = lib.foldl' (acc: d: acc ++ [ ((lib.last acc) + logicalWidth d) ]) [ 0 ] row;
      placed = lib.imap0 (i: d: d // { x = lib.elemAt xs i; }) row;
    in
    [
      {
        name = "outputs";
        data = map (d: {
          connectorName = d.connector;
          edidIdentifier = d.edid;
          scale = d.scale or 1;
        }) indexed;
      }
      {
        name = "setups";
        data = [
          {
            lidClosed = false;
            outputs = map (d: {
              enabled = d.index == 0;
              outputIndex = d.index;
              position = {
                inherit (d) x;
                y = 0;
              };
              priority = d.index;
            }) (lib.sort (a: b: a.index < b.index) placed);
          }
        ];
      }
    ];
in
{
  _module.args.kwinOutputConfig = kwinOutputConfig;

  flake-file.inputs = {
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  den.aspects.desktops.plasma = {
    includes = [
      # SDDM's KWin keeps its own output layout, which it generates and rewrites
      # as displays come and go, and has stacked the Side display on top of the
      # Main display. Overwrite it with the host's layout each time SDDM starts;
      # KWin still writes to it at runtime, and the next start resets it.
      (
        { host, ... }:
        lib.optionalAttrs (host.displays.main != null) {
          nixos =
            { config, pkgs, ... }:
            let
              sddmHome = config.users.users.sddm.home;
              layout = pkgs.writeText "kwinoutputconfig.json" (builtins.toJSON (kwinOutputConfig host.displays));
            in
            {
              # KWin saves the file atomically, so it must own the folder too.
              services.displayManager.generic.preStart = ''
                install -d -o sddm -g sddm ${sddmHome}/.config
                install -m 0644 -o sddm -g sddm ${layout} ${sddmHome}/.config/kwinoutputconfig.json
              '';
            };
        }
      )
    ];

    nixos =
      { pkgs, ... }:
      {
        services = {
          desktopManager.plasma6.enable = true;
          displayManager = {
            defaultSession = "plasma";
            sddm = {
              enable = true;
              wayland.enable = true;
            };
          };
          xserver = {
            enable = true; # Enable the X11 and/or Wayland windowing system.
            excludePackages = [ pkgs.xterm ];
          };
        };

        environment = {
          plasma6.excludePackages = with pkgs.kdePackages; [
            plasma-browser-integration
            konsole
          ];
          systemPackages =
            with pkgs.kdePackages;
            [
              fcitx5-configtool
              kcalc # Calculator
              kcharselect # Tool to select and copy special characters from all installed fonts
              sddm-kcm # Configuration module for SDDM
              partitionmanager # Optional Manage the disk devices, partitions and file systems on your computer
              # kdotool # Enable automatic page switching for streamcontroller
            ]
            ++ (with pkgs; [
              wayland-utils # Wayland utilities
              wl-clipboard # Command-line copy/paste utilities for Wayland
            ]);
        };

        # https://nix-community.github.io/home-manager/index.xhtml#_why_do_i_get_an_error_message_about_literal_ca_desrt_dconf_literal_or_literal_dconf_service_literal
        programs.dconf.enable = true;

        programs.kdeconnect.enable = true;
        programs.kde-pim.enable = false;
      };

    homeManager = { osConfig, pkgs, ... }: {
      imports = [ inputs.plasma-manager.homeModules.plasma-manager ];

      programs.plasma = {
        enable = true;
        overrideConfig = true;
        workspace = {
          colorScheme = "BreezeDark";
          wallpaper = "${pkgs.kdePackages.plasma-workspace-wallpapers}/share/wallpapers/SafeLanding/contents/images/5120x2880.jpg";
        };
        panels = [
          {
            location = "top";
            height = 30;
            hiding = "autohide";
            screen = 0;
            widgets = [
              "org.kde.plasma.kickoff"
              "org.kde.plasma.pager"
              "org.kde.plasma.marginsseparator"
              "org.kde.plasma.panelspacer"
              "org.kde.plasma.digitalclock"
              "org.kde.plasma.panelspacer"
              "org.kde.plasma.systemtray"
              "org.kde.plasma.showdesktop"
            ];
          }
          {
            floating = true;
            lengthMode = "fit";
            location = "bottom";
            height = 52;
            hiding = "autohide";
            screen = 0;
            widgets = [ "org.kde.plasma.icontasks" ];
          }
        ];
        kwin = {
          effects = {
            shakeCursor.enable = false;
          };
        };
        # Spectacle also takes Print by default, which keeps the key from games
        # that need it, such as Lost Ark for its in-game pictures.
        spectacle.shortcuts.launch = "Meta+Shift+S";
        configFile."kwinrc".Wayland = {
          "InputMethod" = {
            shellExpand = true;
            value = "/run/current-system/sw/share/applications/fcitx5-wayland-launcher.desktop";
          };
        };
      };

      xdg.configFile."kdeconnect/config".text = ''
        [General]
        disabled_providers=AsyncLinkProvider
        keyAlgorithm=EC
        name=${osConfig.networking.hostName}
      '';
    };
  };
}
