{-# LANGUAGE CubicalTypes #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE DependentTypes #-}
{-# LANGUAGE EmptyCase #-}
{-# LANGUAGE GADTs #-}
{-# LANGUAGE NoTypeFamilies #-}
{-# LANGUAGE PolyKinds #-}

module Aihc.Stage2Flags (xhcStage2DependentActive) where

data (a :: k) :~: (b :: k) where
  Refl :: a :~: a

infix 4 :~:

stage2Witness :: Bool -> Bool
stage2Witness False = False
stage2Witness True = True

stage2WitnessFalse :: stage2Witness 'False :~: 'False
stage2WitnessFalse = Refl

stage2WitnessTrue :: stage2Witness 'True :~: 'True
stage2WitnessTrue = Refl

stage2TrueId :: foreach (b :: Bool) -> b :~: 'True -> stage2Witness b :~: 'True
stage2TrueId True Refl = Refl
stage2TrueId False eq = case eq of {}

xhcStage2DependentActive :: Bool
xhcStage2DependentActive =
  case (stage2WitnessFalse, stage2WitnessTrue, stage2TrueId True Refl) of
    (Refl, Refl, Refl) -> True
