# Per-aspect settings on hosts and users. An aspect declares `settings` next to
# its classes and reads them back in a class module as
# `home.user.settings.<aspect path>` or `home.host.settings.<aspect path>`.
{
  den,
  lib,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (den.lib.aspects.fx.keyClassification) isStructuralKey;

  # den's aspect-settings generator (guides/aspect-settings): one submodule per
  # aspect-tree node that leads to a `settings` block, so settings paths mirror
  # aspect paths.
  #
  # Keys that are pipeline machinery, class content or quirk data,
  # never child aspects.
  skipKey = k: isStructuralKey k || (den.classes or { }) ? ${k} || (den.quirks or { }) ? ${k};

  # `settings` is either a bare attrset of options, or a module with
  # options / config / imports.
  reshape = raw: if raw ? options || raw ? config || raw ? imports then raw else { options = raw; };

  hasSettingsDeep =
    node:
    builtins.isAttrs node
    && (
      node ? settings
      || lib.any (k: !(skipKey k) && hasSettingsDeep (node.${k} or null)) (builtins.attrNames node)
    );

  # One submodule per aspect-tree node. A node can carry its own settings
  # and also be the parent of aspects that do.
  nodeModule =
    node:
    let
      own = reshape (node.settings or { });
      children = lib.filterAttrs (k: v: !(skipKey k) && builtins.isAttrs v && hasSettingsDeep v) node;
    in
    {
      imports = own.imports or [ ];
      config = own.config or { };
      options =
        (own.options or { })
        // lib.mapAttrs (
          name: child:
          mkOption {
            type = types.submodule (nodeModule child);
            default = { };
            description = "Settings under ${name}";
          }
        ) children;
    };

  aspectSettingsType = aspects: types.submodule (nodeModule aspects);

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
