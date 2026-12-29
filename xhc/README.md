# xhc

**XHC** is a self-hosted Haskell compiler with native dependent types (`-XDependentTypes`), cubical types (`-XCubicalTypes`), and linear types (`-XLinearTypes`). It compiles Haskell and `.vx` programs directly to native executables for AMD64, ARM64, LLVM, and WebAssembly, erasing all type-level proofs before runtime so safety and verification carry zero execution overhead.

See [xhc.openfp.net](https://xhc.openfp.net) for an overview, comparisons, and examples, or use [horizon-xhc](https://nixlab.openfp.net/package-sets/haskell/horizon-xhc) for prebuilt core libraries and packages.

## Quick start

Run or build any Cabal project with `xhc`:

```sh
nix build git+https://nixlab.openfp.net/package-sets/haskell/horizon-xhc#xhc
./result/bin/xhc build
./result/bin/xhc run
```

With `-XDependentTypes` and `-XCubicalTypes` (or `-XHC2026`), length-indexed vectors, rational units, and equational proofs are checked at compile time and stripped before lowering to machine code.

## Compiler pipeline

XHC is structured as a modular library pipeline:

1. **Parsing & resolution:** [`xhc-syntax`](https://nixlab.openfp.net/xhc/xhc-syntax), [`xhc-lexer`](https://nixlab.openfp.net/xhc/xhc-lexer), [`xhc-parser`](https://nixlab.openfp.net/xhc/xhc-parser), [`xhc-resolve`](https://nixlab.openfp.net/xhc/xhc-resolve)
2. **Dependent, cubical & totality checking:** [`xhc-tc`](https://nixlab.openfp.net/xhc/xhc-tc), [`xhc-totality`](https://nixlab.openfp.net/xhc/xhc-totality), [`xhc-dependent`](https://nixlab.openfp.net/xhc/xhc-dependent), [`xhc-cubical`](https://nixlab.openfp.net/xhc/xhc-cubical)
3. **Core & proof erasure:** [`xhc-fc`](https://nixlab.openfp.net/xhc/xhc-fc), [`xhc-fc-desugar`](https://nixlab.openfp.net/xhc/xhc-fc-desugar), [`xhc-fc-opt`](https://nixlab.openfp.net/xhc/xhc-fc-opt)
4. **Whole-program optimization & GC:** [`xhc-grin`](https://nixlab.openfp.net/xhc/xhc-grin), [`xhc-grin-opt`](https://nixlab.openfp.net/xhc/xhc-grin-opt)
5. **Register allocation & codegen:** [`xhc-lir`](https://nixlab.openfp.net/xhc/xhc-lir), [`xhc-lir-opt`](https://nixlab.openfp.net/xhc/xhc-lir-opt), [`xhc-backend-llvm`](https://nixlab.openfp.net/xhc/xhc-backend-llvm), [`xhc-backend-amd64`](https://nixlab.openfp.net/xhc/xhc-backend-amd64), [`xhc-backend-arm64`](https://nixlab.openfp.net/xhc/xhc-backend-arm64), [`xhc-backend-wasm`](https://nixlab.openfp.net/xhc/xhc-backend-wasm)
6. **Driver & build tool:** [`xhc`](https://nixlab.openfp.net/xhc/xhc), [`xhc-build`](https://nixlab.openfp.net/xhc/xhc-build), [`xhc-install`](https://nixlab.openfp.net/xhc/xhc-install)

## Building

```sh
nix flake check
nix build .#xhc
```

## Credits

XHC builds on [aihc](https://github.com/ai-haskell-compiler/aihc) for its initial System FC, GRIN, and native backend pipeline, and [dependent-ghc](https://github.com/TharkunAB/dependent-ghc) for Dependent Haskell design (`foreach`/`exists`, structural totality, and checked source equations).
