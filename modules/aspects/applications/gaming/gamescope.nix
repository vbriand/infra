{ lib, ... }:
let
  # A Render size as a factor of a Display mode (or any { width; height; }),
  # each axis rounded to the nearest pixel: 0.85 of 5120x2160 is 4352x1836.
  scaledSize = scale: size: {
    width = builtins.floor (size.width * scale + 0.5);
    height = builtins.floor (size.height * scale + 0.5);
  };
in
{
  _module.args.scaledSize = scaledSize;

  # Builds the gamescope part of a Steam `wrappers` list, ending with `--`
  # (GameMode is appended for every game by steam.nix).
  #   output:      gamescope's output size (-W/-H), usually a Display mode
  #                such as `home.host.displays.main.modes.native`
  #   render:      the game's Render size (-w/-h)
  #   renderScale: the Render size as a factor of `output` (see `scaledSize`),
  #                instead of `render`
  #   flags:       any other gamescope flags, passed through as-is
  _module.args.gamescopeWrapper =
    {
      pkgs,
      output ? null,
      render ? null,
      renderScale ? null,
      flags ? [ ],
    }:
    assert lib.assertMsg (
      render == null || renderScale == null
    ) "gamescopeWrapper: pass either `render` or `renderScale`, not both";
    assert lib.assertMsg (
      renderScale == null || output != null
    ) "gamescopeWrapper: `renderScale` needs an `output` to scale";
    let
      size = w: h: s: [
        w
        (toString s.width)
        h
        (toString s.height)
      ];
      renderSize = if renderScale != null then scaledSize renderScale output else render;
    in
    [ (lib.getExe pkgs.gamescope) ]
    ++ lib.optionals (output != null) (size "-W" "-H" output)
    ++ lib.optionals (renderSize != null) (size "-w" "-h" renderSize)
    ++ flags
    ++ [ "--" ];
}
