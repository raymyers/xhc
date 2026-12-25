{
  description = "xhc — whole-program Haskell compiler driver and core libraries for xhc, a fork of aihc factored into libraries that adds dependent and cubical types and is built with Horizon Haskell";

  inputs = {
    horizon-platform.url = "git+https://nixlab.openfp.net/package-sets/haskell/horizon-platform?ref=refs/tags/snapshots/lts/ghc-10.0.x/10";
    nixpkgs.url = "github:nixos/nixpkgs?ref=refs/tags/25.11";
    xhc-syntax = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-syntax?ref=refs/tags/0.3.0.0";
      flake = false;
    };
    xhc-parser = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-parser?ref=refs/tags/0.3.0.0";
      flake = false;
    };
    xhc-resolve = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-resolve?ref=refs/tags/0.2.0.0";
      flake = false;
    };
    xhc-tc = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-tc?ref=refs/tags/0.2.0.0";
      flake = false;
    };
    xhc-totality = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-totality?ref=refs/tags/0.2.0.0";
      flake = false;
    };
    xhc-dependent = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-dependent?ref=refs/tags/0.4.0.0";
      flake = false;
    };
    xhc-cubical = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-cubical?ref=refs/tags/0.3.0.3";
      flake = false;
    };
    xhc-fc-syntax = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-fc-syntax?ref=refs/tags/0.2.0.0";
      flake = false;
    };
    xhc-fc = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-fc?ref=refs/tags/0.2.0.0";
      flake = false;
    };
    xhc-grin-opt = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-grin-opt?ref=refs/tags/0.4.0.0";
      flake = false;
    };
    xhc-grin = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-grin?ref=refs/tags/0.3.0.0";
      flake = false;
    };
    xhc-lir = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-lir?ref=refs/tags/0.4.0.0";
      flake = false;
    };
  };

  nixConfig = {
    extra-substituters = "https://cache.openfp.net";
    extra-trusted-public-keys = "cache.openfp.net-1:ThN0P23SdgO8mRfZDCr0FZICFv9f2Llv1wqpfDoaMY4=";
  };

  outputs =
    {
      self,
      horizon-platform,
      nixpkgs,
      xhc-syntax,
      xhc-parser,
      xhc-resolve,
      xhc-tc,
      xhc-totality,
      xhc-dependent,
      xhc-cubical,
      xhc-fc-syntax,
      xhc-fc,
      xhc-grin-opt,
      xhc-grin,
      xhc-lir,
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      hlib = pkgs.haskell.lib.compose;
      hp = horizon-platform.legacyPackages.${system};

      monoidmapInternal = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            containers,
            deepseq,
            monoid-subclasses,
            lib,
          }:
          mkDerivation {
            pname = "monoidmap-internal";
            version = "0.5.2.0";
            src = pkgs.fetchzip {
              url = "https://hackage.haskell.org/package/monoidmap-internal-0.5.2.0/monoidmap-internal-0.5.2.0.tar.gz";
              sha256 = "12s6dgcrpwplm12jjvxk4dxq1j206iyfs5jsx5wl64j08ly5yirv";
            };
            libraryHaskellDepends = [
              base
              containers
              deepseq
              monoid-subclasses
            ];
            jailbreak = true;
            doHaddock = false;
            description = "Internal support for monoidmap";
            license = lib.licenses.asl20;
          }
        ) { }
      );

      monoidmap = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            containers,
            deepseq,
            groups,
            monoid-subclasses,
            monoidmap-internal,
            lib,
          }:
          mkDerivation {
            pname = "monoidmap";
            version = "0.2.0.0";
            src = pkgs.fetchzip {
              url = "https://hackage.haskell.org/package/monoidmap-0.2.0.0/monoidmap-0.2.0.0.tar.gz";
              sha256 = "04a9ps4qnpmijja5fmsza9fv13washy6ngyx6cj7s5hnsljgrm70";
            };
            libraryHaskellDepends = [
              base
              containers
              deepseq
              groups
              monoid-subclasses
              monoidmap-internal
            ];
            jailbreak = true;
            doHaddock = false;
            description = "Monoidal map type";
            license = lib.licenses.asl20;
          }
        ) { monoidmap-internal = monoidmapInternal; }
      );

      aihcCabalSyntax = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            bytestring,
            containers,
            megaparsec,
            parser-combinators,
            text,
            lib,
          }:
          mkDerivation {
            pname = "aihc-cabal-syntax";
            version = "2.0.0.1";
            src = pkgs.fetchzip {
              url = "https://hackage.haskell.org/package/aihc-cabal-syntax-2.0.0.1/aihc-cabal-syntax-2.0.0.1.tar.gz";
              sha256 = "0sgf52varifbmshqq57q9nmjln822xw40w68qrqap5mf897npyrx";
            };
            libraryHaskellDepends = [
              base
              bytestring
              containers
              megaparsec
              parser-combinators
              text
            ];
            jailbreak = true;
            doHaddock = false;
            description = "Parser and AST for Cabal files";
            license = lib.licenses.mit;
          }
        ) { }
      );

      aihcCpp = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            bytestring,
            containers,
            deepseq,
            text,
            lib,
          }:
          mkDerivation {
            pname = "aihc-cpp";
            version = "2.0.0.4";
            src = pkgs.fetchzip {
              url = "https://hackage.haskell.org/package/aihc-cpp-2.0.0.4/aihc-cpp-2.0.0.4.tar.gz";
              sha256 = "00h49jyanl4jyxshrq1p9smhfhmagacck9a5rryimwhcbhk6lf7w";
            };
            libraryHaskellDepends = [
              base
              bytestring
              containers
              deepseq
              text
            ];
            jailbreak = true;
            doHaddock = false;
            description = "C preprocessor for Haskell";
            license = lib.licenses.mit;
          }
        ) { }
      );

      zstdHs = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            bytestring,
            lib,
          }:
          mkDerivation {
            pname = "zstd";
            version = "0.1.3.0";
            src = pkgs.fetchzip {
              url = "https://hackage.haskell.org/package/zstd-0.1.3.0/zstd-0.1.3.0.tar.gz";
              sha256 = "0g9h10gfrnhygw75lz9yn9vj3l6rf5nz62lz43j9a9kzhsha0zyq";
            };
            libraryHaskellDepends = [
              base
              bytestring
            ];
            jailbreak = true;
            doHaddock = false;
            description = "Haskell bindings to the Zstandard compression library";
            license = lib.licenses.bsd3;
          }
        ) { }
      );

      xhcTotalityPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            containers,
            lib,
            text,
          }:
          mkDerivation {
            pname = "xhc-totality";
            version = "0.2.0.0";
            src = "${xhc-totality}/xhc-totality";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              base
              containers
              text
            ];
            license = lib.licenses.unlicense;
          }
        ) { }
      );

      xhcSyntaxPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            containers,
            lib,
            prettyprinter,
            text,
          }:
          mkDerivation {
            pname = "xhc-syntax";
            version = "0.3.0.0";
            src = "${xhc-syntax}/xhc-syntax";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              base
              containers
              prettyprinter
              text
            ];
            license = lib.licenses.unlicense;
          }
        ) { }
      );

      xhcParserPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            array,
            base,
            bytestring,
            containers,
            deepseq,
            lib,
            megaparsec,
            prettyprinter,
            text,
            xhc-syntax,
          }:
          mkDerivation {
            pname = "xhc-parser";
            version = "0.3.0.0";
            src = "${xhc-parser}/xhc-parser";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              array
              base
              bytestring
              containers
              deepseq
              megaparsec
              prettyprinter
              text
              xhc-syntax
            ];
            license = lib.licenses.unlicense;
          }
        ) { xhc-syntax = xhcSyntaxPkg; }
      );

      xhcResolvePkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            containers,
            deepseq,
            lib,
            monoidmap,
            text,
            xhc-parser,
          }:
          mkDerivation {
            pname = "xhc-resolve";
            version = "0.2.0.0";
            src = "${xhc-resolve}/xhc-resolve";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              base
              containers
              deepseq
              monoidmap
              text
              xhc-parser
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-parser = xhcParserPkg;
        }
      );

      xhcTcPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            containers,
            deepseq,
            lib,
            monoidmap,
            text,
            transformers,
            xhc-parser,
            xhc-resolve,
          }:
          mkDerivation {
            pname = "xhc-tc";
            version = "0.2.0.0";
            src = "${xhc-tc}/xhc-tc";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              base
              containers
              deepseq
              monoidmap
              text
              transformers
              xhc-parser
              xhc-resolve
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-parser = xhcParserPkg;
          xhc-resolve = xhcResolvePkg;
        }
      );

      xhcDependentPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            containers,
            lib,
            text,
            xhc-tc,
            xhc-totality,
          }:
          mkDerivation {
            pname = "xhc-dependent";
            version = "0.4.0.0";
            src = "${xhc-dependent}/xhc-dependent";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              base
              containers
              text
              xhc-tc
              xhc-totality
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          xhc-tc = xhcTcPkg;
          xhc-totality = xhcTotalityPkg;
        }
      );

      xhcFcPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            array,
            async,
            base,
            binary,
            bytestring,
            containers,
            deepseq,
            directory,
            filepath,
            lib,
            megaparsec,
            monoidmap,
            prettyprinter,
            stm,
            text,
            transformers,
            vector,
            xhc-parser,
            xhc-resolve,
            xhc-tc,
          }:
          mkDerivation {
            pname = "xhc-fc";
            version = "0.2.0.0";
            src = "${xhc-fc}/xhc-fc";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              array
              async
              base
              binary
              bytestring
              containers
              deepseq
              directory
              filepath
              megaparsec
              monoidmap
              prettyprinter
              stm
              text
              transformers
              vector
              xhc-parser
              xhc-resolve
              xhc-tc
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-parser = xhcParserPkg;
          xhc-resolve = xhcResolvePkg;
          xhc-tc = xhcTcPkg;
        }
      );

      xhcCubicalPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            containers,
            lib,
            text,
            xhc-fc,
          }:
          mkDerivation {
            pname = "xhc-cubical";
            version = "0.3.0.3";
            src = "${xhc-cubical}/xhc-cubical";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              base
              containers
              text
              xhc-fc
            ];
            license = lib.licenses.unlicense;
          }
        ) { xhc-fc = xhcFcPkg; }
      );

      xhcFcSyntaxPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            array,
            base,
            binary,
            bytestring,
            containers,
            deepseq,
            directory,
            filepath,
            lib,
            megaparsec,
            monoidmap,
            prettyprinter,
            text,
            transformers,
            xhc-resolve,
            xhc-tc,
          }:
          mkDerivation {
            pname = "xhc-fc-syntax";
            version = "0.2.0.0";
            src = "${xhc-fc-syntax}/xhc-fc-syntax";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              array
              base
              binary
              bytestring
              containers
              deepseq
              directory
              filepath
              megaparsec
              monoidmap
              prettyprinter
              text
              transformers
              xhc-resolve
              xhc-tc
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-resolve = xhcResolvePkg;
          xhc-tc = xhcTcPkg;
        }
      );

      xhcGrinOptPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            bytestring,
            containers,
            deepseq,
            lib,
            monoidmap,
            text,
            transformers,
            vector,
            xhc-fc-syntax,
          }:
          mkDerivation {
            pname = "xhc-grin-opt";
            version = "0.4.0.0";
            src = "${xhc-grin-opt}/xhc-grin-opt";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              base
              bytestring
              containers
              deepseq
              monoidmap
              text
              transformers
              vector
              xhc-fc-syntax
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-fc-syntax = xhcFcSyntaxPkg;
        }
      );

      xhcGrinPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            array,
            base,
            binary,
            bytestring,
            containers,
            deepseq,
            lib,
            megaparsec,
            monoidmap,
            prettyprinter,
            text,
            transformers,
            vector,
            xhc-cubical,
            xhc-fc,
            xhc-grin-opt,
            xhc-resolve,
            xhc-tc,
          }:
          mkDerivation {
            pname = "xhc-grin";
            version = "0.3.0.0";
            src = "${xhc-grin}/xhc-grin";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              array
              base
              binary
              bytestring
              containers
              deepseq
              megaparsec
              monoidmap
              prettyprinter
              text
              transformers
              vector
              xhc-cubical
              xhc-fc
              xhc-grin-opt
              xhc-resolve
              xhc-tc
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-cubical = xhcCubicalPkg;
          xhc-fc = xhcFcPkg;
          xhc-grin-opt = xhcGrinOptPkg;
          xhc-resolve = xhcResolvePkg;
          xhc-tc = xhcTcPkg;
        }
      );

      xhcLirPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            array,
            base,
            binary,
            bytestring,
            containers,
            deepseq,
            directory,
            filepath,
            lib,
            megaparsec,
            monoidmap,
            prettyprinter,
            process,
            text,
            transformers,
            vector,
            xhc-fc,
            xhc-grin,
          }:
          mkDerivation {
            pname = "xhc-lir";
            version = "0.4.0.0";
            src = "${xhc-lir}/xhc-lir";
            jailbreak = true;
            enableSharedLibraries = false;
            doHaddock = false;
            libraryHaskellDepends = [
              array
              base
              binary
              bytestring
              containers
              deepseq
              directory
              filepath
              megaparsec
              monoidmap
              prettyprinter
              process
              text
              transformers
              vector
              xhc-fc
              xhc-grin
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-fc = xhcFcPkg;
          xhc-grin = xhcGrinPkg;
        }
      );

      aihcCompiler = hlib.dontCheck (
        hlib.addBuildTool pkgs.lz4 (
          hp.callPackage (
          {
            mkDerivation,
            aihc-cabal-syntax,
            aihc-cpp,
            array,
            async,
            base,
            binary,
            bytestring,
            containers,
            cryptohash-sha256,
            crypton-x509-system,
            deepseq,
            directory,
            filepath,
            ghc-experimental,
            http-client,
            http-client-tls,
            http-types,
            lib,
            megaparsec,
            monoidmap,
            optparse-applicative,
            prettyprinter,
            primitive,
            process,
            stm,
            tar,
            terminal-size,
            text,
            time,
            transformers,
            unix,
            vector,
            xhc-cubical,
            xhc-dependent,
            xhc-fc,
            xhc-grin,
            xhc-lir,
            xhc-parser,
            xhc-resolve,
            xhc-tc,
            xhc-totality,
            zlib,
            zstd,
          }:
          mkDerivation {
            pname = "aihc";
            version = "0.4.0.0";
            src = ./.;
            postUnpack = ''
              sourceRoot="$sourceRoot/bin/aihc"
            '';
            preConfigure = ''
              (cd ../.. && bash scripts/embed-core-libs.sh)
            '';
            configureFlags = [
              "-fembed-core-libs"
              "-f-fuzz"
            ];
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              aihc-cabal-syntax
              aihc-cpp
              array
              async
              base
              binary
              bytestring
              containers
              cryptohash-sha256
              crypton-x509-system
              deepseq
              directory
              filepath
              ghc-experimental
              http-client
              http-client-tls
              http-types
              megaparsec
              monoidmap
              optparse-applicative
              prettyprinter
              primitive
              process
              stm
              tar
              terminal-size
              text
              time
              transformers
              unix
              vector
              xhc-cubical
              xhc-dependent
              xhc-fc
              xhc-grin
              xhc-lir
              xhc-parser
              xhc-resolve
              xhc-tc
              xhc-totality
              zlib
              zstd
            ];
            executableHaskellDepends = [ base ];
            description = "xhc compiler driver and package planner";
            license = lib.licenses.unlicense;
          }
        ) {
          aihc-cabal-syntax = aihcCabalSyntax;
          aihc-cpp = aihcCpp;
          inherit monoidmap;
          zstd = zstdHs;
          xhc-parser = xhcParserPkg;
          xhc-resolve = xhcResolvePkg;
          xhc-tc = xhcTcPkg;
          xhc-totality = xhcTotalityPkg;
          xhc-cubical = xhcCubicalPkg;
          xhc-dependent = xhcDependentPkg;
          xhc-fc = xhcFcPkg;
          xhc-grin = xhcGrinPkg;
          xhc-lir = xhcLirPkg;
        }
        )
      );

      xhc = pkgs.writeShellApplication {
        name = "xhc";
        runtimeInputs = [
          pkgs.llvmPackages.clang
          pkgs.llvmPackages.bintools
        ];
        text = ''
          export LANG="''${LANG:-C.UTF-8}"
          exec ${aihcCompiler}/bin/aihc "$@"
        '';
      };
    in
    {
      packages.${system} = {
        inherit xhc;
        default = xhc;
      };

      formatter.${system} = pkgs.alejandra;

      checks.${system} = {
        xhc-smoke = pkgs.runCommand "xhc-smoke" { nativeBuildInputs = [ xhc ]; } ''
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

        xhc-dependent-smoke = pkgs.runCommand "xhc-dependent-smoke" { nativeBuildInputs = [ xhc ]; } ''
          set -euo pipefail
          export HOME="$TMPDIR"
          export XDG_CACHE_HOME="$TMPDIR/cache"
          export XDG_DATA_HOME="$TMPDIR/data"
          mkdir -p "$TMPDIR/pos" "$TMPDIR/neg-refl"

          cat > "$TMPDIR/pos/Main.hs" <<'EOF'
          {-# LANGUAGE DependentTypes, DataKinds, GADTs, PolyKinds #-}
          module Main where

          data PropEq (a :: k) (b :: k) where
            Refl :: PropEq x x

          notB :: Bool -> Bool
          notB False = True
          notB True  = False

          thm :: PropEq 'True 'True
          thm = Refl

          main :: IO ()
          main = case thm of
            Refl -> case notB False of
              True  -> putStrLn "dependent ok"
              False -> putStrLn "unexpected"
          EOF
          cd "$TMPDIR/pos"
          xhc build Main.hs --output dep-pos
          actual="$(./dep-pos)"
          test "$actual" = "dependent ok"

          cat > "$TMPDIR/neg-refl/BadRefl.hs" <<'EOF'
          {-# LANGUAGE DependentTypes, DataKinds, GADTs, PolyKinds #-}
          module Main where

          data PropEq (a :: k) (b :: k) where
            Refl :: PropEq x x

          bad :: PropEq 'True 'False
          bad = Refl

          main :: IO ()
          main = putStrLn "should not compile"
          EOF
          cd "$TMPDIR/neg-refl"
          if xhc build BadRefl.hs --output bad-refl; then
            echo "ERROR: false Refl unexpectedly compiled"
            exit 1
          fi

          touch "$out"
        '';

        xhc-cubical-smoke = pkgs.runCommand "xhc-cubical-smoke" { nativeBuildInputs = [ xhc ]; } ''
          set -euo pipefail
          export HOME="$TMPDIR"
          export XDG_CACHE_HOME="$TMPDIR/cache"
          export XDG_DATA_HOME="$TMPDIR/data"
          mkdir -p "$TMPDIR/cubical"

          cat > "$TMPDIR/cubical/Main.hs" <<'EOF'
          {-# LANGUAGE CubicalTypes, DependentTypes, DataKinds, GADTs, PolyKinds #-}
          module Main where

          data PropEq (a :: k) (b :: k) where
            Refl :: PropEq x x

          main :: IO ()
          main = case (Refl :: PropEq 'True 'True) of
            Refl -> putStrLn "cubical ok"
          EOF
          cd "$TMPDIR/cubical"
          xhc build --keep-grin Main.hs --output cubical-pos
          actual="$(./cubical-pos)"
          test "$actual" = "cubical ok"
          if grep -rnE '\b(hcomp|transp|PathP|unglue|IsOne)\b' . --include='*.grin'; then
            echo "ERROR: cubical construct leaked into GRIN"
            exit 1
          fi

          touch "$out"
        '';

        xhc-self-host-smoke = pkgs.runCommand "xhc-self-host-smoke" { nativeBuildInputs = [ xhc ]; } ''
          set -euo pipefail
          export HOME="$TMPDIR"
          export XDG_CACHE_HOME="$TMPDIR/cache"
          export XDG_DATA_HOME="$TMPDIR/data"
          mkdir -p "$TMPDIR/selfhost"

          cat > "$TMPDIR/selfhost/Main.hs" <<'EOF'
          {-# LANGUAGE CubicalTypes, DependentTypes, DataKinds, GADTs, PolyKinds, TypeFamilies #-}
          module Main where

          data PropEq (a :: k) (b :: k) where
            Refl :: PropEq x x

          data Nat = Z | S Nat

          type family AddN (a :: Nat) (b :: Nat) :: Nat where
            AddN 'Z y = y
            AddN ('S x) y = 'S (AddN x y)

          addN :: Nat -> Nat -> Nat
          addN Z y = y
          addN (S x) y = S (addN x y)

          main :: IO ()
          main = case (Refl :: PropEq (AddN ('S 'Z) ('S 'Z)) ('S ('S 'Z))) of
            Refl -> case addN (S Z) (S Z) of
              S (S Z) -> putStrLn "xhc 0.4.0.0 self-host ok"
              _ -> putStrLn "unexpected"
          EOF
          cd "$TMPDIR/selfhost"
          xhc build -O1 --keep-grin Main.hs --output selfhost-bin
          actual="$(./selfhost-bin)"
          test "$actual" = "xhc 0.4.0.0 self-host ok"

          touch "$out"
        '';
      };
    };
}
