{ den, lib, ... }:
{
  den.aspects.applications.networking.ssh = {
    includes = [ den.aspects.secrets ];

    settings.keySecret = lib.mkOption {
      description = ''
        sops key name of the user's SSH private key. When set, the key is
        written to `~/.ssh/id_ed25519` and used for GitHub. `lock-secrets`
        loads `keys/ssh/<user name>`, so a key named otherwise isn't loaded
        there.
      '';
      default = null;
      type = lib.types.nullOr lib.types.str;
      example = "keys/ssh/alice";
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
        inherit (user.settings.applications.networking.ssh) keySecret;
      in
      {
        programs.ssh = {
          enable = true;
          enableDefaultConfig = false;
          settings."github.com" = lib.mkIf (keySecret != null) {
            IdentitiesOnly = true;
            IdentityFile = [
              "~/.ssh/id_ed25519"
            ];
          };
        };

        sops.secrets = lib.mkIf (keySecret != null) {
          ${keySecret}.path = "${config.home.homeDirectory}/.ssh/id_ed25519";
        };
      };
  };
}
