# Contributing to xhc

Build and check commands are in [BUILD.md](BUILD.md). Changes follow the
Haskell, Nix, Writing ChangeLog Entries, and Continuous Integration chapters
of the [OpenFP Quality Control Handbook](https://openfp.net/quality-control/handbook.pdf).

## Layout

The `xhc` package lives in `xhc/`, beside its `README.md`, `ChangeLog.md`,
`core-libs/`, and `scripts/embed-core-libs.sh`. The repository root holds the
flake (`flake.nix`, `flake.lock`, and `nix/`), [horizon.vx](horizon.vx), and
what the Horizon generator writes from it: `horizon.lock`, `cabal.project`,
and `nix/horizon/`. [ChangeLog.md](ChangeLog.md) links directly to the package
release history.
