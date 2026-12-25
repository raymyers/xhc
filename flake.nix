{
  description = "xhc - eXtended Haskell Compiler (full-tree fork of aihc)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  nixConfig = {
    extra-substituters = "https://cache.openfp.net";
    extra-trusted-public-keys = "cache.openfp.net-1:ThN0P23SdgO8mRfZDCr0FZICFv9f2Llv1wqpfDoaMY4=";
  };

  outputs = {
    self,
    nixpkgs,
  }: let
    root = ./.;
    core = import ./scripts/nix/core.nix {inherit nixpkgs;};
    sources = import ./scripts/nix/sources.nix {inherit root;};
    mkWasiSysroot = import ./scripts/nix/wasi-sysroot.nix;
    # aihc-release.nix is the one place that gives the version of the
    # released aihc. The other Nix files get the release from here.
    mkAihcRelease = import ./scripts/nix/aihc-release.nix;
    # The aihc of this repository, built by the released aihc.
    # It is null on a system without a release.
    mkAihcCompiler = pkgs:
      import ./scripts/nix/aihc-compiler.nix {
        inherit pkgs;
        aihc = mkAihcRelease pkgs;
        wasmSysroot = mkWasiSysroot pkgs;
        planSource = sources.projectPlanSrc pkgs;
        packageSource = directories: sources.projectTestSrc directories pkgs;
      };
    xhcFor = pkgs: let
      compiler = mkAihcCompiler pkgs;
      coreLibsSource = sources.coreLibrariesSrc pkgs;
    in
      pkgs.lib.optionalAttrs (compiler != null) (let
        xhc = pkgs.writeShellApplication {
          name = "xhc";
          runtimeInputs = [
            pkgs.llvmPackages.clang
            pkgs.llvmPackages.bintools
          ];
          text = ''
            export AIHC_CORE_LIBS_ROOT="''${AIHC_CORE_LIBS_ROOT:-${coreLibsSource}}"
            exec ${compiler.aihc}/bin/aihc "$@"
          '';
        };
      in {
        inherit xhc;
        default = xhc;
      });
  in {
    packages = core.forAllSystems xhcFor;

    formatter = core.forAllSystems (pkgs: pkgs.alejandra);

    checks = core.forAllSystems (pkgs: let
      xhcPkg = (xhcFor pkgs).xhc or null;
    in
      pkgs.lib.optionalAttrs (xhcPkg != null) {
        xhc-smoke = pkgs.runCommand "xhc-smoke" {
          nativeBuildInputs = [xhcPkg];
        } ''
          set -euo pipefail
          export HOME="$TMPDIR"
          export XDG_CACHE_HOME="$TMPDIR/cache"
          export XDG_DATA_HOME="$TMPDIR/data"
          mkdir -p "$TMPDIR/src"
          cat > "$TMPDIR/src/Main.hs" <<'EOF'
          module Main where

          main :: IO ()
          main = putStrLn "hello from xhc"
          EOF
          cd "$TMPDIR/src"
          xhc build Main.hs --output hello
          actual="$(./hello)"
          test "$actual" = "hello from xhc"
          touch "$out"
        '';
      });
  };
}
