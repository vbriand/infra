{ lib, ... }:
{
  # Builds the gamescope part of a Steam `wrappers` list, ending with `--`
  # (GameMode is appended for every game by steam.nix).
  #   output: gamescope's output size (-W/-H), usually `home.host.display`
  #   render: the game's internal render size (-w/-h)
  #   flags:  any other gamescope flags, passed through as-is
  _module.args.gamescopeWrapper =
    {
      pkgs,
      output ? null,
      render ? null,
      flags ? [ ],
    }:
    let
      size = w: h: s: [
        w
        (toString s.width)
        h
        (toString s.height)
      ];
    in
    [ (lib.getExe pkgs.gamescope) ]
    ++ lib.optionals (output != null) (size "-W" "-H" output)
    ++ lib.optionals (render != null) (size "-w" "-h" render)
    ++ flags
    ++ [ "--" ];
}
