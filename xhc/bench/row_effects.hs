{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE RowTypes #-}
{-# LANGUAGE TypeOperators #-}
module Main where

import Data.Row (CoRec, Rec, RowEmpty, RowExtend, absurdCoRec, emptyRec)
import Xhc.Row.Internal (extendRecEntry, injectCoRec, matchCoRec, projectRecByLabel, updateRecByLabel)

type EffRow =
  RowExtend "get" ()
    (RowExtend "put" Int
      (RowExtend "ask" ()
        (RowExtend "emit" Int RowEmpty)))

type EnvRec =
  RowExtend "state" Int
    (RowExtend "env" Int
      (RowExtend "acc" Int RowEmpty))

runEff :: Rec EnvRec -> [CoRec EffRow] -> Int
runEff !rec [] = projectRecByLabel "acc" rec
runEff !rec (op : ops) =
  matchCoRec
    "get"
    (\() ->
      let !s = projectRecByLabel "state" rec
          !rec' = updateRecByLabel "acc" (projectRecByLabel "acc" rec + s) rec
       in runEff rec' ops)
    (\op1 ->
      matchCoRec
        "put"
        (\v ->
          let !rec' = updateRecByLabel "state" v rec
           in runEff rec' ops)
        (\op2 ->
          matchCoRec
            "ask"
            (\() ->
              let !e = projectRecByLabel "env" rec
                  !rec' = updateRecByLabel "acc" (projectRecByLabel "acc" rec + e) rec
               in runEff rec' ops)
            (\op3 ->
              matchCoRec
                "emit"
                (\v ->
                  let !rec' = updateRecByLabel "acc" (projectRecByLabel "acc" rec + v) rec
                   in runEff rec' ops)
                absurdCoRec
                op3)
            op2)
        op1)
    op

buildProgram :: Int -> [CoRec EffRow] -> [CoRec EffRow]
buildProgram !n acc
  | n <= 0 = acc
  | otherwise =
      let !op = case n `mod` 4 of
            0 -> injectCoRec "get" ()
            1 -> injectCoRec "put" (n `mod` 97)
            2 -> injectCoRec "ask" ()
            _ -> injectCoRec "emit" (n `mod` 13)
       in buildProgram (n - 1) (op : acc)

main :: IO ()
main = do
  let initRec :: Rec EnvRec
      initRec =
        extendRecEntry "state" (1 :: Int)
          (extendRecEntry "env" (7 :: Int)
            (extendRecEntry "acc" (0 :: Int) emptyRec))
      prog = buildProgram 200000 []
      !res = runEff initRec prog
  print res
