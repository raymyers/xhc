# Revision history for xhc

## 0.6.2.0 -- 2026-12-31

- Enable opt-in `-XProofTactics` (`by simp`, `by lia`, `by ring`, `by auto`, `rewrite`, `calc`), `ifThenElse` dependent equation reduction, and promoted list/tuple/kind ergonomics.
- Fix all 10 soundness audit findings: constrain `plamH`/`pappH`/`transp`/`elimProp`, hide raw `MkEquiv`, move unchecked row helpers to `Xhc.Row.Internal`, reject transitive type-synonym totality bypasses, require strict `Bool` kinds and 2-constructor `{Z,S}` `Nat` types in cubical/LIA solvers, keep variable-headed given equalities opaque, and enforce `-XLinearTypes` (`%1 ->`).
- Add deterministic `xhc-perf-regression` benchmark suite (`xhc/bench/` with Vortex `baselines.vx`) and `xhc-soundness-audit` CI check.

## 0.6.1.0 -- 2026-12-31

- Integrate `xhc-effects` (`0.1.1.0`), `xhc-measures` (`0.1.0.0`), `-XRowTypes` solver (`solveHasRow`), `WitnessCo` lowering, and pure `XHC2026` cubical laws across the compiler stack.
- Remove unused `hedgehog` and `tasty-hedgehog` test dependencies from `xhc.cabal`.

## 0.6.0.5 -- 2026-12-31

- Remove unused `hedgehog` and `tasty-hedgehog` test dependencies from `xhc.cabal`.

## 0.6.0.4 -- 2026-12-29

- Upgrade `xhc-dependent-smoke` to compile and run role-based access-control proofs (`NoTypeFamilies`, `foreach`, `EmptyCase`) and length-indexed `Vec`/`Fin` indexing, plus negative tests rejecting broken proofs, out-of-bounds `Fin` indexing, and false `Refl`.
- Upgrade `xhc-cubical-smoke` to compile and run `-XCubicalTypes` signed-zero (`NormZ`) and rational quotient (`eqQ`) specifications with GRIN erasure checks and negative quotient proof rejection.

## 0.6.0.3 -- 2026-12-29

- Pin `xhc-install 0.1.1.3` (`XHC_READONLY_STORES` lookup and per-store-entry POSIX advisory locks).
- Prebuild `xhc-rts`, `xhc-prim`, and `xhc-base` (`-O0` and `-O1`) in `nix/project.nix` and wire `XHC_READONLY_STORES` into the default wrapped `xhc` binary so fresh `--store` and sandbox invocations reuse core libraries without rebuilding `xhc-base`.

## 0.6.0.2 -- 2026-12-29

- Report `XHC2026` and `-XRowTypes` alongside `-XDependentTypes` and `-XCubicalTypes` in `xhc --version`.

## 0.6.0.1 -- 2026-12-29

- Add missing `ChangeLog.md` release notes for `0.5.2.0` and `0.6.0.0`.

## 0.6.0.0 -- 2026-12-28

- Upgrade `xhc` to native `-XDependentTypes` and `-XCubicalTypes` default extensions and pin `horizon-xhc` `snapshots/lts/xhc-0.6.x/2`.
- Retain all compiler and backend smoke checks and avoid `SIGPIPE` in the `xhc-android-arm64-smoke` `llvm-readelf` check.

## 0.5.2.0 -- 2026-12-27

- Rename `Aihc` modules to `Xhc`, factor compiler libraries, and adopt `quickcheck-dynamic`.
- Pin `horizon-xhc` `snapshots/lts/xhc-0.5.x/7`, regenerate Horizon Nix expressions, and fix `cabal-check` upper bounds and package metadata.

## 0.5.1.0 -- 2026-12-27

- Add `flag xhc-dependent` enabling `-XDependentTypes` and `-XCubicalTypes` in Stage 2+ builds and report active dependent+cubical compiler passes in `xhc --version`.

## 0.5.0.3 -- 2026-12-27

- Expose hermetic `packages.x86_64-linux.xhc-stage2` and `checks.x86_64-linux.xhc-bootstrap-stage3` via `horizon-xhc` `snapshots/lts/xhc-0.5.x/3`.

## 0.5.0.2 -- 2026-12-26

- Normalize Horizon configuration (`role Project`, `horizon-xhc` `snapshots/lts/xhc-0.5.x/1`, `horizon-gen-nix` `0.43.0.0`).

## 0.5.0.0 -- 2026-12-26

* Restructure `xhc` into a single-package Horizon Haskell application under `xhc/` with `horizon-xhc`, `horizon-flake-parts`, and `nixica`.
* Rename `executable aihc` to `executable xhc` (with `aihc` compatibility symlink) and move `core-libs/` and `scripts/embed-core-libs.sh` into `xhc/`.

## 0.4.1.0 -- 2026-12-26

* Fix `foreach` constructor pattern matching, call-site `foreach` argument instantiation, term-origin `TyCon` kinding/desugaring, and multi-clause/tuple/nested checked source equation reduction in `xhc-tc-types`, `xhc-tc`, `xhc-dependent`, and `xhc-fc-desugar`.
* Add `ghc-experimental` (`aihc-experimental`) to `unboundedCoreLibs` and support `--allow-newer` / `--jailbreak` in `Aihc.PackagePlan` and `Aihc.Cli.Options`.
* Wire `xhc-native` `0.2.1.0`, `xhc-backend-llvm` `0.2.1.0`, and `xhc-backend-arm64` `0.2.1.0` for `--target android-arm64` (`-shared` NDK `lld` linking and Bionic `__android_log_print` RTS shim).
* Add `checks.x86_64-linux.xhc-nixlab-dependent-smoke` and `checks.x86_64-linux.xhc-android-arm64-smoke`.

## 0.4.0.0 -- 2026-12-25

* Integrate `xhc-dependent` `0.4.0.0` (`EquationSoundnessProof` and verified equation normalization), `xhc-grin-opt` `0.4.0.0` (`GcRootProof` pointer-map witnesses and `Aihc.Util.QuotientSet` order-independent folds), and `xhc-lir` `0.4.0.0` (bounded immediate witnesses in `Aihc.Native`).
* Add `checks.x86_64-linux.xhc-self-host-smoke` verifying dependent proofs, quotiented folds, and native lowering end-to-end.

## 0.3.0.0 -- 2026-12-25

* Add Two-Level Cubical Type Theory (`-XCubicalTypes`) via `xhc-cubical`, `xhc-syntax` `0.3.0.0`, `xhc-parser` `0.3.0.0` (with post-arrow matchability multiplicity `->%m`), and `xhc-grin` `0.3.0.0`.
* Enforce strict 2LTT cubical erasure (`eraseCubicalFc`) before GRIN lowering and `checkFcNoCubical` in `Aihc.Grin.Lower`.
* Add `checks.x86_64-linux.xhc-cubical-smoke` verifying `CubicalTypes`, computing `funext`, `ua` transport, HIT set-quotients, and zero cubical ops in GRIN.

## 0.2.0.0 -- 2026-12-25

* Factor compiler internals into modular `xhc-*` libraries (`xhc-parser`, `xhc-resolve`, `xhc-tc`, `xhc-totality`, `xhc-dependent`, `xhc-fc`, `xhc-grin`, `xhc-lir`).
* Wire `dependentTcHooks` for `-XDependentTypes` (`foreach` retained Pi, `exists` retained Sigma, structural totality, and checked source equation reduction).
* Enable `-XDependentTypes` checked source equations in `core-libs/aihc-base`.
* Remove TOML configuration and `aihc.lock` lockfiles in favor of Horizon Haskell.
* Add `checks.x86_64-linux.xhc-dependent-smoke`.

## 0.1.0.0 -- 2026-12-24

* Bootstrap `xhc/xhc` as a full upstream-tracking fork of `aihc` (`v1.1.0` on `upstream`).
* Expose `packages.<system>.xhc`, `packages.<system>.default`, and `checks.<system>.xhc-smoke` in `flake.nix`.
