# For tests: the config of a bare home-manager home built from `modules`,
# without den, e.g. `homeConfigWith [ den.aspects.<path>.homeManager ]`.
# An aspect's `homeManager` module fits only while it reads no den context
# (`home`, `user`, `host`); see docs/den-gotchas.md.
{ inputs, ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      _module.args.homeConfigWith =
        modules:
        (inputs.home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            {
              home = {
                username = "test";
                homeDirectory = "/home/test";
                # As den.default sets in modules/defaults.nix.
                stateVersion = "25.05";
              };
            }
          ]
          ++ modules;
        }).config;
    };
}
