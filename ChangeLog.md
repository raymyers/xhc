# Revision history for xhc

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
