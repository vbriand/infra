# Defines all hosts + users + homes.
# Then config their aspects in as many files you want.
{
  # valou user at hogwarts host.
  den.hosts.x86_64-linux.hogwarts = {
    # Dell AW3926QW, a dual-mode panel. `modes.native` is required on every
    # host's display; `modes.esports` is optional.
    display = {
      connector = "DP-3";
      modes = {
        native = {
          width = 5120;
          height = 2160;
          refreshRate = 165;
        };
        esports = {
          width = 2560;
          height = 1080;
          refreshRate = 330;
        };
      };
    };
    roles = [ "gaming" ];
    users = {
      valou = {
        roles = [ "gaming" ];
      };
    };
  };

  # Define a standalone home-manager for valou.
  den.homes.x86_64-linux."valou@hogwarts" = { };

  # Be sure to add nix-darwin input for this:
  # den.hosts.aarch64-darwin.apple.users.alice = { };

  # Other hosts can also have user valou.
  # den.hosts.x86_64-linux.south = {
  #   wsl = { }; # add nixos-wsl input for this.
  #   users.valou = { };
  #   users.orca = { };
  # };
}
