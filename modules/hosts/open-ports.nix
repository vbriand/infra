# Checks each host's open firewall ports against modules/hosts/<host>/open-ports.txt,
# so a port an aspect opens as a side effect (sshd's 22, once) fails
# `nix flake check` and shows in review as a change to that file.
{ inputs, lib, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      hosts = lib.filterAttrs (_: nixos: nixos.pkgs.stdenv.hostPlatform.system == system) (
        inputs.self.nixosConfigurations or { }
      );

      # One line per open port or range, "<protocol> <port>[-<last>][ on <interface>]",
      # sorted by interface, protocol, then port; "all on <interface>" for a
      # trusted interface other than loopback, which reaches nothing outside the host.
      openPorts =
        nixos:
        let
          firewall = nixos.config.networking.firewall;
          rulesOf =
            interface: allowed:
            lib.concatMap
              (
                protocol:
                map (port: {
                  inherit interface protocol;
                  from = port;
                  to = port;
                }) allowed."allowed${protocol}Ports"
                ++ map (range: {
                  inherit interface protocol;
                  inherit (range) from to;
                }) allowed."allowed${protocol}PortRanges"
              )
              [
                "TCP"
                "UDP"
              ];
          rules = lib.sort (
            a: b:
            if a.interface != b.interface then
              a.interface < b.interface
            else if a.protocol != b.protocol then
              a.protocol < b.protocol
            else
              a.from < b.from
          ) (rulesOf "" firewall ++ lib.concatLists (lib.mapAttrsToList rulesOf firewall.interfaces));
          lineOf =
            rule:
            lib.toLower rule.protocol
            + " ${toString rule.from}"
            + lib.optionalString (rule.to != rule.from) "-${toString rule.to}"
            + lib.optionalString (rule.interface != "") " on ${rule.interface}";
          lines =
            lib.unique (map lineOf rules)
            ++ map (interface: "all on ${interface}") (
              lib.sort (a: b: a < b) (lib.remove "lo" firewall.trustedInterfaces)
            );
        in
        if firewall.enable then
          lib.concatMapStrings (line: line + "\n") lines
        else
          "firewall disabled: every listening port is reachable\n";
    in
    {
      checks.open-ports =
        pkgs.runCommand "open-ports"
          {
            nativeBuildInputs = [ pkgs.diffutils ];
            passthru.actual = lib.mapAttrs (_: openPorts) hosts;
          }
          ''
            status=0
            ${lib.concatStrings (
              lib.mapAttrsToList (
                name: nixos:
                let
                  expected = ./. + "/${name}/open-ports.txt";
                in
                ''
                  if ! diff -u --label expected --label actual \
                    ${if builtins.pathExists expected then expected else "/dev/null"} \
                    ${pkgs.writeText "${name}-open-ports" (openPorts nixos)}; then
                    echo "${name}'s open ports differ from modules/hosts/${name}/open-ports.txt (diff above)." >&2
                    echo "If that is intended, update the file:" >&2
                    echo "  nix eval --raw .#checks.${system}.open-ports.actual.${name} > modules/hosts/${name}/open-ports.txt" >&2
                    status=1
                  fi
                ''
              ) hosts
            )}
            [ "$status" = 0 ]
            touch $out
          '';
    };
}
