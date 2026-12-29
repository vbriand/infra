# The driver for beauxbatons' light sensor, a ROHM BH1730 that no driver in the
# kernel supports (#136). udev loads it from the sensor's ACPI ID, TOBH1733.
# iio-sensor-proxy, from hardware.tablet, then reports the light to the desktop,
# and Plasma offers automatic brightness. Turn that on in its display settings:
# KWin keeps the switch and its learned curve in a file it rewrites itself, and
# plasma-manager has no option for either. Then set the slider once in a dim room
# and once, higher, in a bright one: after a single setting, KWin keeps that same
# level in any light.
{ tabproSLinux, ... }:
{
  den.aspects.beauxbatons.nixos =
    { config, pkgs, ... }:
    let
      inherit (config.boot.kernelPackages) kernel kernelModuleMakeFlags;
      src = tabproSLinux pkgs;
    in
    {
      boot.extraModulePackages = [
        (kernel.stdenv.mkDerivation {
          pname = "bh1730";
          version = "${kernel.version}-${builtins.substring 0 7 src.rev}";
          inherit src;

          nativeBuildInputs = kernel.moduleBuildDependencies;
          makeFlags = kernelModuleMakeFlags ++ [
            "-C"
            "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
            "M=$(PWD)/sensors/kernel/bh1730"
          ];
          enableParallelBuilding = true;
          buildFlags = [ "modules" ];
          installFlags = [ "INSTALL_MOD_PATH=${placeholder "out"}" ];
          installTargets = [ "modules_install" ];
        })
      ];
    };
}
