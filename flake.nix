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
    xhc-tc-types = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-tc-types?ref=refs/tags/0.2.2.0";
      flake = false;
    };
    xhc-tc-solve = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-tc-solve?ref=refs/tags/0.2.1.0";
      flake = false;
    };
    xhc-tc-deriving = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-tc-deriving?ref=refs/tags/0.2.0.0";
      flake = false;
    };
    xhc-tc = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-tc?ref=refs/tags/0.2.3.0";
      flake = false;
    };
    xhc-totality = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-totality?ref=refs/tags/0.2.0.0";
      flake = false;
    };
    xhc-dependent = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-dependent?ref=refs/heads/master";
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
    xhc-fc-desugar = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-fc-desugar?ref=refs/tags/0.2.1.0";
      flake = false;
    };
    xhc-fc-opt = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-fc-opt?ref=refs/tags/0.2.0.0";
      flake = false;
    };
    xhc-fc = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-fc?ref=refs/heads/master";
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
      url = "git+https://nixlab.openfp.net/xhc/xhc-lir?ref=refs/tags/0.4.1.0";
      flake = false;
    };
    xhc-native = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-native?ref=refs/tags/0.2.1.0";
      flake = false;
    };
    xhc-backend-llvm = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-backend-llvm?ref=refs/tags/0.2.1.0";
      flake = false;
    };
    xhc-backend-arm64 = {
      url = "git+https://nixlab.openfp.net/xhc/xhc-backend-arm64?ref=refs/tags/0.2.1.0";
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
      xhc-tc-types,
      xhc-tc-solve,
      xhc-tc-deriving,
      xhc-tc,
      xhc-totality,
      xhc-dependent,
      xhc-cubical,
      xhc-fc-syntax,
      xhc-fc-desugar,
      xhc-fc-opt,
      xhc-fc,
      xhc-grin-opt,
      xhc-grin,
      xhc-lir,
      xhc-native,
      xhc-backend-llvm,
      xhc-backend-arm64,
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

      xhcTcTypesPkg = hlib.dontCheck (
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
            pname = "xhc-tc-types";
            version = "0.2.1.0";
            src = "${xhc-tc-types}/xhc-tc-types";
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

      xhcTcSolvePkg = hlib.dontCheck (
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
            xhc-tc-types,
          }:
          mkDerivation {
            pname = "xhc-tc-solve";
            version = "0.2.1.0";
            src = "${xhc-tc-solve}/xhc-tc-solve";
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
              xhc-tc-types
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-tc-types = xhcTcTypesPkg;
        }
      );

      xhcTcDerivingPkg = hlib.dontCheck (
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
            xhc-tc-solve,
            xhc-tc-types,
          }:
          mkDerivation {
            pname = "xhc-tc-deriving";
            version = "0.2.0.0";
            src = "${xhc-tc-deriving}/xhc-tc-deriving";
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
              xhc-tc-solve
              xhc-tc-types
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-tc-types = xhcTcTypesPkg;
          xhc-tc-solve = xhcTcSolvePkg;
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
            xhc-tc-deriving,
            xhc-tc-solve,
            xhc-tc-types,
          }:
          mkDerivation {
            pname = "xhc-tc";
            version = "0.2.1.0";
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
              xhc-tc-deriving
              xhc-tc-solve
              xhc-tc-types
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-parser = xhcParserPkg;
          xhc-resolve = xhcResolvePkg;
          xhc-tc-types = xhcTcTypesPkg;
          xhc-tc-solve = xhcTcSolvePkg;
          xhc-tc-deriving = xhcTcDerivingPkg;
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
            version = "0.4.2.0";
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

      xhcFcDesugarPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            bytestring,
            containers,
            lib,
            text,
            transformers,
            xhc-fc-syntax,
            xhc-parser,
            xhc-resolve,
            xhc-tc,
          }:
          mkDerivation {
            pname = "xhc-fc-desugar";
            version = "0.2.1.0";
            src = "${xhc-fc-desugar}/xhc-fc-desugar";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              base
              bytestring
              containers
              text
              transformers
              xhc-fc-syntax
              xhc-parser
              xhc-resolve
              xhc-tc
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          xhc-fc-syntax = xhcFcSyntaxPkg;
          xhc-parser = xhcParserPkg;
          xhc-resolve = xhcResolvePkg;
          xhc-tc = xhcTcPkg;
        }
      );

      xhcFcOptPkg = hlib.dontCheck (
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
            xhc-fc-syntax,
            xhc-resolve,
            xhc-tc,
          }:
          mkDerivation {
            pname = "xhc-fc-opt";
            version = "0.2.0.0";
            src = "${xhc-fc-opt}/xhc-fc-opt";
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
              xhc-fc-syntax
              xhc-resolve
              xhc-tc
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-fc-syntax = xhcFcSyntaxPkg;
          xhc-resolve = xhcResolvePkg;
          xhc-tc = xhcTcPkg;
        }
      );

      xhcFcPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            lib,
            xhc-fc-desugar,
            xhc-fc-opt,
            xhc-fc-syntax,
          }:
          mkDerivation {
            pname = "xhc-fc";
            version = "0.2.0.0";
            src = "${xhc-fc}/xhc-fc";
            enableSharedLibraries = false;
            doHaddock = false;
            jailbreak = true;
            libraryHaskellDepends = [
              base
              xhc-fc-desugar
              xhc-fc-opt
              xhc-fc-syntax
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          xhc-fc-syntax = xhcFcSyntaxPkg;
          xhc-fc-desugar = xhcFcDesugarPkg;
          xhc-fc-opt = xhcFcOptPkg;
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
            version = "0.4.1.0";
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

      xhcNativePkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            array,
            base,
            binary,
            bytestring,
            containers,
            directory,
            filepath,
            lib,
            monoidmap,
            primitive,
            text,
            transformers,
            vector,
            xhc-lir,
          }:
          mkDerivation {
            pname = "xhc-native";
            version = "0.2.1.0";
            src = "${xhc-native}/xhc-native";
            jailbreak = true;
            enableSharedLibraries = false;
            doHaddock = false;
            libraryHaskellDepends = [
              array
              base
              binary
              bytestring
              containers
              directory
              filepath
              monoidmap
              primitive
              text
              transformers
              vector
              xhc-lir
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-lir = xhcLirPkg;
        }
      );

      xhcBackendLlvmPkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            bytestring,
            containers,
            lib,
            monoidmap,
            text,
            transformers,
            xhc-lir,
          }:
          mkDerivation {
            pname = "xhc-backend-llvm";
            version = "0.2.1.0";
            src = "${xhc-backend-llvm}/xhc-backend-llvm";
            jailbreak = true;
            enableSharedLibraries = false;
            doHaddock = false;
            libraryHaskellDepends = [
              base
              bytestring
              containers
              monoidmap
              text
              transformers
              xhc-lir
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-lir = xhcLirPkg;
        }
      );

      xhcBackendArm64Pkg = hlib.dontCheck (
        hp.callPackage (
          {
            mkDerivation,
            base,
            bytestring,
            containers,
            lib,
            monoidmap,
            text,
            transformers,
            xhc-lir,
            xhc-native,
          }:
          mkDerivation {
            pname = "xhc-backend-arm64";
            version = "0.2.1.0";
            src = "${xhc-backend-arm64}/xhc-backend-arm64";
            jailbreak = true;
            enableSharedLibraries = false;
            doHaddock = false;
            libraryHaskellDepends = [
              base
              bytestring
              containers
              monoidmap
              text
              transformers
              xhc-lir
              xhc-native
            ];
            license = lib.licenses.unlicense;
          }
        ) {
          inherit monoidmap;
          xhc-lir = xhcLirPkg;
          xhc-native = xhcNativePkg;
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
            xhc-native,
            xhc-backend-llvm,
            xhc-backend-arm64,
            xhc-parser,
            xhc-resolve,
            xhc-tc,
            xhc-totality,
            zlib,
            zstd,
          }:
          mkDerivation {
            pname = "aihc";
            version = "0.4.1.0";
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
            enableLibraryProfiling = false;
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
              xhc-native
              xhc-backend-llvm
              xhc-backend-arm64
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
          xhc-native = xhcNativePkg;
          xhc-backend-llvm = xhcBackendLlvmPkg;
          xhc-backend-arm64 = xhcBackendArm64Pkg;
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

        xhc-nixlab-dependent-smoke = pkgs.runCommand "xhc-nixlab-dependent-smoke" { nativeBuildInputs = [ xhc ]; } ''
          set -euo pipefail
          export HOME="$TMPDIR"
          export XDG_CACHE_HOME="$TMPDIR/cache"
          export XDG_DATA_HOME="$TMPDIR/data"
          mkdir -p "$TMPDIR/nixlab-dep"

          cat > "$TMPDIR/nixlab-dep/Main.hs" <<'EOF'
          {-# LANGUAGE DataKinds, DependentTypes, EmptyCase, GADTs, LambdaCase, NoTypeFamilies, PolyKinds, StandaloneKindSignatures #-}
          module Main where

          import Data.Kind (Type)

          data (a :: k) :~: (b :: k) where
            Refl :: a :~: a
          infix 4 :~:

          data Role = Guest | Reporter | Developer | Maintainer | Owner

          roleCanRead :: Role -> Bool
          roleCanRead Guest = True
          roleCanRead Reporter = True
          roleCanRead Developer = True
          roleCanRead Maintainer = True
          roleCanRead Owner = True

          roleCanWrite :: Role -> Bool
          roleCanWrite Guest = False
          roleCanWrite Reporter = False
          roleCanWrite Developer = True
          roleCanWrite Maintainer = True
          roleCanWrite Owner = True

          roleCanAdmin :: Role -> Bool
          roleCanAdmin Guest = False
          roleCanAdmin Reporter = False
          roleCanAdmin Developer = False
          roleCanAdmin Maintainer = True
          roleCanAdmin Owner = True

          adminRoleCanAlwaysWrite ::
            foreach (r :: Role) ->
            roleCanAdmin r :~: 'True ->
            roleCanWrite r :~: 'True
          adminRoleCanAlwaysWrite Guest eq = case eq of {}
          adminRoleCanAlwaysWrite Reporter eq = case eq of {}
          adminRoleCanAlwaysWrite Developer eq = case eq of {}
          adminRoleCanAlwaysWrite Maintainer Refl = Refl
          adminRoleCanAlwaysWrite Owner Refl = Refl

          data PlanPhase = PlanQueued | PlanClaimed | PlanDone
          data StopSignal = NoStop | StopRunner

          pairSnd :: (a, b) -> b
          pairSnd (_, b) = b

          cancelPlanTransition :: PlanPhase -> (PlanPhase, StopSignal)
          cancelPlanTransition PlanQueued = (PlanDone, NoStop)
          cancelPlanTransition PlanClaimed = (PlanDone, StopRunner)
          cancelPlanTransition PlanDone = (PlanDone, NoStop)

          acknowledgeCancel :: StopSignal -> StopSignal
          acknowledgeCancel NoStop = NoStop
          acknowledgeCancel StopRunner = NoStop

          propCancelQueued :: cancelPlanTransition 'PlanQueued :~: '( 'PlanDone, 'NoStop)
          propCancelQueued = Refl

          propAckCancel :: acknowledgeCancel (pairSnd (cancelPlanTransition 'PlanClaimed)) :~: 'NoStop
          propAckCancel = Refl

          main :: IO ()
          main = case (adminRoleCanAlwaysWrite Owner Refl, propCancelQueued, propAckCancel) of
            (Refl, Refl, Refl) -> putStrLn "nixlab dependent ok"
          EOF
          cd "$TMPDIR/nixlab-dep"
          xhc build Main.hs --output nixlab-dep-bin
          actual="$(./nixlab-dep-bin)"
          test "$actual" = "nixlab dependent ok"

          touch "$out"
        '';

        xhc-android-arm64-smoke = pkgs.runCommand "xhc-android-arm64-smoke" { nativeBuildInputs = [ xhc pkgs.llvmPackages.clang-unwrapped pkgs.llvmPackages.bintools pkgs.zip ]; } ''
          set -euo pipefail
          export HOME="$TMPDIR"
          export XDG_CACHE_HOME="$TMPDIR/cache"
          export XDG_DATA_HOME="$TMPDIR/data"
          mkdir -p "$TMPDIR/android-sysroot/usr/include/android" "$TMPDIR/android-smoke/lib/arm64-v8a"
          cp -rs "${pkgs.pkgsCross.aarch64-multiplatform.stdenv.cc.libc.dev}/include/." "$TMPDIR/android-sysroot/usr/include/"
          chmod -R u+w "$TMPDIR/android-sysroot/usr/include"
          cat > "$TMPDIR/android-sysroot/usr/include/android/log.h" <<'EOF'
          #pragma once
          typedef enum android_LogPriority { ANDROID_LOG_INFO = 4, ANDROID_LOG_ERROR = 6, ANDROID_LOG_FATAL = 7 } android_LogPriority;
          int __android_log_print(int prio, const char *tag, const char *fmt, ...);
          EOF
          export AIHC_ANDROID_CLANG="${pkgs.llvmPackages.clang-unwrapped}/bin/clang"
          export AIHC_ANDROID_SYSROOT="$TMPDIR/android-sysroot"

          cat > "$TMPDIR/android-smoke/Main.hs" <<'EOF'
          module Main where

          foreign export ccall "Java_net_openfp_xhc_Smoke_answer"
            answer :: Int -> Int

          answer :: Int -> Int
          answer x = x + 42

          main :: IO ()
          main = pure ()
          EOF
          cd "$TMPDIR/android-smoke"
          xhc build --target android-arm64 --no-link Main.hs --output android-smoke-bundle
          obj="$(find . -name '*.o' | head -n 1)"
          test -n "$obj"
          llvm-readelf -h "$obj" | grep -q "AArch64"
          ld.lld -shared -o lib/arm64-v8a/libxhc_smoke.so "$obj"
          llvm-readelf -h lib/arm64-v8a/libxhc_smoke.so | grep -q "DYN (Shared object file)"
          llvm-readelf -h lib/arm64-v8a/libxhc_smoke.so | grep -q "AArch64"
          printf '<manifest package="net.openfp.xhc.smoke"/>\n' > AndroidManifest.xml
          zip -q smoke-unaligned.apk AndroidManifest.xml lib/arm64-v8a/libxhc_smoke.so
          test -s smoke-unaligned.apk

          touch "$out"
        '';
      };
    };
}
