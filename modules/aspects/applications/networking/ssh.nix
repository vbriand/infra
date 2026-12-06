{
  den.aspects.applications.networking.ssh = {
    homeManager = {
      programs.ssh = {
        enable = true;
        enableDefaultConfig = false;
        settings."github.com" = {
          IdentitiesOnly = true;
          IdentityFile = [
            "~/.ssh/id_ed25519"
          ];
        };
      };
    };
  };
}
