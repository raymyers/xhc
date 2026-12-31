# Dependent type checker accepts false equality proofs

**Component:** `xhc-dependent`, `xhc-tc`, `xhc-tc-solve`. **Version:** xhc 0.6.0.4, and `master` of all 41 xhc repositories on 2026-12-30.

xhc 0.6.0.4 accepts closed proofs of `S Z :~: Z`. Two of them need no `undefined`, no missing case and no endless recursion.

## Reproduce

`xhc run Bad.hs`:

```haskell
{-# LANGUAGE XHC2026 #-}
module Main where

infix 4 :~:
data (a :: k) :~: (b :: k) where { Refl :: a :~: a }
data Nat = Z | S Nat

-- 1. A clause that cannot be decided yet is skipped.
f :: Nat -> Nat
f Z = Z
f n = S Z

p :: foreach (n :: Nat) -> f n :~: S Z   -- false for Z
p n = Refl

bad1 :: Z :~: S Z
bad1 = p Z

-- 2. A compound foreach argument is ignored, and inference picks another.
same :: Nat -> Nat
same n = n

lem :: foreach (n :: Nat) -> n :~: Z     -- false for S Z
lem Z = Refl
lem (S n) = lem (same n)

bad2 :: S Z :~: Z
bad2 = lem (S Z)

main :: IO ()
main = case bad1 of Refl -> case bad2 of Refl -> putStrLn "accepted"
```

**Observed:** it compiles and prints `accepted`. **Expected:** type errors at `p` and at the recursive call in `lem`.

## Other false proofs that are accepted

| | Accepted | Likely cause, from reading the source |
|---|---|---|
| 3 | `f n b \| b = Z; f n b = S Z` gives `f Z True :~: S Z` | `extractCheckedEquations` leaves out clauses with guards, so a later clause matches |
| 4 | `f x = y where y = Z` and `g x = y where y = S Z` give `f Z :~: g Z` | the `where` bindings are ignored |
| 5 | Two functions named `clash` in different modules are treated as one | equations are indexed by unqualified name |
| 6 | `(f a :~: f b) -> a :~: b`, for a function such as `half` or a `foreach` variable `f :: Nat -> Nat` | `decomposeNominalEquality` splits a given equality as if `f` were injective |
| 7 | `bad = bad`, and functions with missing cases, as proofs | `checkModuleTotality` never runs the checker: it ends in `pure ()` |
| 8 | `App (Px :: Nat -> *) :~: App (Px :: Bool -> *)`, for `data Px (a :: k) = Px` and `data App (f :: k -> *) = App` | `tcTypeToEqTerm` leaves out the kind arguments of a type |

For 1, `normalizeEquationTermWithMap` treats "cannot tell yet" as "does not match". For 2, the `foreach` handling in `Generate/Expr/App.hs` only uses arguments that are a variable or a constructor without arguments.

The same code also ignores a simple `foreach` argument in two cases, and each one gives a proof of `S Z :~: Z`:

- The function is used infix, or is an operator: ``lem (S n) m = n `lem` m``.
- A later argument is a lambda: `lem (S n) f = lem n (\x -> x)`. The expected type fixes `n` first, and `quickLookUnify` does nothing on a mismatch.

## Relation to existing records

- The `xhc-dependent` README says that it "enforces structural totality on type-level and total functions". Item 7 contradicts this.
- xhc/xhc#4 (closed) asked for "structural totality / coverage gating". Item 7 is still open in the code.
- xhc/xhc#12 (closed) added `EquationSoundnessProof`. It checks variable binding in the equations, not which clause applies.
- The open xhc-dependent!18 changes `extractCheckedEquations`, and still leaves out clauses that it cannot translate.

## Done when

- Each example above is rejected.
- A proof that is recursive without end, or misses a case, is rejected, or the documentation says that totality is not checked.

## Tested on

Two aarch64-darwin builds without changes to the type checker: the 0.6.0.4 sources, and the current `master` branches. Both accept every example above. The upstream Linux binary was not tested.

See [README.md](README.md) for a fix.
