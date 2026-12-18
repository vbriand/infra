# Checks each host's btrfs mounts, grouped by device, for two mistakes that
# both fail silently:
#
# - the top level mounted beside subvolumes of the same device, so every
#   subvolume shows up a second time under it;
# - subvolume mounts that disagree on `compress`: btrfs takes it from the
#   first mount of the filesystem, so the others' value is ignored.
#
# A device mounted only whole, with no subvolumes, passes. Devices are
# compared as written: one filesystem named two ways (by-partlabel and
# by-uuid) counts as two devices, so mixing names hides both mistakes.
{ inputs, lib, ... }:
let
  # The last of `options` starting with `prefix`, or null.
  lastOption = prefix: options: lib.findFirst (lib.hasPrefix prefix) null (lib.reverseList options);

  # The subvolume a mount's options select, as a path without a leading `/`;
  # "" for the top level, which is also what no `subvol=` mounts.
  subvolumeOf =
    options:
    let
      subvol = lastOption "subvol=" options;
      subvolid = lastOption "subvolid=" options;
    in
    if subvol != null then
      lib.removePrefix "/" (lib.removePrefix "subvol=" subvol)
    else if subvolid != null && subvolid != "subvolid=5" then
      subvolid
    else
      "";

  # A mount's compression option as written (`compress=zstd`,
  # `compress-force=zstd:3`), or "none" without one.
  compressionOf =
    options:
    let
      option = lastOption "compress" options;
    in
    if option == null then "none" else option;

  # Why the btrfs mounts of one device are wrong, one sentence per problem.
  deviceProblems =
    device: mounts:
    let
      isTopLevel = mount: subvolumeOf mount.options == "";
      topLevel = lib.filter isTopLevel mounts;
      subvolumes = lib.filter (mount: !isTopLevel mount) mounts;
      mountPointsOf = mounts: lib.concatMapStringsSep ", " (mount: mount.mountPoint) mounts;
      byCompression = lib.groupBy (mount: compressionOf mount.options) subvolumes;
    in
    lib.optional (topLevel != [ ] && subvolumes != [ ])
      "${device}: its btrfs top level is mounted at ${mountPointsOf topLevel}, beside its subvolumes at ${mountPointsOf subvolumes}, so they show up twice."
    ++
      lib.optional (lib.length (lib.attrNames byCompression) > 1)
        "${device}: its subvolumes disagree on compression (${
          lib.concatStringsSep "; " (
            lib.mapAttrsToList (compression: mounts: "${compression} at ${mountPointsOf mounts}") byCompression
          )
        }), and btrfs applies only the first mount's.";

  # Why a host's `fileSystems` mount btrfs wrongly, one sentence per problem;
  # empty when they are right.
  btrfsMountProblems =
    fileSystems:
    let
      mounts = lib.filter (fs: fs.fsType == "btrfs") (lib.attrValues fileSystems);
      deviceOf =
        fs: if fs.device or null != null then fs.device else "label=${toString (fs.label or "")}";
    in
    lib.concatLists (lib.mapAttrsToList deviceProblems (lib.groupBy deviceOf mounts));
in
{
  _module.args.btrfsMountProblems = btrfsMountProblems;

  perSystem =
    { pkgs, system, ... }:
    let
      hosts = lib.filterAttrs (_: nixos: nixos.pkgs.stdenv.hostPlatform.system == system) (
        inputs.self.nixosConfigurations or { }
      );
      problems = lib.filterAttrs (_: hostProblems: hostProblems != [ ]) (
        lib.mapAttrs (_: nixos: btrfsMountProblems nixos.config.fileSystems) hosts
      );
      report = lib.concatStrings (
        lib.mapAttrsToList (
          name: hostProblems:
          "${name}'s btrfs mounts are wrong:\n"
          + lib.concatMapStrings (problem: "  ${problem}\n") hostProblems
        ) problems
      );
    in
    {
      checks.btrfs-mounts = pkgs.runCommand "btrfs-mounts" { passthru = { inherit problems; }; } (
        if problems == { } then
          "touch $out"
        else
          ''
            cat >&2 <<'EOF'
            ${report}EOF
            exit 1
          ''
      );
    };
}
