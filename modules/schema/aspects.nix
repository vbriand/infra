# Which aspects reach a host or home, and through which include.
#
# den skips an aspect nothing includes without a word, so a dropped include
# shows only as config missing from the build. The `unreached-aspects` check
# fails on any aspect of this repo with content of its own that no host or
# home resolves. The `dropped-nixos-content` check fails on an aspect whose
# `nixos` content a host only gets through a user's own includes, which den
# keeps from the host. `nix eval --raw .#entities.<host>.aspectTree` (entities.nix)
# shows the include path to each aspect a host resolves, its users' included.
{
  config,
  den,
  includedAspectPaths,
  inputs,
  lib,
  ...
}:
let
  inherit (den.lib.aspects.fx.keyClassification) isStructuralKey;

  # Whether a key of an aspect names a child aspect, rather than pipeline
  # machinery, class content or quirk data.
  isAspectKey = k: !(isStructuralKey k || (den.classes or { }) ? ${k} || (den.quirks or { }) ? ${k});

  # The "a/b/c" identities of every aspect in `aspects` with content of its own:
  # a class module or includes. Namespaces such as `applications`, which only
  # hold other aspects, have none.
  aspectsWithContent =
    aspects:
    let
      hasContent =
        node:
        lib.any (k: (den.classes or { }) ? ${k}) (builtins.attrNames node)
        || (builtins.isList (node.includes or null) && node.includes != [ ]);
      walk =
        path: node:
        lib.optional (hasContent node) (lib.concatStringsSep "/" path)
        ++ lib.concatLists (
          lib.mapAttrsToList (k: walk (path ++ [ k ])) (
            lib.filterAttrs (k: v: isAspectKey k && builtins.isAttrs v) node
          )
        );
    in
    lib.concatLists (lib.mapAttrsToList (k: walk [ k ]) aspects);

  # An entity's resolved aspects as an indented tree, one identity per line under
  # the aspect that includes it. `nodes` is the entity's flat list, each node
  # carrying its `identity` and its resolved `includes`. An include has no
  # identity of its own: it is its namespace (`meta.aspect-chain`) and `name`.
  # Only nodes `expand` accepts have their includes read or start a tree; the
  # others show only where an accepted node includes them. An anonymous node
  # that includes nothing, such as an empty guard, is left out.
  aspectTree =
    { nodes, expand }:
    let
      byIdentity = lib.listToAttrs (map (node: lib.nameValuePair node.identity node) nodes);
      # An anonymous include's chain is null, and its name already is its identity.
      identityOf =
        child:
        lib.concatStringsSep "/" ((lib.defaultTo [ ] (child.meta.aspect-chain or null)) ++ [ child.name ]);
      childrenOf =
        node: lib.sort (a: b: a < b) (map identityOf (lib.optionals (expand node.identity) node.includes));
      included = lib.genAttrs (lib.concatMap childrenOf nodes) (_: true);
      roots = lib.filter (
        identity:
        let
          node = byIdentity.${identity};
        in
        !(included ? ${identity})
        && expand identity
        && (!lib.hasInfix "<" identity || childrenOf node != [ ])
      ) (lib.attrNames byIdentity);
      render =
        depth: identity:
        [ "${lib.strings.replicate depth "  "}${identity}" ]
        ++ lib.concatMap (render (depth + 1)) (
          lib.optionals (byIdentity ? ${identity}) (childrenOf byIdentity.${identity})
        );
    in
    lib.concatLines (lib.concatMap (render 0) roots);

  # The top-level aspects defined under this repo's modules/, leaving out den's
  # own (batteries, `wsl-host-aspect`, each home's entity aspect).
  definedHere = lib.filterAttrs (
    _: aspect: lib.hasPrefix "${inputs.self.outPath}/modules/" (aspect.meta.file or "")
  ) den.aspects;

  # den throws while computing the includes of some of its own nodes (`default`,
  # its batteries, anonymous host and user nodes), so only this repo's are read.
  isDefinedHere = identity: definedHere ? ${lib.head (lib.splitString "/" identity)};
  # The same, for a dotted path such as `applications.shells.fish`.
  isLocalAspect = path: definedHere ? ${lib.head (lib.splitString "." path)};

  # The dotted paths of `roots` and of every aspect they include, at any depth.
  # Only aspects `isLocal` accepts have their includes read.
  reachedAspectPaths =
    { aspects, isLocal }:
    roots:
    let
      walk =
        seen: frontier:
        let
          new = lib.filter (path: !(seen ? ${path})) (lib.unique frontier);
        in
        if new == [ ] then
          seen
        else
          walk (seen // lib.genAttrs new (_: true)) (
            lib.concatMap (path: lib.optionals (isLocal path) (includedAspectPaths aspects path)) new
          );
    in
    lib.attrNames (walk { } roots);

  # The aspects whose `nixos` content den keeps from a host, as
  # `{ host; user; aspect; }`: those a user on it reaches through their own
  # aspect (its includes, at any depth) that the host reaches neither through
  # its own aspect nor through the user's `provides.<host>` or
  # `provides.to-hosts`. `hostUsers` maps each host to its users' names; only
  # aspects `isLocal` accepts are read or reported.
  droppedNixosContent =
    {
      aspects,
      hostUsers,
      isLocal,
    }:
    let
      reached = reachedAspectPaths { inherit aspects isLocal; };
      hasNixos = path: lib.attrByPath (lib.splitString "." path) { } aspects ? nixos;
    in
    lib.concatLists (
      lib.mapAttrsToList (
        host: users:
        let
          hostSide = lib.genAttrs (reached (
            [ host ]
            ++ lib.concatMap (user: [
              "${user}.provides.${host}"
              "${user}.provides.to-hosts"
            ]) users
          )) (_: true);
        in
        lib.concatMap (
          user:
          map (aspect: { inherit host user aspect; }) (
            lib.filter (path: isLocal path && hasNixos path && !(hostSide ? ${path})) (reached [ user ])
          )
        ) users
      ) hostUsers
    );

  hostTree =
    host:
    aspectTree {
      nodes = host.hasAspect.allAspects;
      expand = isDefinedHere;
    };

  entities = lib.concatMap lib.attrValues (
    lib.attrValues config.den.hosts ++ lib.attrValues config.den.homes
  );

  # A host's list holds its users' scopes too, which is where a game behind a
  # `whenSteam` guard shows up.
  reached = lib.genAttrs (lib.concatMap (
    entity: map (node: node.identity) entity.hasAspect.allAspects
  ) entities) (_: true);

  unreached = lib.filter (id: !(reached ? ${id})) (aspectsWithContent definedHere);

  dropped = droppedNixosContent {
    aspects = den.aspects;
    hostUsers = lib.mapAttrs (_: host: lib.attrNames host.users) (
      lib.foldl' (all: system: all // system) { } (lib.attrValues config.den.hosts)
    );
    isLocal = isLocalAspect;
  };
in
{
  _module.args = {
    inherit
      isAspectKey
      aspectsWithContent
      aspectTree
      hostTree
      isLocalAspect
      reachedAspectPaths
      droppedNixosContent
      ;
  };

  perSystem =
    { pkgs, ... }:
    {
      checks.unreached-aspects =
        if unreached == [ ] then
          pkgs.writeText "unreached-aspects" "ok"
        else
          throw ''
            No host or home includes these aspects, so den drops their content without a word:
            ${lib.concatMapStrings (id: "  ${id}\n") unreached}
            Include each where it belongs (a host's includes, or a user's provides.<host>),
            or delete it. `nix eval --raw .#entities.<host>.aspectTree` shows what a host gets.'';

      checks.dropped-nixos-content =
        if dropped == [ ] then
          pkgs.writeText "dropped-nixos-content" "ok"
        else
          throw ''
            These aspects reach a host only through a user's own includes, so den keeps their
            nixos content from that host without a word (docs/den-gotchas.md):
            ${lib.concatMapStrings (d: "  ${d.aspect} (${d.user} on ${d.host})\n") dropped}
            A host-wide need goes in the host's includes (host-base for every host); a User's
            choice goes in their provides.<host> or provides.to-hosts.'';
    };
}
