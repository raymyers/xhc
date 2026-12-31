{-# LANGUAGE BangPatterns #-}
module Main where

import Data.Bits (shiftL)

data Tree = Leaf | Node !Tree !Tree

makeTree :: Int -> Tree
makeTree !d
  | d <= 0 = Node Leaf Leaf
  | otherwise = Node (makeTree (d - 1)) (makeTree (d - 1))

checkTree :: Tree -> Int
checkTree Leaf = 0
checkTree (Node l r) = 1 + checkTree l + checkTree r

sumTrees :: Int -> Int -> Int -> Int
sumTrees !i !depth !acc
  | i <= 0 = acc
  | otherwise = sumTrees (i - 1) depth (acc + checkTree (makeTree depth))

loopDepths :: Int -> Int -> Int -> Int
loopDepths !d !maxD !acc
  | d > maxD = acc
  | otherwise =
      let !iters = 1 `shiftL` (maxD - d + 4)
          !s = sumTrees iters d 0
       in loopDepths (d + 2) maxD (acc + s)

main :: IO ()
main = do
  let !minDepth = 4
      !maxDepth = 15
      !stretch = checkTree (makeTree (maxDepth + 1))
      !longLived = makeTree maxDepth
      !total = loopDepths minDepth maxDepth 0
      !res = stretch + total + checkTree longLived
  print res
