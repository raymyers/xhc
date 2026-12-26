# Building xhc

## Development shell

Enter the development shell, `devShells.default`, which has GHC with the
package's dependencies and `cabal-install`:

```sh
nix develop
cabal build all
```

## Build and check

Build the `xhc` application (`packages.xhc` and `packages.default`):

```sh
nix build .#default
```

Run the smoke checks and formatting checks:

```sh
nix flake check
```

`nix fmt` formats the repository.

## Regenerating the Horizon files

`horizon.vx` pins the compiler and local package. The Horizon generator writes
`horizon.lock`, `cabal.project`, and `nix/horizon/` from it. After changing a
pin or `xhc/xhc.cabal`, regenerate with `horizon-gen-nix` and format:

```sh
horizon-gen-nix
nix fmt
```
