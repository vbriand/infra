# Checks that beauxbatons declares no secret of its Users: their homes there
# have no sops secret or template, so the host needs no age key of theirs and
# losing it exposes none of their secrets (#86). An aspect that starts reading
# a User-level secret on every host turns this red: set that secret's setting
# on the User's entry for each host that needs it instead, as valou's SSH
# `keySecret` is set on hogwarts only.
{ lib, nixosHostsOn, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      host = "beauxbatons";
      nixos = nixosHostsOn system;
      homes = nixos.${host}.config.home-manager.users;
      # A home without the `secrets` aspect has no `sops` option, and no secret.
      declared = lib.mapAttrs (
        _: home:
        map (name: "secret ${name}") (lib.attrNames (home.sops.secrets or { }))
        ++ map (name: "template ${name}") (lib.attrNames (home.sops.templates or { }))
      ) homes;
      problems = lib.filterAttrs (_: names: names != [ ]) declared;
    in
    {
      # Only on the system beauxbatons is built for.
      checks = lib.optionalAttrs (nixos ? ${host}) {
        beauxbatons-holds-no-user-secret =
          assert lib.assertMsg (
            homes != { }
          ) "beauxbatons-holds-no-user-secret: ${host} builds no home, so there is nothing to check.";
          pkgs.runCommand "beauxbatons-holds-no-user-secret" { passthru = { inherit declared; }; } (
            if problems == { } then
              "touch $out"
            else
              ''
                cat >&2 <<'EOF'
                ${
                  lib.concatStrings (
                    lib.mapAttrsToList (
                      user: names:
                      "${user}'s home on ${host} declares ${lib.concatStringsSep ", " names}, but ${host} holds no secret of its Users.\n"
                    ) problems
                  )
                }EOF
                exit 1
              ''
          );
      };
    };
}
