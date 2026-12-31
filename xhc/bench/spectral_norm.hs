{-# LANGUAGE BangPatterns #-}
module Main where

import Foreign.Marshal.Alloc (free)
import Foreign.Marshal.Array (mallocArray)
import Foreign.Ptr (Ptr)
import Foreign.Storable (peekElemOff, pokeElemOff)
import Numeric (showFFloat)

evalA :: Int -> Int -> Double
evalA i j =
  let !ij = i + j
   in 1.0 / fromIntegral ((ij * (ij + 1)) `div` 2 + i + 1)

mulAv :: Int -> Ptr Double -> Ptr Double -> IO ()
mulAv n v out = goI 0
  where
    goI !i
      | i >= n = pure ()
      | otherwise = do
          let goJ !j !acc
                | j >= n = pure acc
                | otherwise = do
                    !vj <- peekElemOff v j
                    goJ (j + 1) (acc + evalA i j * vj)
          !s <- goJ 0 0.0
          pokeElemOff out i s
          goI (i + 1)

mulAtv :: Int -> Ptr Double -> Ptr Double -> IO ()
mulAtv n v out = goI 0
  where
    goI !i
      | i >= n = pure ()
      | otherwise = do
          let goJ !j !acc
                | j >= n = pure acc
                | otherwise = do
                    !vj <- peekElemOff v j
                    goJ (j + 1) (acc + evalA j i * vj)
          !s <- goJ 0 0.0
          pokeElemOff out i s
          goI (i + 1)

mulAtAv :: Int -> Ptr Double -> Ptr Double -> Ptr Double -> IO ()
mulAtAv n v tmp out = do
  mulAv n v tmp
  mulAtv n tmp out

dot :: Int -> Ptr Double -> Ptr Double -> IO Double
dot n a b = go 0 0.0
  where
    go !i !acc
      | i >= n = pure acc
      | otherwise = do
          !ai <- peekElemOff a i
          !bi <- peekElemOff b i
          go (i + 1) (acc + ai * bi)

fillOne :: Int -> Ptr Double -> IO ()
fillOne n p = go 0
  where
    go !i
      | i >= n = pure ()
      | otherwise = pokeElemOff p i 1.0 >> go (i + 1)

main :: IO ()
main = do
  let !n = 900
  u <- mallocArray n
  v <- mallocArray n
  tmp <- mallocArray n
  fillOne n u
  let iter 0 = pure ()
      iter !k = do
        mulAtAv n u tmp v
        mulAtAv n v tmp u
        iter (k - 1)
  iter (10 :: Int)
  !vBv <- dot n u v
  !vv <- dot n v v
  free u
  free v
  free tmp
  putStrLn (showFFloat (Just 9) (sqrt (vBv / vv)) "")
