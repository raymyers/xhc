# xhc — eXtended Haskell Compiler

`xhc` is an experimental full-tree fork of [aihc](https://github.com/ai-haskell-compiler/aihc) adding first-class dependent types (`-XDependentTypes`, retained `Pi` / `Sigma`, structural totality, and checked source equation reduction).

## Upstream Tracking

- The `upstream` branch tracks verbatim `aihc` releases (`v1.1.0`, `v1.2.0`, ...) for clean 3-way `git merge` updates.
- `master` holds `xhc` on top of `upstream`.

## Tracked Seam Issues

- `#1`: `aihc-parser` seam — parse `-XDependentTypes`, `foreach` (retained Pi) and `exists` (retained Sigma)
- `#2`: `aihc-resolve` seam — resolve lowercase term identifiers inside types in the value namespace under `-XDependentTypes`
- `#3`: `Aihc.Fc` seam — add `TyDepFun` and checked equation `AxiomDecls` in System FC with 1-line `Aihc.Grin.Lower` erasure
- `#4`: `Aihc.Tc.Dependent` — bidirectional Pi checking, structural totality, and equation reduction in equality solving
- `#5`: `aihc-base` seam — compile embedded core libraries with checked source equations enabled

## Building & Developing

### Nix

```bash
nix build .#xhc
nix build .#checks.x86_64-linux.xhc-smoke
nix develop
```

Upstream's full check and package suites are preserved under `legacyPackages.<system>.upstreamChecks` and `legacyPackages.<system>.upstreamPackages`.

### Cabal

Inside `nix develop` (or with GHC + LLVM + WASI tools on `PATH`):

```bash
cabal build all
cabal test all
```
