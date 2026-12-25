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
    mkEditorGrammars = import ./scripts/nix/editor-grammars.nix;
    mkLirExtension = import ./scripts/nix/vscode-lir.nix;
    mkPackages = import ./scripts/nix/packages.nix {
      inherit mkEditorGrammars mkLirExtension;
    };
    mkApps = import ./scripts/nix/apps.nix {
      inherit (core) projectHsPackages;
      inherit mkWasiSysroot mkAihcRelease mkAihcCompiler;
    };
    mkChecks = import ./scripts/nix/checks.nix {
      inherit sources mkWasiSysroot mkEditorGrammars mkLirExtension mkAihcRelease mkAihcCompiler;
    };
    # aihc-release.nix is the one place that gives the version of the
    # released aihc. The other Nix files get the release from here. CI keys
    # its aihc build cache on the hash of that file, so change the file only
    # for a new release.
    mkAihcRelease = import ./scripts/nix/aihc-release.nix;
    # The release executable exists only for some systems.
    aihcReleaseFor = pkgs: let
      release = mkAihcRelease pkgs;
    in
      pkgs.lib.optionalAttrs (release != null) {aihc-release = release;};
    # The aihc and aihc-dev of this repository, built by the released aihc.
    # It is null on a system without a release.
    mkAihcCompiler = pkgs:
      import ./scripts/nix/aihc-compiler.nix {
        inherit pkgs;
        aihc = mkAihcRelease pkgs;
        wasmSysroot = mkWasiSysroot pkgs;
        planSource = sources.projectPlanSrc pkgs;
        packageSource = directories: sources.projectTestSrc directories pkgs;
      };
    # happy, built by the released aihc. It exists only on a system with a
    # release.
    aihcHappyFor = pkgs: let
      release = mkAihcRelease pkgs;
    in
      pkgs.lib.optionalAttrs (release != null) {
        happy = import ./scripts/nix/aihc-happy.nix {
          inherit pkgs;
          aihc = release;
        };
      };
    aihcCompilerFor = pkgs: let
      compiler = mkAihcCompiler pkgs;
    in
      pkgs.lib.optionalAttrs (compiler != null) compiler;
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
    mkDevShells = import ./scripts/nix/dev-shells.nix {
      inherit mkWasiSysroot mkEditorGrammars mkAihcRelease;
    };
  in {
    packages = core.forAllSystems (pkgs: aihcReleaseFor pkgs // aihcCompilerFor pkgs // xhcFor pkgs // aihcHappyFor pkgs);

    formatter = core.forAllSystems (pkgs: pkgs.alejandra);

    apps = core.forAllSystems mkApps;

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

    legacyPackages = core.forAllSystems (pkgs: {
      upstreamChecks = (mkChecks pkgs).checks // aihcReleaseFor pkgs;
      upstreamPackages = mkPackages pkgs // (mkChecks pkgs).packages;
    });

    devShells = core.forAllSystems mkDevShells;
  };
}
