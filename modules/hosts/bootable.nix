{ inputs, ... }:
{
  flake-file.inputs = {
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
  };

  den.aspects.bootable = {
    nixos =
      {
        host,
        lib,
        pkgs,
        ...
      }:
      let
        # Temporary: xone 0.5.8 calls snd_card_free_on_error(), which Linux
        # 7.4 removed. Apply the upstream fix,
        # https://github.com/dlundqvist/xone/pull/236, until a release ships
        # it. Any other xone version means the patch is stale. It extends the
        # kernel package set here, not in hardware.gamepad, as
        # CODING_STANDARDS.md's Packages rule says. extend is lazy, so only
        # hosts that use xone build or check it.
        brokenXoneVersion = "0.5.8";
      in
      {
        imports = [ inputs.chaotic.nixosModules.default ];

        hardware.facter.reportPath = ./. + "/${host.name}/facter.json";

        boot = {
          kernelPackages = pkgs.linuxPackages_cachyos.extend (
            _: super: {
              xone =
                if super.xone.version == brokenXoneVersion then
                  super.xone.overrideAttrs (old: {
                    patches = (old.patches or [ ]) ++ [
                      (pkgs.fetchpatch {
                        url = "https://github.com/dlundqvist/xone/commit/5c25ad899d239549cbcecb2569425faf9d84a5e1.patch";
                        hash = "sha256-7GOOeDZ1pHhiHT5ufAhUtjuQfnA9V9H1z3TSgYUeCIk=";
                      })
                    ];
                  })
                else
                  throw "nixpkgs now has xone ${super.xone.version}: remove the ${brokenXoneVersion} patch in modules/hosts/bootable.nix and its note in modules/aspects/hardware/gamepad.nix";
            }
          );
          loader = {
            efi.canTouchEfiVariables = true;
            systemd-boot.enable = true;
            systemd-boot.configurationLimit = 15; # Maximum number of boot entries
          };
        };

        # Enables DHCP on each ethernet and wireless interface. In case of scripted networking
        # (the default) this is the recommended approach. When using systemd-networkd it's
        # still possible to use this option, but it's recommended to use it in conjunction
        # with explicit per-interface declarations with `networking.interfaces.<interface>.useDHCP`.
        networking.useDHCP = lib.mkDefault true;
        networking.networkmanager.enable = true; # Easiest to use and most distros use this by default.

        # https://www.reddit.com/r/linuxquestions/comments/lmhqkm/zramctl_reports_81mb_used_swapon_reports_900mb/
        zramSwap.enable = true;
      };
  };
}
