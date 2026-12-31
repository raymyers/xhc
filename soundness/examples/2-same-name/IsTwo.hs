{-# LANGUAGE XHC2026 #-}
module IsTwo (isTwo) where

import N
import Via

-- This op is addition. The op in Via is not this one.
op :: Nat -> Nat -> Nat
op Z n = n
op (S m) n = S (op m n)

isTwo :: via (S Z) :~: S (S Z)
isTwo = Refl
