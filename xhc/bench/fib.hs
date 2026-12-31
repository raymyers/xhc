{-# LANGUAGE BangPatterns #-}
module Main where

fib :: Int -> Int
fib n
  | n <= 1 = n
  | otherwise = fib (n - 1) + fib (n - 2)

main :: IO ()
main = do
  let !res = fib 37
  print res
