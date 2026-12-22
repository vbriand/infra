{
  den,
  inputs,
  lib,
  ...
}:
let
  secretsPath = builtins.toString inputs.nix-secrets;
in
{
  flake-file.inputs = {
    nix-secrets = {
      url = "git+ssh://git@github.com/vbriand/nix-secrets?ref=master&shallow=1";
      flake = false;
    };
    sops-nix = {
      url = "github:mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # The wiring to the secret store, and nothing that names a secret: an aspect
  # that declares a secret includes this one, and with no secret declared,
  # sops-nix installs nothing. Who can decrypt a secret is set per file, in
  # nix-secrets' `.sops.yaml` (local clone: `~/Projects/nix-secrets`): see
  # ADR 0003.
  den.aspects.secrets = {
    nixos =
      let
        # The host decrypts its secrets with its SSH host key, the
        # recipient nix-secrets encrypts to for it.
        hostKeyPath = "/etc/ssh/ssh_host_ed25519_key";
      in
      {
        imports = [ inputs.sops-nix.nixosModules.sops ];

        sops = {
          defaultSopsFile = "${secretsPath}/secrets.yaml";
          validateSopsFiles = true;
          age.sshKeyPaths = [ hostKeyPath ];
        };

        # Generate the host key without running an SSH server.
        services.openssh = {
          generateHostKeys = true;
          hostKeys = [
            {
              path = hostKeyPath;
              type = "ed25519";
            }
          ];
        };
      };

    homeManager =
      { config, ... }:
      {
        imports = [ inputs.sops-nix.homeManagerModules.sops ];

        sops = {
          age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
          defaultSopsFile = "${secretsPath}/secrets.yaml";
          validateSopsFiles = true;
        };
      };

    # Opt-in for a host: every user on it gets their login password from
    # `passwords/<user name>` in `passwords.yaml`, the file every host that
    # includes this aspect can decrypt.
    passwords = {
      includes = [ den.aspects.secrets ];

      nixos =
        { config, host, ... }:
        let
          passwordSecret = user: "passwords/${user.userName}";
        in
        {
          sops.secrets = lib.mapAttrs' (
            _: user:
            lib.nameValuePair (passwordSecret user) {
              sopsFile = "${secretsPath}/passwords.yaml";
              neededForUsers = true;
            }
          ) host.users;

          users.users = lib.mapAttrs' (
            _: user:
            lib.nameValuePair user.userName {
              hashedPasswordFile = config.sops.secrets.${passwordSecret user}.path;
            }
          ) host.users;
        };
    };
  };
}
