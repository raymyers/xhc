# Revision history for xhc

## 0.1.0.0 -- 2026-12-24

* Bootstrap `xhc/xhc` as a full upstream-tracking fork of `aihc` (`v1.1.0` on `upstream`).
* Expose `packages.<system>.xhc`, `packages.<system>.default`, and `checks.<system>.xhc-smoke` in `flake.nix`, keeping upstream checks under `legacyPackages.<system>.upstreamChecks`.
