# Proof soundness: report and fix

This branch of a fork of [xhc/xhc](https://nixlab.openfp.net/xhc/xhc) has:

- [REPORT.md](REPORT.md): false proofs that xhc accepts, with a program that reproduces two of them.
- [patches/](patches): a fix. The code is in seven other xhc repositories. Each has one patch, and `xhc-dependent` has two.
- [tests/](tests): 87 good and false proofs, with the result that each must have.

The rest of the branch is the same as upstream `master`.

## Apply

Each patch applies to `master` of its repository on 2026-12-30. The base commit is at the end of the patch.

```sh
git clone https://nixlab.openfp.net/xhc/xhc-tc.git
cd xhc-tc
git am ../xhc/soundness/patches/*-xhc-tc.patch
```

The numbers give the order in which the patches build. They do not change version numbers or changelogs. The package store does not look at sources, so give the packages new versions or use an empty store.

Then, with the new `xhc` on the `PATH`:

```sh
soundness/tests/run.sh
```

## What changes

In the order to read them. The items are the numbers in the report.

| Patch | Items | Change |
|---|---|---|
| `6a-xhc-dependent` | 1, 3, 4, 5, 8 | Every clause gives an equation, and one without a translation is `EqOpaque`. A clause that can still match stops the search (`firstMatch`, `matchEqPattern`). Equations have keys with the package and the module (`globalKey`). Kind arguments are compared (`kindTerm`, `agree`). |
| `4-xhc-tc-solve` | 6 | A given `f a ~ f b` gives `a ~ b` only when `f` is not a term function or a variable for one (`decomposeGivenEquality`). `Family.hs` exports `isPromotedDataConName`. The other files change one call each. |
| `5-xhc-tc` | 2, and the two cases below the table | A written `foreach` argument must equal the argument in the type. An argument that has no translation to a type is an error. `Pattern.hs` and `PatternBranch.hs` are for item 6: one call each. |
| `6b-xhc-dependent` | 7 | `checkModuleTotality` runs the check. All of `Totality.hs` is new. |
| `2-xhc-totality` | 7 | Coverage with a witness, and size-change termination. Two new modules, used only by 6b. |
| `1-xhc-syntax`, `3-xhc-tc-types` | | The `TotalityChecking` extension and its flag. |
| `7-xhc-cubical` | | Follows the new equation keys. |

Items 1 to 6 and 8 do not need the totality check. With every patch but 6b, the 54 cases for them pass, and the other 33 fail.

## Choices to review

- `decomposeGivenEquality` takes apart no application of a term function. It takes apart an application of a variable only when its kind is `Type`, `Constraint` or not known, because a `foreach` variable can stand for a function. In a module with `TotalityChecking` it takes apart no application of a variable. Each rule rejects some good programs, and the second is not enough: see Limits.
- The totality check uses names and not types, because it runs before the type checker (`tcHookRegisterModule`), which evaluates functions in types. So coverage asks for a clause that a GADT index makes impossible, unless the signature shows the index.
- When a function can run forever, the module's equations are removed, so that the type checker ends.
- A checked module tells its importers what it checked in the list of encoded equations, as a text that starts with `totality `. The interface format does not change.
- `trustedFunctions` in `Totality.hs` lists the ten core functions that a checked module can call.
- Size-change termination gives up at 20000 call graphs and rejects the module.
- In `App.hs` of `xhc-tc`, the changed block keeps its old indentation for a smaller diff. Ormolu moves it two columns to the left.

## Limits

- Totality checking is opt-in, with `{-# LANGUAGE TotalityChecking #-}`. Without it, `bad = bad` and missing cases are still accepted as proofs.
- Without `TotalityChecking`, a `foreach` function that is used without its argument can still prove something false: `lem (S n) = (id lem) n`. A fix needs a dependent function type in the type checker. With `TotalityChecking`, this recursion is rejected.
- Without `TotalityChecking`, a `foreach` variable whose kind ends in a kind variable is still taken as injective. `lem :: foreach (f :: Nat -> k) (a :: Nat) (b :: Nat) -> (f a :~: f b) -> a :~: b` with `lem f a b Refl = Refl` is accepted, and `lem konst (S Z) Z Refl` then proves `S Z :~: Z` for `konst n = Z`. With `TotalityChecking`, the lemma is rejected.
- With `TotalityChecking`, local definitions, type classes and type families are not supported in proofs, and most library functions are not known to be total.
- `Type` has the type `Type` in xhc. Paradoxes that use this were not examined.
- This is tested, not proved. More holes are possible.

## Tested

On aarch64-darwin, with `master` of all 41 repositories and the patches:

- All 87 cases in `tests/` pass, in about 20 seconds. Unpatched `master` fails 64 of them, and accepts the false proofs in the report.
- The test suites of `xhc-totality` and `xhc-dependent` pass.
- The scripts of `xhc-dependent-smoke` and `xhc-cubical-smoke` pass.
- The patched `xhc` builds itself.
- `xhc` also builds with every patch but 6b.

The test suites of `xhc-syntax`, `xhc-tc-types`, `xhc-tc-solve`, `xhc-tc` and `xhc-cubical` do not compile, with or without the patches: they import names that are gone, such as `prettyDecl` and `defaultTcConfig`. The `xhc` test suite and the Linux and WebAssembly targets were not run.

The patches were written with Claude Code.
