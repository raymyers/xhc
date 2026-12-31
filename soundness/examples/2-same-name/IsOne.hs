{-# LANGUAGE XHC2026 #-}
module IsOne (isOne) where

import N
import Via

add :: Nat -> Nat -> Nat
add Z n = n
add (S m) n = S (add m n)

-- This op is multiplication.
op :: Nat -> Nat -> Nat
op Z n = Z
op (S m) n = add n (op m n)

isOne :: via (S Z) :~: S Z
isOne = Refl
