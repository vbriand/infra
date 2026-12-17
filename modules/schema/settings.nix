# Per-aspect settings on hosts and users. An aspect declares `settings` next to
# its classes and reads them back in a class module as
# `user.settings.<aspect path>` or `host.settings.<aspect path>` (in a
# `homeManager` module, `user` and `host` default to `home`'s: docs/den-gotchas.md).
{
  den,
  isAspectKey,
  lib,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (den.lib.aspects.fx.keyClassification) isStructuralKey;

  # den's aspect-settings generator, as its guide (guides/aspect-settings) gives
  # it since den #777 (27efd74): one submodule per aspect-tree node that leads
  # to a `settings` block, so settings paths mirror aspect paths. Keep it in
  # step with that guide until den ships a builtin settings type (den #776).

  isClass = k: (den.classes or { }) ? ${k};
  isQuirk = k: (den.quirks or { }) ? ${k};

  # The keys of den.aspects are always aspect names, even one named like a
  # class or quirk. Inside an aspect, such a key holds that class's or quirk's
  # data instead.
  skipKey = isRoot: k: if isRoot then isStructuralKey k else !(isAspectKey k);

  # A key below the root that is named like a class or quirk but whose
  # `settings` holds option declarations is an aspect den reads as that
  # class's or quirk's data: its settings would vanish, with only a "does not
  # exist" error where a value is set.
  hasOptions =
    v:
    builtins.isAttrs v && (v._type or null == "option" || lib.any hasOptions (builtins.attrValues v));
  collides =
    isRoot: k: v:
    !isRoot && (isClass k || isQuirk k) && builtins.isAttrs v && hasOptions (v.settings or { });

  # `settings` is either a bare attrset of options, or a module with
  # options / config / imports.
  reshape = raw: if raw ? options || raw ? config || raw ? imports then raw else { options = raw; };

  hasSettingsDeep =
    isRoot: node:
    builtins.isAttrs node
    && (
      node ? settings
      || lib.any (
        k:
        let
          v = node.${k} or null;
        in
        (!(skipKey isRoot k) && hasSettingsDeep false v) || collides isRoot k v
      ) (builtins.attrNames node)
    );

  # One submodule per aspect-tree node. A node can carry its own settings
  # and also be the parent of aspects that do.
  nodeModule =
    path: node:
    let
      isRoot = path == [ ];
      own = reshape (node.settings or { });
      children = lib.filterAttrs (
        k: v: (!(skipKey isRoot k) && builtins.isAttrs v && hasSettingsDeep false v) || collides isRoot k v
      ) node;
    in
    {
      imports = own.imports or [ ];
      config = own.config or { };
      options =
        (own.options or { })
        // lib.mapAttrs (
          name: child:
          let
            kind = if isQuirk name then "quirk" else "class";
          in
          if collides isRoot name child then
            throw "settings: aspect `${
              lib.concatStringsSep "." (path ++ [ name ])
            }` declares settings, but `${name}` is a registered ${kind}, so den reads it as that data and its settings would be dropped. Rename the aspect or the ${kind}."
          else
            mkOption {
              type = types.submodule (nodeModule (path ++ [ name ]) child);
              default = { };
              description = "Settings under ${name}";
            }
        ) children;
    };

  aspectSettingsType = aspects: types.submodule (nodeModule [ ] aspects);

  settingsOf =
    aspects: values:
    (lib.evalModules {
      modules = [
        {
          options.settings = mkOption {
            type = aspectSettingsType aspects;
            default = { };
          };
          config.settings = values;
        }
      ];
    }).config.settings;

  settings = {
    options.settings = mkOption {
      type = aspectSettingsType (den.aspects or { });
      default = { };
      description = "Per-aspect typed settings, at each aspect's path under den.aspects.";
    };
  };
in
{
  # The type of an entity's settings for an aspect tree.
  _module.args.aspectSettingsType = aspectSettingsType;

  # For tests: the settings an entity gets for the aspect tree `aspects`, with
  # `values` set on it, e.g. `settingsOf { inherit (den.aspects) nh; } { nh.checkout = "x"; }`.
  _module.args.settingsOf = settingsOf;

  # For tests: whether `values` fail to evaluate as settings for `aspects`.
  _module.args.settingsRejected =
    aspects: values: !(builtins.tryEval (builtins.deepSeq (settingsOf aspects values) null)).success;

  den.reservedKeys = [ "settings" ];

  den.schema.host.imports = [ settings ];
  den.schema.user.imports = [ settings ];
}
