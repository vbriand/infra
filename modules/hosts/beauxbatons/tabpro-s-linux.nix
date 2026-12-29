# maxfridbe's Linux support for the TabPro S, beauxbatons' model, which the
# brightness and speaker services run scripts from and the light sensor's kernel
# module is built from. Those talk straight to the hardware: review the diff of
# all three before moving the pin.
{
  _module.args.tabproSLinux =
    pkgs:
    pkgs.fetchFromGitHub {
      owner = "maxfridbe";
      repo = "galaxy-tabpro-s-linux";
      rev = "1a834211266b7265fca99412caec7927be576118";
      hash = "sha256-1YO5A9M/PbBrMFff3YkwzvqBjqVjq1iSzO9Zs1QVzSo=";
    };
}
