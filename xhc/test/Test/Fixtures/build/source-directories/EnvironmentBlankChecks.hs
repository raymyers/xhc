module EnvironmentBlankChecks (environmentBlankChecks) where

import System.Environment.Blank (getEnv, getEnvDefault, setEnv, unsetEnv)

-- | An empty value is a value, and 'setEnv' with 'False' keeps an existing
-- value.
environmentBlankChecks :: IO Bool
environmentBlankChecks = do
  setEnv "XHC_BLANK_CHECK" "" True
  blank <- getEnv "XHC_BLANK_CHECK"
  setEnv "XHC_BLANK_CHECK" "ignored" False
  kept <- getEnv "XHC_BLANK_CHECK"
  setEnv "XHC_BLANK_CHECK" "new" True
  replaced <- getEnv "XHC_BLANK_CHECK"
  unsetEnv "XHC_BLANK_CHECK"
  removed <- getEnv "XHC_BLANK_CHECK"
  fallback <- getEnvDefault "XHC_BLANK_CHECK" "fallback"
  pure
    ( blank == Just ""
        && kept == Just ""
        && replaced == Just "new"
        && removed == Nothing
        && fallback == "fallback"
    )
