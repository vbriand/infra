{
  inputs,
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

  den.aspects.secrets = {
    nixos =
      { host, lib, ... }:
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
          # Every user on the host gets its login password from the store.
          secrets = lib.mapAttrs' (
            _: user: lib.nameValuePair "passwords/${user.userName}" { neededForUsers = true; }
          ) host.users;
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
      { home, ... }:
      {
        imports = [ inputs.sops-nix.homeManagerModules.sops ];

        sops =
          let
            homeDirectory = "/home/${home.userName}";
          in
          {
            age.keyFile = "${homeDirectory}/.config/sops/age/keys.txt";
            defaultSopsFile = "${secretsPath}/secrets.yaml";
            validateSopsFiles = true;
            secrets = {
              "keys/ssh/${home.userName}" = {
                path = "${homeDirectory}/.ssh/id_ed25519";
              };
            };
          };
      };
  };
}
