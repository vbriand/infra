# Unit tests for the helpers in plasma.nix, run by `nix flake check`.
{ kwinOutputConfig, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      main = {
        connector = "DP-3";
        edid = "DEL 41721 808728396 37 2026 0";
        scale = 1.25;
        modes.native = {
          width = 5120;
          height = 2160;
          refreshRate = 165;
        };
      };

      sideDisplay = position: {
        edid = "ENC 9302 16843009 45 2013 0";
        inherit position;
        modes.native = {
          width = 1920;
          height = 1080;
          refreshRate = 60;
        };
      };

      # Each output's x position, by outputIndex.
      outputXs =
        displays:
        let
          setups = lib.findFirst (part: part.name == "setups") null (kwinOutputConfig displays);
        in
        map (output: output.position.x) (lib.head setups.data).outputs;

      failures = lib.debug.runTests {
        testMainDisplayAlone = {
          expr = kwinOutputConfig {
            inherit main;
            side = { };
          };
          expected = [
            {
              name = "outputs";
              data = [
                {
                  connectorName = "DP-3";
                  edidIdentifier = "DEL 41721 808728396 37 2026 0";
                  scale = 1.25;
                }
              ];
            }
            {
              name = "setups";
              data = [
                {
                  lidClosed = false;
                  outputs = [
                    {
                      enabled = true;
                      outputIndex = 0;
                      position = {
                        x = 0;
                        y = 0;
                      };
                      priority = 0;
                    }
                  ];
                }
              ];
            }
          ];
        };
        # The Main display starts where the Side display ends.
        testSideDisplayOnTheLeft = {
          expr = kwinOutputConfig {
            inherit main;
            side."HDMI-A-1" = sideDisplay "left";
          };
          expected = [
            {
              name = "outputs";
              data = [
                {
                  connectorName = "DP-3";
                  edidIdentifier = "DEL 41721 808728396 37 2026 0";
                  scale = 1.25;
                }
                {
                  connectorName = "HDMI-A-1";
                  edidIdentifier = "ENC 9302 16843009 45 2013 0";
                  scale = 1;
                }
              ];
            }
            {
              name = "setups";
              data = [
                {
                  lidClosed = false;
                  outputs = [
                    {
                      enabled = true;
                      outputIndex = 0;
                      position = {
                        x = 1920;
                        y = 0;
                      };
                      priority = 0;
                    }
                    # Off, so only the Main display shows the login prompt.
                    {
                      enabled = false;
                      outputIndex = 1;
                      position = {
                        x = 0;
                        y = 0;
                      };
                      priority = 1;
                    }
                  ];
                }
              ];
            }
          ];
        };
        # A Side display on the right starts at the Main display's width after
        # scaling: 5120 / 1.25.
        testSideDisplayOnTheRight = {
          expr = outputXs {
            inherit main;
            side."HDMI-A-1" = sideDisplay "right";
          };
          expected = [
            0
            4096
          ];
        };
      };
    in
    {
      checks.plasma-helpers =
        if failures == [ ] then
          pkgs.writeText "plasma-helpers-tests" "ok"
        else
          throw "plasma helper tests failed:\n${lib.generators.toPretty { } failures}";
    };
}
