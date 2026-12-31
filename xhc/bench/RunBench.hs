{-# LANGUAGE ForeignFunctionInterface #-}
module Main (main) where

import Control.Exception (bracket_)
import Control.Monad (forM, forM_, unless, when)
import Data.Char (isAlphaNum, isSpace)
import Data.List (isInfixOf, isPrefixOf, sort)
import Data.Word (Word64)
import Foreign.C.String (CString, withCString)
import Foreign.C.Types (CInt (..))
import GHC.Clock (getMonotonicTimeNSec)
import System.Environment (getArgs, lookupEnv)
import System.Exit (exitFailure, exitSuccess)
import System.IO (IOMode (ReadMode), hFileSize, hFlush, hPutStrLn, stderr, stdout, withFile)
import Text.Read (readMaybe)

foreign import ccall "stdlib.h system"
  c_system :: CString -> IO CInt

foreign import ccall "unistd.h getpid"
  c_getpid :: IO CInt

data Mode
  = ModeCompare
  | ModeUpdateBaselines
  | ModeCiDeterministic
  deriving (Eq, Show)

data Options = Options
  { optMode :: Mode,
    optBenchDir :: Maybe FilePath,
    optXhc :: Maybe FilePath
  }

data BenchSpec = BenchSpec
  { bsName :: String,
    bsSource :: FilePath,
    bsErasureCheck :: Bool
  }

data Baseline = Baseline
  { blName :: String,
    blSource :: FilePath,
    blCompileMs :: Double,
    blRuntimeMs :: Double,
    blGrinBytes :: Integer,
    blLirBytes :: Integer,
    blErasureCheck :: Bool,
    blOutput :: String
  }
  deriving (Show)

data RunResult = RunResult
  { rrName :: String,
    rrSource :: FilePath,
    rrCompileMs :: Double,
    rrRuntimeMs :: Double,
    rrGrinBytes :: Integer,
    rrLirBytes :: Integer,
    rrErasureCheck :: Bool,
    rrOutput :: String
  }

benchmarks :: [BenchSpec]
benchmarks =
  [ BenchSpec "fib" "fib.hs" False,
    BenchSpec "nbody" "nbody.hs" False,
    BenchSpec "spectral_norm" "spectral_norm.hs" False,
    BenchSpec "mandelbrot" "mandelbrot.hs" False,
    BenchSpec "fannkuch" "fannkuch.hs" False,
    BenchSpec "binary_trees" "binary_trees.hs" False,
    BenchSpec "cubical_erasure" "cubical_erasure.hs" True,
    BenchSpec "row_effects" "row_effects.hs" False
  ]

warmupRuns :: Int
warmupRuns = 1

timedRuns :: Int
timedRuns = 5

maxRegressionPct :: Double
maxRegressionPct = 10.0

cubicalLeakTokens :: [String]
cubicalLeakTokens =
  [ "hcomp",
    "transp",
    "PathP",
    "Path",
    "plam",
    "plamH",
    "papp",
    "pappH",
    "funext",
    "ua",
    "eqSlash",
    "recSet",
    "Quot"
  ]

main :: IO ()
main = do
  args <- getArgs
  opts <- parseArgs args (Options ModeCompare Nothing Nothing)
  benchDir <- resolveBenchDir (optBenchDir opts)
  xhcBin <- resolveXhcBin (optXhc opts)
  let baselinesPath = benchDir ++ "/baselines.vx"

  pid <- c_getpid
  tmpRoot <- maybe "/tmp" id <$> lookupEnv "TMPDIR"
  let workRoot = tmpRoot ++ "/xhc-bench-" ++ show pid
  ensureDir workRoot

  bracket_ (pure ()) (runCmdQuiet ("rm -rf " ++ shellQuote workRoot)) $ do
    case optMode opts of
      ModeUpdateBaselines -> do
        putStrLn ("Updating baselines in " ++ baselinesPath ++ " using " ++ xhcBin)
        results <- forM benchmarks (runOneBenchmark xhcBin benchDir workRoot True)
        writeBaselinesVx baselinesPath results
        putStrLn ("Wrote " ++ baselinesPath)
      ModeCompare -> do
        baselines <- loadBaselinesVx baselinesPath
        results <- forM benchmarks (runOneBenchmark xhcBin benchDir workRoot True)
        ok <- verifyCompare baselines results
        if ok then exitSuccess else exitFailure
      ModeCiDeterministic -> do
        baselines <- loadBaselinesVx baselinesPath
        results <- forM benchmarks (runOneBenchmark xhcBin benchDir workRoot False)
        ok <- verifyCiDeterministic baselines results
        if ok then exitSuccess else exitFailure

parseArgs :: [String] -> Options -> IO Options
parseArgs [] opts = pure opts
parseArgs ("--update-baselines" : rest) opts =
  parseArgs rest opts {optMode = ModeUpdateBaselines}
parseArgs ("--ci-deterministic" : rest) opts =
  parseArgs rest opts {optMode = ModeCiDeterministic}
parseArgs ("--bench-dir" : d : rest) opts =
  parseArgs rest opts {optBenchDir = Just d}
parseArgs ("--xhc" : x : rest) opts =
  parseArgs rest opts {optXhc = Just x}
parseArgs ("--help" : _) _ = do
  printUsage
  exitSuccess
parseArgs ("-h" : _) _ = do
  printUsage
  exitSuccess
parseArgs (arg : _) _ = do
  hPutStrLn stderr ("Unknown argument: " ++ arg)
  printUsage
  exitFailure

printUsage :: IO ()
printUsage =
  putStrLn $
    unlines
      [ "Usage: xhc-bench [OPTIONS]",
        "  --bench-dir DIR        Directory containing benchmarks and baselines.vx",
        "  --xhc PATH             Path to xhc compiler binary (default: XHC_BIN or xhc)",
        "  --update-baselines     Run benchmarks and overwrite baselines.vx",
        "  --ci-deterministic     Verify outputs, IR/erasure invariants, and sizes without wall-clock gating",
        "  -h, --help             Show this help message"
      ]

resolveBenchDir :: Maybe FilePath -> IO FilePath
resolveBenchDir (Just d) = pure d
resolveBenchDir Nothing = do
  e1 <- fileExist "xhc/bench/baselines.vx"
  if e1
    then pure "xhc/bench"
    else do
      e2 <- fileExist "bench/baselines.vx"
      if e2
        then pure "bench"
        else do
          e3 <- fileExist "baselines.vx"
          if e3
            then pure "."
            else pure "xhc/bench"

resolveXhcBin :: Maybe FilePath -> IO FilePath
resolveXhcBin (Just x) = pure x
resolveXhcBin Nothing = do
  mEnv <- lookupEnv "XHC_BIN"
  pure (maybe "xhc" id mEnv)

fileExist :: FilePath -> IO Bool
fileExist path = (== 0) <$> runCmdExit ("test -e " ++ shellQuote path)

ensureDir :: FilePath -> IO ()
ensureDir path = do
  rc <- runCmdExit ("mkdir -p " ++ shellQuote path)
  when (rc /= 0) $ do
    hPutStrLn stderr ("ERROR: failed to create directory " ++ path)
    exitFailure

shellQuote :: String -> String
shellQuote s = "'" ++ concatMap (\c -> if c == '\'' then "'\"'\"'" else [c]) s ++ "'"

runCmdExit :: String -> IO Int
runCmdExit cmd = withCString cmd $ \cstr -> do
  rc <- c_system cstr
  pure (fromIntegral rc)

runCmdQuiet :: String -> IO ()
runCmdQuiet cmd = do
  _ <- runCmdExit (cmd ++ " >/dev/null 2>&1")
  pure ()

nsToMs :: Word64 -> Double
nsToMs ns = fromIntegral ns / 1000000.0

median :: [Double] -> Double
median xs =
  let sorted = sort xs
      n = length sorted
   in if n == 0
        then 0.0
        else
          if odd n
            then sorted !! (n `div` 2)
            else
              let mid = n `div` 2
               in 0.5 * ((sorted !! (mid - 1)) + (sorted !! mid))

runOneBenchmark :: FilePath -> FilePath -> FilePath -> Bool -> BenchSpec -> IO RunResult
runOneBenchmark xhcBin benchDir workRoot doTiming spec = do
  let name = bsName spec
      srcPath = benchDir ++ "/" ++ bsSource spec
      bDir = workRoot ++ "/" ++ name
      binPath = bDir ++ "/" ++ name ++ ".bin"
      reportPath = bDir ++ "/timing-report.txt"
      compileLog = bDir ++ "/compile.log"
      outPath = bDir ++ "/stdout.txt"
  ensureDir bDir

  let buildCmd =
        unwords
          [ shellQuote xhcBin,
            "build",
            "-O1",
            "--keep-grin",
            "--keep-lir",
            "--timing-report",
            shellQuote reportPath,
            "--build-root",
            shellQuote bDir,
            shellQuote srcPath,
            "-o",
            shellQuote binPath,
            ">",
            shellQuote compileLog,
            "2>&1"
          ]
  t0 <- getMonotonicTimeNSec
  buildRc <- runCmdExit buildCmd
  t1 <- getMonotonicTimeNSec
  when (buildRc /= 0) $ do
    hPutStrLn stderr ("ERROR: failed to build " ++ name ++ " (" ++ srcPath ++ ")")
    logTxt <- readFile compileLog
    hPutStrLn stderr logTxt
    exitFailure

  reportOk <- fileExist reportPath
  unless reportOk $ do
    hPutStrLn stderr ("ERROR: missing timing report for " ++ name)
    exitFailure
  reportTxt <- readFile reportPath
  unless ("# aihc stage report" `isInfixOf` reportTxt) $ do
    hPutStrLn stderr ("ERROR: invalid timing report header for " ++ name)
    exitFailure

  let compileMs = nsToMs (t1 - t0)

  let targetDir = bDir ++ "/amd64-linux-gnu/Main"
      grinFiles = [targetDir ++ "/plain.grin", targetDir ++ "/cps.grin", targetDir ++ "/gc.grin"]
      lirFile = targetDir ++ "/Main.o.lir"

  grinSizes <- forM grinFiles $ \gf -> do
    ex <- fileExist gf
    unless ex $ do
      hPutStrLn stderr ("ERROR: missing GRIN artifact " ++ gf ++ " for " ++ name)
      exitFailure
    sz <- withFile gf ReadMode hFileSize
    when (sz <= 0) $ do
      hPutStrLn stderr ("ERROR: empty GRIN artifact " ++ gf ++ " for " ++ name)
      exitFailure
    when (bsErasureCheck spec) $ do
      contents <- readFile gf
      forM_ (findLeakedTokens contents) $ \tok -> do
        hPutStrLn stderr ("ERROR: cubical construct '" ++ tok ++ "' leaked into " ++ gf)
        exitFailure
    pure sz

  lirEx <- fileExist lirFile
  unless lirEx $ do
    hPutStrLn stderr ("ERROR: missing LIR artifact " ++ lirFile ++ " for " ++ name)
    exitFailure
  lirBytes <- withFile lirFile ReadMode hFileSize
  when (lirBytes <= 0) $ do
    hPutStrLn stderr ("ERROR: empty LIR artifact " ++ lirFile ++ " for " ++ name)
    exitFailure

  let runOnce = do
        rt0 <- getMonotonicTimeNSec
        rc <- runCmdExit (shellQuote binPath ++ " > " ++ shellQuote outPath)
        rt1 <- getMonotonicTimeNSec
        when (rc /= 0) $ do
          hPutStrLn stderr ("ERROR: benchmark " ++ name ++ " exited with code " ++ show rc)
          exitFailure
        pure (nsToMs (rt1 - rt0))

  runtimeMs <-
    if doTiming
      then do
        forM_ [1 .. warmupRuns] (\_ -> runOnce)
        times <- forM [1 .. timedRuns] (\_ -> runOnce)
        pure (median times)
      else runOnce

  outTxt <- trimEnd <$> readFile outPath
  putStrLn
    ( name
        ++ ": compile="
        ++ showRound1 compileMs
        ++ "ms runtime="
        ++ showRound1 runtimeMs
        ++ "ms grin="
        ++ show (sum grinSizes)
        ++ "B lir="
        ++ show lirBytes
        ++ "B"
    )
  hFlush stdout

  pure
    RunResult
      { rrName = name,
        rrSource = bsSource spec,
        rrCompileMs = compileMs,
        rrRuntimeMs = runtimeMs,
        rrGrinBytes = sum grinSizes,
        rrLirBytes = lirBytes,
        rrErasureCheck = bsErasureCheck spec,
        rrOutput = outTxt
      }

findLeakedTokens :: String -> [String]
findLeakedTokens content =
  let ws = splitWords content
   in [tok | tok <- cubicalLeakTokens, tok `elem` ws]

splitWords :: String -> [String]
splitWords [] = []
splitWords s =
  let s1 = dropWhile (not . isIdentChar) s
   in case s1 of
        [] -> []
        _ ->
          let (w, rest) = span isIdentChar s1
           in w : splitWords rest
  where
    isIdentChar c = isAlphaNum c || c == '_' || c == '\''

trimEnd :: String -> String
trimEnd = reverse . dropWhile isSpace . reverse

showRound1 :: Double -> String
showRound1 x =
  let tenths = round (x * 10.0) :: Integer
      whole = tenths `div` 10
      frac = abs (tenths `mod` 10)
   in show whole ++ "." ++ show frac

verifyCompare :: [Baseline] -> [RunResult] -> IO Bool
verifyCompare baselines results = do
  checks <- forM results $ \rr ->
    case lookupBaseline (rrName rr) baselines of
      Nothing -> do
        hPutStrLn stderr ("FAIL " ++ rrName rr ++ ": missing from baselines.vx")
        pure False
      Just bl -> do
        let outOk = rrOutput rr == blOutput bl
        unless outOk $
          hPutStrLn
            stderr
            ( "FAIL "
                ++ rrName rr
                ++ ": output mismatch\n  expected: "
                ++ show (blOutput bl)
                ++ "\n  actual:   "
                ++ show (rrOutput rr)
            )
        let compileLimit = blCompileMs bl * (1.0 + maxRegressionPct / 100.0)
            runtimeLimit = blRuntimeMs bl * (1.0 + maxRegressionPct / 100.0)
            compileOk = rrCompileMs rr <= compileLimit
            runtimeOk = rrRuntimeMs rr <= runtimeLimit
        unless compileOk $
          hPutStrLn
            stderr
            ( "FAIL "
                ++ rrName rr
                ++ ": compile time regressed >"
                ++ showRound1 maxRegressionPct
                ++ "% (baseline="
                ++ showRound1 (blCompileMs bl)
                ++ "ms, actual="
                ++ showRound1 (rrCompileMs rr)
                ++ "ms)"
            )
        unless runtimeOk $
          hPutStrLn
            stderr
            ( "FAIL "
                ++ rrName rr
                ++ ": runtime regressed >"
                ++ showRound1 maxRegressionPct
                ++ "% (baseline="
                ++ showRound1 (blRuntimeMs bl)
                ++ "ms, actual="
                ++ showRound1 (rrRuntimeMs rr)
                ++ "ms)"
            )
        pure (outOk && compileOk && runtimeOk)
  pure (and checks)

verifyCiDeterministic :: [Baseline] -> [RunResult] -> IO Bool
verifyCiDeterministic baselines results = do
  checks <- forM results $ \rr ->
    case lookupBaseline (rrName rr) baselines of
      Nothing -> do
        hPutStrLn stderr ("FAIL " ++ rrName rr ++ ": missing from baselines.vx")
        pure False
      Just bl -> do
        let outOk = rrOutput rr == blOutput bl
        unless outOk $
          hPutStrLn
            stderr
            ( "FAIL "
                ++ rrName rr
                ++ ": output mismatch\n  expected: "
                ++ show (blOutput bl)
                ++ "\n  actual:   "
                ++ show (rrOutput rr)
            )
        -- Allow up to 25% IR/LIR size growth across minor compiler/store updates
        -- while catching catastrophic code bloat or erasure failures.
        let grinBound = (blGrinBytes bl * 125) `div` 100
            lirBound = (blLirBytes bl * 125) `div` 100
            grinOk = rrGrinBytes rr > 0 && rrGrinBytes rr <= grinBound
            lirOk = rrLirBytes rr > 0 && rrLirBytes rr <= lirBound
        unless grinOk $
          hPutStrLn
            stderr
            ( "FAIL "
                ++ rrName rr
                ++ ": GRIN size out of bounds (baseline="
                ++ show (blGrinBytes bl)
                ++ "B, actual="
                ++ show (rrGrinBytes rr)
                ++ "B)"
            )
        unless lirOk $
          hPutStrLn
            stderr
            ( "FAIL "
                ++ rrName rr
                ++ ": LIR size out of bounds (baseline="
                ++ show (blLirBytes bl)
                ++ "B, actual="
                ++ show (rrLirBytes rr)
                ++ "B)"
            )
        pure (outOk && grinOk && lirOk)
  pure (and checks)

lookupBaseline :: String -> [Baseline] -> Maybe Baseline
lookupBaseline _ [] = Nothing
lookupBaseline name (b : bs)
  | blName b == name = Just b
  | otherwise = lookupBaseline name bs

writeBaselinesVx :: FilePath -> [RunResult] -> IO ()
writeBaselinesVx path results = do
  let header =
        [ "-- XHC Performance Regression Baselines (Vortex format)",
          "schema \"xhc-perf-baselines/1\"",
          "maxRegressionPct " ++ showRound1 maxRegressionPct,
          "warmupRuns " ++ show warmupRuns,
          "timedRuns " ++ show timedRuns,
          ""
        ]
      rows = map formatRow results
  writeFile path (unlines (header ++ rows))
  where
    formatRow rr =
      unwords
        [ "benchmark",
          show (rrName rr),
          "(source " ++ show (rrSource rr) ++ ")",
          "(compileMs " ++ showRound1 (rrCompileMs rr) ++ ")",
          "(runtimeMs " ++ showRound1 (rrRuntimeMs rr) ++ ")",
          "(grinBytes " ++ show (rrGrinBytes rr) ++ ")",
          "(lirBytes " ++ show (rrLirBytes rr) ++ ")",
          "(erasureCheck " ++ show (rrErasureCheck rr) ++ ")",
          "(output " ++ show (rrOutput rr) ++ ")"
        ]

loadBaselinesVx :: FilePath -> IO [Baseline]
loadBaselinesVx path = do
  ex <- fileExist path
  unless ex $ do
    hPutStrLn stderr ("ERROR: missing baselines file: " ++ path)
    exitFailure
  content <- readFile path
  let ls = zip [1 :: Int ..] (lines content)
  concat <$> forM ls parseLine
  where
    parseLine (lineNo, raw) =
      let s = dropWhile isSpace raw
       in if null s || "--" `isPrefixOf` s
            then pure []
            else
              if "benchmark " `isPrefixOf` s
                then case parseBenchmarkLine s of
                  Just b -> pure [b]
                  Nothing -> do
                    hPutStrLn stderr ("ERROR: invalid Vortex benchmark entry at line " ++ show lineNo ++ ": " ++ s)
                    exitFailure
                else pure []

parseBenchmarkLine :: String -> Maybe Baseline
parseBenchmarkLine s = do
  rest0 <- stripPrefix "benchmark " (dropWhile isSpace s)
  (name, rest1) <- readStringLit (dropWhile isSpace rest0)
  fields <- parseFields (dropWhile isSpace rest1)
  src <- lookup "source" fields >>= readMaybe
  compMs <- lookup "compileMs" fields >>= readMaybe
  runMs <- lookup "runtimeMs" fields >>= readMaybe
  grinB <- lookup "grinBytes" fields >>= readMaybe
  lirB <- lookup "lirBytes" fields >>= readMaybe
  erasure <- lookup "erasureCheck" fields >>= readMaybe
  out <- lookup "output" fields >>= readMaybe
  pure
    Baseline
      { blName = name,
        blSource = src,
        blCompileMs = compMs,
        blRuntimeMs = runMs,
        blGrinBytes = grinB,
        blLirBytes = lirB,
        blErasureCheck = erasure,
        blOutput = out
      }

stripPrefix :: String -> String -> Maybe String
stripPrefix [] ys = Just ys
stripPrefix (x : xs) (y : ys)
  | x == y = stripPrefix xs ys
stripPrefix _ _ = Nothing

readStringLit :: String -> Maybe (String, String)
readStringLit s = case reads s of
  [(val, rest)] -> Just (val, rest)
  _ -> Nothing

parseFields :: String -> Maybe [(String, String)]
parseFields [] = Just []
parseFields ('(' : rest) = do
  let (key, afterKey) = span (not . isSpace) (dropWhile isSpace rest)
  (valTok, afterParen) <- readBalanced (dropWhile isSpace afterKey)
  more <- parseFields (dropWhile isSpace afterParen)
  pure ((key, trimEnd valTok) : more)
parseFields _ = Nothing

readBalanced :: String -> Maybe (String, String)
readBalanced = go False False []
  where
    go _ _ _ [] = Nothing
    go False False acc (')' : rest) = Just (reverse acc, rest)
    go False esc acc ('"' : rest) = go True esc ('"' : acc) rest
    go True False acc ('\\' : rest) = go True True ('\\' : acc) rest
    go True True acc (c : rest) = go True False (c : acc) rest
    go True False acc ('"' : rest) = go False False ('"' : acc) rest
    go inStr _ acc (c : rest) = go inStr False (c : acc) rest
