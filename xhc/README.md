# xhc

`xhc` is a whole-program Haskell compiler driver and core-library distribution for a fork of [aihc](https://github.com/ai-haskell-compiler/aihc), factored into libraries, that adds dependent and cubical types and is built with [Horizon Haskell](https://nixlab.openfp.net/package-sets/haskell/horizon-xhc).

## Packages

- [`xhc-parser`](https://nixlab.openfp.net/xhc/xhc-parser) — Haskell parser with `-XDependentTypes` and `-XCubicalTypes`
- [`xhc-resolve`](https://nixlab.openfp.net/xhc/xhc-resolve) — Name resolution with value-namespace dependent type resolution
- [`xhc-tc`](https://nixlab.openfp.net/xhc/xhc-tc) — Bidirectional type checker with `TcExtensionHooks`
- [`xhc-totality`](https://nixlab.openfp.net/xhc/xhc-totality) — Structural recursion and exhaustiveness totality checker
- [`xhc-dependent`](https://nixlab.openfp.net/xhc/xhc-dependent) — Dependent Haskell (`-XDependentTypes`) Pi/Sigma checking and checked source equations
- [`xhc-cubical`](https://nixlab.openfp.net/xhc/xhc-cubical) — Two-level cubical type theory (`-XCubicalTypes`)
- [`xhc-fc`](https://nixlab.openfp.net/xhc/xhc-fc) — System FC IR, desugaring, and optimization
- [`xhc-grin`](https://nixlab.openfp.net/xhc/xhc-grin) — Whole-program GRIN IR, lowering, optimization, and GC
- [`xhc-lir`](https://nixlab.openfp.net/xhc/xhc-lir) — Low-level IR, register allocation, and native lowering
- [`xhc`](https://nixlab.openfp.net/xhc/xhc) — Compiler CLI driver, package planner, and core libraries
- [`horizon-xhc`](https://nixlab.openfp.net/package-sets/haskell/horizon-xhc) — Horizon Haskell package set

## Layout

The `xhc` Cabal package, embedded `core-libs/`, and `scripts/embed-core-libs.sh` live in `xhc/`.
The repository root holds the Horizon flake (`flake.nix`, `flake.lock`, and `nix/`), `horizon.vx`, generated `horizon.lock`, `cabal.project`, `nix/horizon/`, and symlinks `README.md -> xhc/README.md` and `ChangeLog.md -> xhc/ChangeLog.md`.

## Building & Developing

### Nix

```bash
nix build .#default
nix build .#xhc
nix flake check
```

### Cabal

In the development shell (`nix develop`):

```bash
cabal build all
```

## Credits & Upstream

- **[aihc](https://github.com/ai-haskell-compiler/aihc)** (`ai-haskell-compiler/aihc`) — base Haskell compiler, System FC, whole-program GRIN, LIR, and native/LLVM/WASM backend pipeline.
- **[TharkunAB](https://github.com/TharkunAB)** / **[dependent-ghc](https://github.com/TharkunAB/dependent-ghc)** — Dependent Haskell design (`-XDependentTypes`, `foreach`/`exists`, structural totality, and checked source equations).
