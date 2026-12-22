# valou as a User, and valou on each of their hosts: identity and per-aspect settings.
# Settings paths mirror aspect paths under den.aspects.
# Which facts go where, and which values carry lib.mkDefault: ADR 0001.
{ lib, ... }:
{
  # valou, wherever they log in.
  den.users.valou = {
    identity = {
      displayName = "Valentin Briand";
      email = "678530+vbriand@users.noreply.github.com";
      gpgKey = "2708255FFF876F95";
    };

    settings = {
      # Mazarine work identity, for repositories hosted on its GitLab.
      applications.development.vcs.git.extraIdentities = [
        {
          emailSecret = "emails/mazarine";
          hostSecret = "hosts/mazarine-git";
        }
      ];

      i18n.input-method.typingLayout = "fr-ergol";

      applications.gaming.steamgriddb.apiKeySecret = "keys/api/sgdb";
      applications.gaming.steam.userIdSecret = "ids/steam";

      # Where the Checkout sits in the home, which a host may lay out differently.
      nh.checkout = lib.mkDefault "Projects/infra";

      # The public half of valou's GitHub SSH key, which the Upgrades pushed
      # from hogwarts log in with (ADR 0002).
      applications.networking.ssh.server.authorizedKeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGrQHariGm6P/9zg8Jem28b1NBgmzZ4N8KXc5qiGDySo"
      ];
    };
  };

  # valou on beauxbatons, which declares no secret of theirs, so it needs no
  # age key of valou's (the `beauxbatons-holds-no-user-secret` check keeps it so).
  den.hosts.x86_64-linux.beauxbatons.users.valou = {
    # Their home is built inside the host, so the Upgrade pushed from
    # hogwarts switches it too (ADR 0002).
    classes = [
      "user"
      "homeManager"
    ];

    # beauxbatons has no Checkout: it is too weak to build itself.
    settings.nh.checkout = null;
  };

  # valou on hogwarts.
  den.hosts.x86_64-linux.hogwarts.users.valou = {
    # Only roles the host also has apply (modules/classes.nix).
    roles = [ "gaming" ];

    # valou's GitHub SSH key, set per host: a host that leaves it unset
    # doesn't deploy it, so needs no age key of valou's for it.
    settings.applications.networking.ssh.keySecret = "keys/ssh/valou";

    settings.applications.gaming.gamemode.brightness = {
      games = 100;
      desktop = 40;
    };

    settings.applications.networking.syncthing = {
      keySecret = "keys/syncthing/hogwarts";
      devices.Gringotts.id = "ANJBTRA-BXCRHCH-HDMWTWZ-3F2BRR3-SS7R4TW-KNM3L7F-WTTDOTP-TCASSAG";
      folders."Steam grid" = {
        devices = [ "Gringotts" ];
        id = "cjnuh-vcntm";
        label = "Steam grid images";
        # The Steam aspect links the account's userdata folder here.
        path = "~/.local/state/steam/userdata/config/grid";
      };
    };
  };
}
