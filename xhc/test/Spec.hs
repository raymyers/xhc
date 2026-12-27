module Main (main) where

import Control.Exception (finally)
import System.Directory (doesFileExist, getCurrentDirectory)
import System.Environment (lookupEnv, setEnv, unsetEnv)
import System.Exit (exitSuccess)
import System.FilePath (takeDirectory, (</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.Tasty (defaultMain, testGroup)
import qualified Test.Xhc.Spec as Xhc
import Xhc.Testing.RuntimeArchive (releaseCachedRuntimeArchives)

main :: IO ()
main = withSystemTempDirectory "xhc-test-config" $ \configDirectory -> do
  isolateCacheSettings configDirectory
  root <- findTestRoot
  case root of
    Nothing -> do
      putStrLn "Cannot find the xhc repository checkout. The xhc spec tests are skipped."
      exitSuccess
    Just directory -> configureTestRoot directory
  xhcTests <- Xhc.tests
  defaultMain (testGroup "xhc" [testGroup "spec" [xhcTests]])
    `finally` releaseCachedRuntimeArchives

findTestRoot :: IO (Maybe FilePath)
findTestRoot = do
  configured <- lookupEnv "XHC_TEST_ROOT"
  maybe (getCurrentDirectory >>= findRoot) (pure . Just) configured
  where
    findRoot directory = do
      exists <- doesFileExist (directory </> "xhc.cabal")
      if exists
        then pure (Just directory)
        else do
          let parent = takeDirectory directory
          if parent == directory
            then pure Nothing
            else findRoot parent

isolateCacheSettings :: FilePath -> IO ()
isolateCacheSettings configDirectory = do
  setEnv "XDG_CONFIG_HOME" configDirectory
  mapM_
    unsetEnv
    [ "XHC_CACHE_DIR",
      "XHC_CACHE_ENDPOINT",
      "XHC_CACHE_TOKEN",
      "XHC_CACHE_READ",
      "XHC_CACHE_WRITE"
    ]

configureTestRoot :: FilePath -> IO ()
configureTestRoot root = do
  setEnv "XHC_TEST_ROOT" root
  coreRoot <- maybe root id <$> lookupEnv "XHC_CORE_LIBS_ROOT"
  setDefault "XHC_BASE_SRC" (coreRoot </> "core-libs" </> "xhc-base")
  setDefault "XHC_PRIM_SRC" (coreRoot </> "core-libs" </> "xhc-prim")
  where
    setDefault name value = do
      existing <- lookupEnv name
      case existing of
        Just _ -> pure ()
        Nothing -> setEnv name value
