{-# LANGUAGE XHC2026, TotalityChecking #-}
module P where

import N

same :: Nat -> Nat
same n = n

f :: Nat -> Nat -> Nat
f Z = S
f n = same

-- f Z Z is S Z.
bad :: f Z Z :~: Z
bad = Refl

data Val (n :: Nat) where { VB :: Bool -> Val Z; VN :: Nat -> Val (S m) }

mk :: foreach (n :: Nat) -> Val n
mk Z = VB True
mk (S m) = VN m

get :: Val Z -> Bool
get (VB b) = b

cast :: (a :~: b) -> Val a -> Val b
cast Refl v = v

crash :: Bool
crash = get (cast bad (mk (f Z Z)))
