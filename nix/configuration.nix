_local: {
  horizon.systems.supported.enable = true;
  horizon.systems.supported.targets = [
    "aarch64-linux"
    "x86_64-linux"
  ];
  horizon.formatting.enable = true;
  horizon.formatting.excludes = [
    "xhc/**/*.hs"
  ];
}
