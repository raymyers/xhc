# Proof soundness: report and fix

This branch of a fork of [xhc/xhc](https://nixlab.openfp.net/xhc/xhc) has:

- [REPORT.md](REPORT.md): false proofs that xhc accepts, with a program that reproduces two of them.
- [patches/](patches): a fix. The code is in seven other xhc repositories, so there is one patch for each.
- [tests/](tests): 87 good and false proofs, with the result that each must have.

The rest of the branch is the same as upstream `master`.

## Apply

Each patch applies to `master` of its repository on 2026-12-30. The base commit is at the end of the patch.

```sh
git clone https://nixlab.openfp.net/xhc/xhc-tc.git
cd xhc-tc
git am ../xhc/soundness/patches/5-xhc-tc.patch
```

The patches depend on each other, so use all seven. They do not change version numbers or changelogs. The package store does not look at sources, so give the packages new versions or use an empty store.

Then, with the new `xhc` on the `PATH`:

```sh
soundness/tests/run.sh
```

## What changes

| Patch | Change |
|---|---|
| `xhc-dependent` | Every clause gives an equation. A clause that can still match stops the search. Equations have module-qualified keys. `checkModuleTotality` runs the check. |
| `xhc-tc-solve` | A given `f a ~ f b` gives `a ~ b` only when `f` is not a term function or a variable for one. |
| `xhc-tc` | A written `foreach` argument must equal the argument in the type. An argument that has no translation to a type is an error. |
| `xhc-totality` | Coverage with a witness, and size-change termination. |
| `xhc-syntax`, `xhc-tc-types` | The `TotalityChecking` extension. |
| `xhc-cubical` | Follows the new equation keys. |

## Limits

- Totality checking is opt-in, with `{-# LANGUAGE TotalityChecking #-}`. Without it, `bad = bad` and missing cases are still accepted as proofs.
- Without `TotalityChecking`, a `foreach` function that is used without its argument can still prove something false: `lem (S n) = (id lem) n`. A fix needs a dependent function type in the type checker. With `TotalityChecking`, this recursion is rejected.
- With `TotalityChecking`, local definitions, type classes and type families are not supported in proofs, and most library functions are not known to be total.
- `Type` has the type `Type` in xhc. Paradoxes that use this were not examined.
- This is tested, not proved. More holes are possible.

## Tested

On aarch64-darwin, with `master` of all 41 repositories and the patches:

- All 87 cases in `tests/` pass. Unpatched `master` accepts the false proofs in the report.
- The test suites of `xhc-totality` and `xhc-dependent` pass.
- The scripts of `xhc-dependent-smoke` and `xhc-cubical-smoke` pass.
- The patched `xhc` builds itself.

The test suites of `xhc-syntax`, `xhc-tc-types`, `xhc-tc-solve`, `xhc-tc` and `xhc-cubical` do not compile, with or without the patches: they import names that are gone, such as `prettyDecl` and `defaultTcConfig`. The `xhc` test suite and the Linux and WebAssembly targets were not run.

The patches were written with Claude Code.
