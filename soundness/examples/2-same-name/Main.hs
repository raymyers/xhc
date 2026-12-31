{-# LANGUAGE XHC2026 #-}
module Main where

import N
import Via
import IsTwo
import IsOne

join :: (a :~: b) -> (a :~: c) -> b :~: c
join Refl Refl = Refl

bad :: S (S Z) :~: S Z
bad = join isTwo isOne

main :: IO ()
main = case bad of Refl -> putStrLn "accepted: S (S Z) :~: S Z"
