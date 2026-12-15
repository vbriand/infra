{
  # Tried next to VS Code: its settings and extensions follow vscode.nix's
  # where Zed has an equivalent, with all of VS Code's profiles in one setup.
  den.aspects.applications.development.editors.zed = {
    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        programs.zed-editor = {
          enable = true;
          extensions = [
            "codebook"
            "comment"
            "env"
            "import-cost-lsp"
            "latex"
            "markdownlint"
            "material-icon-theme"
            "nix"
          ];
          # Language servers Zed would download as prebuilt binaries, which
          # don't run on NixOS. Servers fetched from npm run on the Node
          # nixpkgs puts on Zed's PATH.
          extraPackages = with pkgs; [
            codebook
            nixd
            nixfmt
            texlab
          ];
          # Zed still writes settings.json from its UI; these keys win at
          # each Upgrade.
          userSettings = {
            base_keymap = "Emacs";
            format_on_save = "on";
            git.inline_blame.enabled = true;
            icon_theme = "Material Icon Theme";
            languages.Nix.language_servers = [
              "nixd"
              "!nil"
              "..."
            ];
            telemetry = {
              diagnostics = false;
              metrics = false;
            };
            theme = "Ayu Dark";
          };
        };

        # codebook reads its dictionaries only from this file, which it also
        # writes words to, so merge them in instead of linking it.
        home.activation.codebookDictionaries = lib.hm.dag.entryAfter [ "linkGeneration" ] (
          lib.hm.generators.mkImpureConfigMerger {
            inherit pkgs;
            format = "toml";
            empty = "{}";
            jqOperation = "$dynamic * $static";
            path = "${config.xdg.configHome}/codebook/codebook.toml";
            staticSettings = (pkgs.formats.toml { }).generate "codebook.toml" {
              dictionaries = [
                "en_us"
                "fr"
              ];
            };
          }
        );
      };
  };
}
