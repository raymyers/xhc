{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE CubicalTypes #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE DependentTypes #-}
module Main where

import Data.Cubical

data Bit = B0 | B1

bitToBool :: Bit -> Bool
bitToBool B0 = False
bitToBool B1 = True

boolToBit :: Bool -> Bit
boolToBit False = B0
boolToBit True = B1

sec :: foreach (y :: Bool) -> Path (bitToBool (boolToBit y)) y
sec False = refl
sec True = refl

ret :: foreach (x :: Bit) -> Path (boolToBit (bitToBool x)) x
ret B0 = refl
ret B1 = refl

bitBoolEquiv :: Equiv Bit Bool
bitBoolEquiv = mkEquiv bitToBool boolToBit sec ret

stepLoop :: Int -> Bool -> Int -> Int
stepLoop !n !flag !acc
  | n <= 0 = acc
  | otherwise =
      let !delta = if flag then (n `mod` 7) + 1 else negate ((n `mod` 5) + 1)
       in stepLoop (n - 1) (not flag) (acc + delta)

main :: IO ()
main = do
  let !startFlag = transport (ua bitBoolEquiv) B1
      !res = stepLoop 50000000 startFlag 0
  print res
