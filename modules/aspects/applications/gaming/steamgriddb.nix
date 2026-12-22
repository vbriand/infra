{ den, lib, ... }:
{
  # The user's SteamGridDB API key, shared by every tool that fetches
  # artwork from SteamGridDB. Those tools read its setting to render their own
  # config, and include this aspect for the sops secret it declares: the
  # setting exists on every user whether or not the aspect is included.
  den.aspects.applications.gaming.steamgriddb = {
    includes = [ den.aspects.secrets ];

    settings.apiKeySecret = lib.mkOption {
      description = ''
        sops key name of the user's SteamGridDB API key. When null, the
        tools that need it render no config.
      '';
      default = null;
      type = lib.types.nullOr lib.types.str;
      example = "keys/api/steamgriddb";
    };

    # `user` or `home.user`, whichever this home binds (docs/den-gotchas.md).
    homeManager =
      {
        home ? null,
        user ? home.user,
        ...
      }:
      let
        inherit (user.settings.applications.gaming.steamgriddb) apiKeySecret;
      in
      {
        sops.secrets = lib.mkIf (apiKeySecret != null) { ${apiKeySecret} = { }; };
      };
  };
}
