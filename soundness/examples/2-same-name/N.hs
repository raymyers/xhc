{-# LANGUAGE XHC2026, TotalityChecking #-}
module N where

infix 4 :~:
data (a :: k) :~: (b :: k) where { Refl :: a :~: a }
data Nat = Z | S Nat
