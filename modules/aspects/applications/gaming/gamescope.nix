{ lib, ... }:
{
  # Builds a Steam `wrappers` list that runs a game under gamescope, then gamemode.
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
    ++ [
      "--"
      "gamemoderun"
    ];
}
