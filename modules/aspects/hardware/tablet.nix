# What a tablet needs under any desktop. The on-screen keyboard and tablet
# mode belong to the desktop's aspect.
{
  den.aspects.hardware.tablet = {
    nixos = {
      # iio-sensor-proxy, which the desktop reads to rotate the screen.
      hardware.sensor.iio.enable = true;
      # Touch and pen input.
      services.libinput.enable = true;
    };
  };
}
