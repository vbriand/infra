# Tests of `secretsSteamCannotRead` (steam.nix) on hand-built homes.
{
  perSystem =
    { secretsSteamCannotRead, unitTestChecks, ... }:
    let
      homeWith =
        sops:
        {
          home.homeDirectory = "/home/test";
          xdg = {
            configHome = "/home/test/.config";
            dataHome = "/home/test/.local/share";
          };
        }
        // sops;
      templateAt = path: homeWith { sops.templates.example.path = path; };
    in
    {
      checks = unitTestChecks {
        subject = "secrets-steam-can-read";
        kind = "helpers";
        tests = {
          testTemplateInSteam = {
            expr = secretsSteamCannotRead (
              templateAt "/home/test/.local/share/Steam/millennium/config/example.json"
            );
            expected = [ "template example" ];
          };
          testTemplateThroughSteamLink = {
            expr = secretsSteamCannotRead (templateAt "/home/test/.steam/steam/example.json");
            expected = [ "template example" ];
          };
          testTemplateInAPlugin = {
            expr = secretsSteamCannotRead (
              templateAt "/home/test/.local/share/millennium/plugins/example/config.json"
            );
            expected = [ "template example" ];
          };
          testSecretInMillenniumConfig = {
            expr = secretsSteamCannotRead (homeWith {
              sops.secrets.key.path = "/home/test/.config/millennium/key";
            });
            expected = [ "secret key" ];
          };
          testDefaultPath = {
            expr = secretsSteamCannotRead (templateAt "/home/test/.config/sops-nix/secrets/rendered/example");
            expected = [ ];
          };
          testFolderNamedLikeSteam = {
            expr = secretsSteamCannotRead (templateAt "/home/test/.local/share/SteamTools/example.json");
            expected = [ ];
          };
          testHomeWithoutSecrets = {
            expr = secretsSteamCannotRead (homeWith { });
            expected = [ ];
          };
        };
      };
    };
}
