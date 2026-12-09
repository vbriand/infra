# `steam-probe`, which reports the dates on the pages open in Steam through
# its DevTools port; see docs/steam-plugins.md.
{
  perSystem =
    { pkgs, ... }:
    {
      packages.steam-probe = pkgs.writeShellApplication {
        name = "steam-probe";
        text = ''exec ${pkgs.lib.getExe pkgs.nodejs_24} ${./steam-probe.mjs} "$@"'';
      };
    };
}
