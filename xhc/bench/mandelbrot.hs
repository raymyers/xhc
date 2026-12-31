{-# LANGUAGE BangPatterns #-}
module Main where

import Data.Bits (shiftL, xor, (.|.))

escape :: Double -> Double -> Double -> Double -> Int -> Int
escape !cr !ci !zr !zi !iter
  | iter <= 0 = 1
  | zr2 + zi2 > 4.0 = 0
  | otherwise =
      let !zr' = zr2 - zi2 + cr
          !zi' = 2.0 * zr * zi + ci
       in escape cr ci zr' zi' (iter - 1)
  where
    !zr2 = zr * zr
    !zi2 = zi * zi

mandelRow :: Int -> Int -> Int -> Int -> Int -> Int
mandelRow !size !y !x !byte !acc
  | x >= size = acc `xor` byte
  | otherwise =
      let !cr = 2.0 * fromIntegral x / fromIntegral size - 1.5
          !ci = 2.0 * fromIntegral y / fromIntegral size - 1.0
          !bit = escape cr ci 0.0 0.0 50
          !byte' = (byte `shiftL` 1) .|. bit
       in if (x + 1) `mod` 8 == 0
            then mandelRow size y (x + 1) 0 (acc `xor` (byte' * 131 + x))
            else mandelRow size y (x + 1) byte' acc

mandel :: Int -> Int -> Int -> Int
mandel !size !y !acc
  | y >= size = acc
  | otherwise =
      let !rowHash = mandelRow size y 0 0 0
       in mandel size (y + 1) (acc * 33 + rowHash)

main :: IO ()
main = do
  let !res = mandel 1200 0 5381
  print res
