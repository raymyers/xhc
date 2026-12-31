module Main where

import P

main :: IO ()
main = putStrLn (if crash then "True" else "False")
