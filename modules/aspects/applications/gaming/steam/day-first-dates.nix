# The day-first-dates Millennium plugin, built from its TypeScript source in
# assets/day-first-dates. Its build type-checks and runs the unit tests, so
# the check below is just the build.
{ lib, ... }:
let
  dayFirstDatesPlugin =
    pkgs:
    pkgs.buildNpmPackage {
      pname = "day-first-dates";
      version = "1.0.0";
      src = ./assets/day-first-dates;
      npmDepsHash = "sha256-M8tAIBZoHw0UOWK8ziNXuQKeVkOcC4zVF7xD4CivEPs=";
      nodejs = pkgs.nodejs_24;

      doCheck = true;
      checkPhase = ''
        runHook preCheck
        npm run typecheck
        npm test
        runHook postCheck
      '';

      # A Millennium plugin is its manifest and the built scripts.
      installPhase = ''
        runHook preInstall
        mkdir -p $out
        cp -r plugin.json .millennium $out/
        runHook postInstall
      '';

      meta.license = lib.licenses.mit;
    };
in
{
  _module.args.dayFirstDatesPlugin = dayFirstDatesPlugin;

  perSystem =
    { pkgs, ... }:
    {
      checks.day-first-dates = dayFirstDatesPlugin pkgs;
    };
}
