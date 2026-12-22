{
  # `host` or `home.host`, whichever this home binds (docs/den-gotchas.md).
  den.aspects.applications.gaming.games.la-noire.homeManager =
    {
      home ? null,
      host ? home.host,
      pkgs,
      ...
    }:
    {
      programs.steam.config.apps."110800" = {
        name = "L.A. Noire";
        files.game = {
          place = {
            ".".source = pkgs.fetchzip {
              # https://github.com/VaanaCZ/LANVP
              url = "https://github.com/VaanaCZ/LANVP/releases/download/v2.0/LaNoireVPatch_2.0.zip";
              hash = "sha256-iQYRUBwGhP+gA6coRDYbG1J2jPt73Tx0xb1HmMQaW9A=";
              stripRoot = false;
              postFetch = ''
                mv "$out/L.A.Noire" "$TMPDIR/vpatch"
                rm -rf "$out"
                mv "$TMPDIR/vpatch" "$out"
              '';
            };
          };

          patch = {
            "plugins/lanvp.ini" = {
              format = "ini";
              content = {
                "options" = {
                  skip_logos_and_legals = 1;
                };
              };
            };
          };
        };
        # Needed for V-Patch
        dllOverrides.dinput8 = "n,b";
        args = [
          "-res"
          (toString host.displays.main.modes.native.width)
          (toString host.displays.main.modes.native.height)
        ];
      };
    };
}
