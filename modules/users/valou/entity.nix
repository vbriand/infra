# valou's user entity on hogwarts: identity and per-aspect settings.
# Settings paths mirror aspect paths under den.aspects.
{
  den.hosts.x86_64-linux.hogwarts.users.valou = {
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
          condition = "hasconfig:remote.*.url:git@gitlab.mzrn.net:*/**";
        }
      ];

      applications.gaming.steamgriddb.apiKeySecret = "keys/api/sgdb";
    };
  };
}
