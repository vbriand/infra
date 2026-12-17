{ lib, ... }:
{
  den.aspects.nh = {
    settings.checkout = lib.mkOption {
      description = ''
        The user's Checkout on this host, relative to their home. When null,
        nh has no default flake.
      '';
      default = null;
      # Relative to the home and never leaving it: no leading `/` or `~`, no `..`.
      type = lib.types.nullOr (
        lib.types.addCheck lib.types.str (
          path:
          !(lib.hasPrefix "/" path)
          && !(lib.hasPrefix "~" path)
          && !(lib.elem ".." (lib.splitString "/" path))
        )
      );
      example = "Projects/infra";
    };

    nixos = {
      programs.nh = {
        enable = true;
        clean = {
          enable = true;
          extraArgs = "--keep 15 --optimise";
          dates = "Sun, 22:00";
        };
      };
    };

    # `user` or `home.user`, whichever this home binds (docs/den-gotchas.md).
    homeManager =
      {
        config,
        home ? null,
        user ? home.user,
        ...
      }:
      let
        inherit (user.settings.nh) checkout;
      in
      {
        programs.nh = {
          enable = true;
          flake = lib.mkIf (checkout != null) "${config.home.homeDirectory}/${checkout}";
        };
      };
  };
}
