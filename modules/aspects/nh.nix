{
  config,
  den,
  lib,
  ...
}:
let
  # Every den host, by name, whatever its system.
  denHosts = lib.foldl' (all: hosts: all // hosts) { } (lib.attrValues config.den.hosts);
in
{
  den.aspects.nh = {
    # The host whose Checkout Upgrades this one pushes paths it built itself,
    # which this host's Nix daemon only takes signed by a key it trusts
    # (ADR 0002).
    includes = [ den.aspects.secrets ];

    settings.signingKey = lib.mkOption {
      description = ''
        The key this host's Nix daemon signs every path it builds with, so the
        hosts it Upgrades (`upgradedFrom`) accept them, or null to sign
        nothing. The public half is set as is; the private half is a secret.
      '';
      default = null;
      type = lib.types.nullOr (
        lib.types.submodule {
          options = {
            publicKey = lib.mkOption {
              description = "The public half, as `nix key convert-secret-to-public` prints it.";
              # A key name, then an ed25519 public key: 32 bytes of base64.
              type = lib.types.strMatching "[A-Za-z0-9._-]+:[A-Za-z0-9+/]{43}=";
              example = "my-host-1:TBFOPRV94MqEYKvuVOOPDtUW5EY63N8z7cRgZDV+UK0=";
            };
            secret = lib.mkOption {
              description = "sops key name of the secret holding the private half, in `secrets.yaml`.";
              type = lib.types.strMatching "[A-Za-z0-9._/-]+";
              example = "keys/nix-signing/my-host";
            };
          };
        }
      );
    };

    settings.upgradedFrom = lib.mkOption {
      description = ''
        The host whose Checkout Upgrades this one, for a host with no Checkout
        (ADR 0002), or null. This host trusts that host's `signingKey`, which
        must be set.
      '';
      default = null;
      type = lib.types.nullOr (lib.types.strMatching "[A-Za-z0-9-]+");
      example = "my-host";
    };

    settings.checkout = lib.mkOption {
      description = ''
        The user's Checkout on this host, relative to their home. When null,
        nh has no default flake.
      '';
      default = null;
      # Relative to the home and never leaving it: no leading `/` or `~`, no `..`.
      type = lib.types.nullOr (
        lib.types.addCheck lib.types.str (
          path:
          !(lib.hasPrefix "/" path)
          && !(lib.hasPrefix "~" path)
          && !(lib.elem ".." (lib.splitString "/" path))
        )
      );
      example = "Projects/infra";
    };

    nixos =
      { config, host, ... }:
      let
        inherit (host.settings.nh) signingKey upgradedFrom;

        upgraderKey =
          let
            upgrader =
              denHosts.${upgradedFrom}
                or (throw "nh: ${host.name}'s upgradedFrom names ${upgradedFrom}, which is no den host (modules/aspects/nh.nix).");
          in
          if upgrader.settings.nh.signingKey == null then
            throw "nh: ${host.name} is Upgraded from ${upgradedFrom}, which has no signingKey to sign what it pushes (modules/aspects/nh.nix)."
          else
            upgrader.settings.nh.signingKey.publicKey;
      in
      {
        programs.nh = {
          enable = true;
          clean = {
            enable = true;
            extraArgs = "--keep 15 --optimise";
            dates = "Sun, 22:00";
          };
        };

        sops.secrets = lib.mkIf (signingKey != null) { ${signingKey.secret} = { }; };

        nix.settings = lib.mkMerge [
          (lib.mkIf (signingKey != null) {
            secret-key-files = [ config.sops.secrets.${signingKey.secret}.path ];
          })
          # Beside cache.nixos.org's key, which NixOS keeps.
          (lib.mkIf (upgradedFrom != null) { trusted-public-keys = [ upgraderKey ]; })
        ];
      };

    # `user` or `home.user`, whichever this home binds (docs/den-gotchas.md).
    homeManager =
      {
        config,
        home ? null,
        user ? home.user,
        ...
      }:
      let
        inherit (user.settings.nh) checkout;
      in
      {
        programs.nh = {
          enable = true;
          flake = lib.mkIf (checkout != null) "${config.home.homeDirectory}/${checkout}";
        };
      };
  };
}
