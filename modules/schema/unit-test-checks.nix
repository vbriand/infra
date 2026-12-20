# For tests: the check that runs `tests` with `lib.debug.runTests` and fails
# on any failure, as `{ "<subject>-<kind>" = <check>; }` for `checks`, e.g.
# `checks = unitTestChecks { subject = "nh"; kind = "settings"; inherit tests; };`.
# `kind` names what the tests cover (CODING_STANDARDS.md, "Shared helpers"):
# `helpers` for pure helpers, `settings` for a setting's accept/reject rules,
# `guards` for both sides of a shared aspect's guards, `fixture` for what a
# fixture host that includes an aspect ends up with.
{
  perSystem =
    { pkgs, lib, ... }:
    {
      _module.args.unitTestChecks =
        {
          subject,
          kind,
          tests,
        }:
        let
          kinds = [
            "helpers"
            "settings"
            "guards"
            "fixture"
          ];
          name = "${subject}-${kind}";
          failures = lib.debug.runTests tests;
        in
        assert lib.assertMsg (lib.elem kind kinds)
          "unitTestChecks: ${subject}'s kind `${kind}` is none of ${lib.concatStringsSep ", " kinds}.";
        {
          ${name} =
            if failures == [ ] then
              pkgs.writeText "${name}-tests" "ok"
            else
              throw "${subject} ${kind} tests failed:\n${lib.generators.toPretty { } failures}";
        };
    };
}
