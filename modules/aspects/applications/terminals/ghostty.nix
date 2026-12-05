{
  den.aspects.applications.terminals.ghostty = {
    nixos = { pkgs, ... }: {
      environment = {
        systemPackages = with pkgs; [ ghostty ];
      };
    };

    homeManager = {
      programs.ghostty = {
        enable = true;
        enableFishIntegration = true; # TODO: enable only when fish is used.
        settings = {
          theme = "Synthwave";
        };
      };

      dconf = {
        enable = true;
        settings = {
          "org/gnome/desktop/interface" = {
            gtk-enable-primary-paste = true;
          };
        };
      };
    };
  };
}
