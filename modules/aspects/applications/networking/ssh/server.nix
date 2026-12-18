# sshd, for a host meant to accept logins (#51). Only keys log in: each User
# of the host is authorized with the public keys set on them.
{ den, lib, ... }:
{
  den.aspects.applications.networking.ssh.server = {
    # The host key: `secrets` pins the ed25519 one sops decrypts with, and
    # setting `hostKeys` here too would add NixOS' RSA key beside it.
    includes = [ den.aspects.secrets ];

    settings.authorizedKeys = lib.mkOption {
      description = ''
        The User's SSH public keys, one OpenSSH public key line each, allowed
        to log in as them on any host running the SSH server. A public key is
        not secret, so it is set as is (docs/adr/0001).
      '';
      default = [ ];
      type = lib.types.listOf (
        lib.types.strMatching "(ssh|ecdsa|sk-ssh|sk-ecdsa)-[A-Za-z0-9@.-]+ [A-Za-z0-9+/]+={0,2}( [^\n]*)?"
      );
      example = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl alice@laptop"
      ];
    };

    # Hosts include this aspect, so users' facts are read over `host.users`
    # (docs/den-gotchas.md).
    nixos =
      { host, ... }:
      {
        services.openssh = {
          enable = true;
          # Port 22 on every interface.
          openFirewall = true;
          # Only the keys set on the User, never one written to their home.
          authorizedKeysInHomedir = false;
          settings = {
            PasswordAuthentication = false;
            KbdInteractiveAuthentication = false;
          };
        };

        users.users = lib.mapAttrs' (
          _: user:
          let
            inherit (user.settings.applications.networking.ssh.server) authorizedKeys;
          in
          lib.nameValuePair user.userName { openssh.authorizedKeys.keys = authorizedKeys; }
        ) host.users;
      };
  };
}
