# Revision history for xhc

## 0.2.0.0 -- 2026-12-25

* Factor compiler internals into modular `xhc-*` libraries (`xhc-parser`, `xhc-resolve`, `xhc-tc`, `xhc-totality`, `xhc-dependent`, `xhc-fc`, `xhc-grin`, `xhc-lir`).
* Wire `dependentTcHooks` for `-XDependentTypes` (`foreach` retained Pi, `exists` retained Sigma, structural totality, and checked source equation reduction).
* Enable `-XDependentTypes` checked source equations in `core-libs/aihc-base`.
* Remove TOML configuration and `aihc.lock` lockfiles in favor of Horizon Haskell.
* Add `checks.x86_64-linux.xhc-dependent-smoke`.

## 0.1.0.0 -- 2026-12-24

* Bootstrap `xhc/xhc` as a full upstream-tracking fork of `aihc` (`v1.1.0` on `upstream`).
* Expose `packages.<system>.xhc`, `packages.<system>.default`, and `checks.<system>.xhc-smoke` in `flake.nix`.
