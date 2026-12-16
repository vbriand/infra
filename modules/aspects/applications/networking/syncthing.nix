{ den, lib, ... }:
{
  den.aspects.applications.networking.syncthing = {
    includes = [ den.aspects.secrets ];

    settings = {
      keySecret = lib.mkOption {
        description = ''
          sops key name of the secret holding the device key, or null to
          let Syncthing generate its own.
        '';
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "keys/syncthing/my-host";
      };
      devices = lib.mkOption {
        description = "Syncthing devices, passed through to `services.syncthing.settings.devices`.";
        type = lib.types.attrsOf lib.types.anything;
        default = { };
      };
      folders = lib.mkOption {
        description = "Syncthing folders, passed through to `services.syncthing.settings.folders`.";
        type = lib.types.attrsOf lib.types.anything;
        default = { };
      };
    };

    nixos = {
      networking.firewall.allowedTCPPorts = [
        22000
      ];
      networking.firewall.allowedUDPPorts = [
        22000
      ];
    };

    # Also reached from a host's includes, so the user comes from `home`:
    # a `user` argument isn't bound there and would skip this module.
    homeManager =
      { config, home, ... }:
      let
        inherit (home.user.settings.applications.networking.syncthing) keySecret devices folders;
      in
      {
        services.syncthing = {
          enable = true;
          key = lib.mkIf (keySecret != null) config.sops.secrets.${keySecret}.path;
          cert = lib.mkIf (keySecret != null) "./cert.pem";
          tray.enable = true;
          settings = {
            inherit devices folders;
            options = {
              # Disable global discovery to prevent making the IP address public
              # https://docs.syncthing.net/users/faq.html#should-i-keep-my-device-ids-secret
              globalAnnounceEnabled = false;
              relaysEnabled = false;
              urAccepted = -1; # Refuse to submit anonymous usage data
            };
          };
          overrideDevices = true;
          overrideFolders = true;
        };

        sops = lib.mkIf (keySecret != null) {
          # No output path needed as services.syncthing.key will copy the file itself
          secrets.${keySecret} = { };
        };
      };
  };
}
