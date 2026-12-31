# Two new ways to prove something false on trunk

**Component:** `xhc-dependent` 0.4.5.0 and `xhc-cubical` 0.3.4.0. **Version:** `master` of the xhc repositories on 2026-12-31, about 18:30 UTC (xhc 0.6.2.0).

The soundness fixes in `xhc-dependent` 0.4.4.0 and the related releases work: trunk rejects every false proof in the [first report](https://github.com/raymyers/xhc/blob/proof-soundness/soundness/REPORT.md). Two later additions accept new ones.

| | Hole | With `TotalityChecking` | Since |
|---|---|---|---|
| 1 | A clause that ends in a partial constructor is dropped | accepted | eta-expansion of equations, in `xhc-dependent` |
| 2 | The arithmetic solver mixes up functions with the same name | no false proof found | `xhc-cubical` 0.3.3.2, which lets the solver run on these types |

[README.md](README.md) has a fix for both.

## 1. A dropped clause

```haskell
{-# LANGUAGE XHC2026, TotalityChecking #-}

same :: Nat -> Nat
same n = n

f :: Nat -> Nat -> Nat
f Z = S
f n = same

bad :: f Z Z :~: Z     -- f Z Z is S Z
bad = Refl
```

**Observed:** accepted. In [examples/1-dropped-clause](examples/1-dropped-clause), a checked program uses `bad` and stops at run time with `Non-exhaustive patterns in function get`, in a function that has every case its type allows.

**Expected:** a type error at `bad`.

**Cause:** `expandSingleClause` in `Xhc.Tc.Dependent.Equations` returns `[]` when the right-hand side is a constructor that still needs arguments. Each clause arrives as its own declaration, so this removes `f Z = S` and keeps `f n = same`, which then matches `f Z Z`.

## 2. Functions with the same name

```haskell
module Plain where                 -- no extension, so no equations
op :: Nat -> Nat -> Nat
op a b = Z

module Via where                   -- XHC2026
via n = op n n                     -- op from Plain

module IsTwo where                 -- XHC2026; its own op is addition
isTwo :: via (S Z) :~: S (S Z)
isTwo = Refl

module IsOne where                 -- XHC2026; its own op is multiplication
isOne :: via (S Z) :~: S Z
isOne = Refl
```

Together they give a closed proof of `S (S Z) :~: S Z`. The full program is in [examples/2-same-name](examples/2-same-name).

**Observed:** it compiles and prints `accepted: S (S Z) :~: S Z`. **Expected:** type errors at `isTwo` and `isOne`.

**Cause:** `solveVerifiedPeanoEquality` in `Xhc.Tc.Cubical` uses `unqualifiedEquations` and `unqualText`. When a function has no equations of its own, a local function with the same name decides what the solver takes it for. The same happens to the Boolean functions. The solver runs in every `XHC2026` module, also without `ProofTactics`.

With `TotalityChecking`, the attempts at this were rejected, because a function without equations is not known to be total.

## Gaps that are not new

These were there before the fixes, and the patches here do not close them.

- **A qualified function name in a type is not resolved, also with `TotalityChecking`.** With `flag b = b` in `W` and a local `neg` that is Boolean negation, `p :: foreach (b :: Bool) -> W.flag b :~: neg b` with `p b = Refl` is accepted, and the true `W.flag True :~: True` is rejected. `W.flag` seems to become an unknown that the checker fills in. No contradiction was found from this, but the theorem that is proved is not the one that is written.
- **Without `TotalityChecking`,** `lem (S n) = (ident lem) n` proves `n :~: Z` for every `n`, where `ident x = x`.
- **Without `TotalityChecking`,** `lem :: forall k. foreach (f :: k -> k) (a :: k) (b :: k) -> (f a :~: f b) -> a :~: b` with `lem f a b Refl = Refl` is accepted. For `konst n = Z`, `lem konst (S Z) Z Refl` then proves `S Z :~: Z`.

## Not examined

- Path constructors of higher inductive types under `plam`. From reading the source, their ends are not checked. The probes for this failed for another reason, so they show nothing.
- Paradoxes from `Type` having the type `Type`.

## Also seen: trunk does not parse its own `xhc-effects`

This is not about soundness. With `RowTypes` or `EffectHandlers`, `handle` cannot be the name of a function any more: `print (handle (2 :: Int))` gives `expected expression or closing paren`. `xhc-effects` 0.1.1.0 has `(handle eff)` in `Control/Effect.hs`, and xhc 0.6.2.0 stops there with the same error. The likely cause is the new effect syntax in `xhc-parser` 0.3.0.9.

## Done when

- Both examples are rejected.
- `f Z m :~: S m` is still accepted for the `f` in item 1, and the solver still proves `add n m :~: add m n`.
