{ den, lib, ... }:
{
  den.aspects.applications.development.vcs.git = {
    includes = [ den.aspects.secrets ];

    settings.extraIdentities = lib.mkOption {
      description = ''
        Identities used instead of the user's own in repositories whose SSH
        remote is on a given git host. The email and the host are both read
        from sops secrets, so neither appears in the Nix store.
      '';
      default = [ ];
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            emailSecret = lib.mkOption {
              description = "sops key name of the secret holding the email.";
              type = lib.types.str;
              example = "emails/work";
            };
            hostSecret = lib.mkOption {
              description = ''
                sops key name of the secret holding the git host, e.g.
                `gitlab.example.com`. The identity applies to repositories
                with a remote `git@<host>:…`.
              '';
              type = lib.types.str;
              example = "hosts/work-git";
            };
          };
        }
      );
    };

    # Reached from a host's includes, so the user comes from `home`: a
    # `user` argument isn't bound there and would skip this module.
    homeManager =
      { config, home, ... }:
      let
        inherit (home.user) identity;
        inherit (home.user.settings.applications.development.vcs.git) extraIdentities;
        # "emails/work" renders to the sops template "git-work" (the identity)
        # and "git-work-include" (the includeIf selecting it, kept out of the
        # store since its condition names the host).
        templateName = extra: "git-${baseNameOf extra.emailSecret}";
        includeTemplateName = extra: "${templateName extra}-include";
        templateNames = map templateName extraIdentities;
      in
      {
        assertions = [
          {
            assertion = lib.allUnique templateNames;
            message = ''
              git: extraIdentities' emailSecret names must end in distinct
              segments, as each names a sops template "git-<last segment>".
              Got: ${lib.concatMapStringsSep ", " (extra: extra.emailSecret) extraIdentities}
            '';
          }
        ];

        programs.git = {
          enable = true;
          signing = lib.mkIf (identity.gpgKey != null) {
            key = identity.gpgKey;
            signByDefault = true;
          };
          settings = {
            user = {
              name = lib.mkIf (identity.displayName != null) identity.displayName;
              email = lib.mkIf (identity.email != null) identity.email;
            };
            alias = {
              # https://discourse.nixos.org/t/how-to-avoid-new-line-in-nix-variable/49241/4
              # Remove local branches that have been merged to the main branch
              bclean = "!f() { git branch --merged \${1 - main} | grep -v \" \${1 - main}$\" | xargs -r git branch -d; }; f";
              br = "branch";
              ci = "commit";
              co = "checkout";
              st = "status";
              # Stash only untracked files
              su = "!f() { git stash; git stash -u; git stash pop stash@{1}; }; f";
              # Stash changes not staged for commit and untracked files
              snsu = "!f() { git stash push --staged; git stash -u; git stash pop stash@{1}; }; f";
              # Stash changes not staged for commit
              sns = "!f() { git stash push --staged; git stash; git stash pop stash@{1}; }; f";
              sw = "switch";
              wta = "worktree add";
              wtl = "worktree list";
              # Remove a worktree and its branch
              wtr = "!f() { BRANCH=$(git -C \"$1\" branch --show-current 2>/dev/null); git worktree remove \"$1\" && git branch -d \"$BRANCH\"; }; f";
            };
            core = {
              editor = "emacs";
            };
            init.defaultBranch = "main";
            pull.rebase = true;
            push.autoSetupRemote = true; # https://stackoverflow.com/a/17096880/10927329
            rebase.autoSquash = true;
            rebase.autoStash = true;
          };
          # https://discourse.nixos.org/t/home-manager-what-is-the-best-way-to-use-a-long-global-gitignore-file/24986
          ignores = import ./_gitignore_global.nix;
          # Included files may hold their own includeIf, so the condition
          # lives in the rendered secret file and the store only sees its path.
          includes = map (extra: {
            path = config.sops.templates.${includeTemplateName extra}.path;
          }) extraIdentities;
        };

        sops = lib.mkIf (extraIdentities != [ ]) {
          secrets = lib.genAttrs (lib.concatMap (extra: [
            extra.emailSecret
            extra.hostSecret
          ]) extraIdentities) (_: { });
          templates = lib.listToAttrs (
            lib.concatMap (extra: [
              {
                name = templateName extra;
                value.content = ''
                  [user]
                    email = ${config.sops.placeholder.${extra.emailSecret}}
                '';
              }
              {
                name = includeTemplateName extra;
                value.content = ''
                  [includeIf "hasconfig:remote.*.url:git@${config.sops.placeholder.${extra.hostSecret}}:*/**"]
                    path = ${config.sops.templates.${templateName extra}.path}
                '';
              }
            ]) extraIdentities
          );
        };
      };
  };
}
