{
  den.aspects.applications.security.gpg = {
    nixos = {
      programs.gnupg.agent = {
        enable = true;
        enableSSHSupport = true;
        # Keep the passphrase long enough to cover a work session's signed
        # commits: 30 min since last use, 4 h at most (GnuPG's defaults are
        # 10 min and 2 h).
        settings = {
          default-cache-ttl = 1800;
          max-cache-ttl = 14400;
        };
      };
    };
  };
}
