module Xhc.Cli
  ( main,
    mainWith,
    runCommand,
    buildConfigChange,
  )
where

import Xhc.Cli.ArtifactCache (compilerBuildIdentity)
import Xhc.Cli.Build (runBuildWith)
import Xhc.Cli.BuildTool (withBuildTools)
import Xhc.Cli.BuiltinTool (Hsc2hsLocator, Hsc2hsSource, hsc2hsSourceWithEnvironment, newHsc2hsLocator)
import Xhc.Cli.Cache (runCache)
import Xhc.Cli.Coverage (runCoverage)
import Xhc.Cli.Flatten (runFlatten)
import Xhc.Cli.Install (ModuleCompileConfig (..), runInstallWith)
import Xhc.Cli.Link (runLinkExe)
import Xhc.Cli.Options (BuildOptions (..), Command (..), FlattenOptions (..), InstallOptions (..), NativeSplicePackage, PlanOptions (..), RunOptions (..), SpliceOptions (..), TestOptions (..), parseCommandIO)
import Xhc.Cli.Plan (runPlan)
import Xhc.Cli.Repl (runReplWith)
import Xhc.Cli.Run (runRun)
import Xhc.Cli.Splice (withSandboxedSplices, withSpliceOptions)
import Xhc.Cli.Test (runTest)
import Xhc.Cli.Warning (WarningOptions)
import Xhc.Fc.Equivalence (fcOptDependentStage2Active)
import Xhc.Fc.Normalize (fcDependentStage2Active)
import Xhc.Grin.Gc (grinOptDependentStage2Active)
import Xhc.Hackage.Package (showVersion, unPackageName)
import Xhc.Stage2Flags (xhcStage2DependentActive)
import Xhc.Tc.Solve (tcSolveDependentStage2Active)
import Xhc.Version (xhcVersion)
import Control.Concurrent (myThreadId, throwTo)
import Control.Exception (Exception (..), IOException, asyncExceptionFromException, asyncExceptionToException, displayException, handle, try)
import Control.Monad (forM_, join, void)
import Options.Applicative (Parser, empty)
import System.Exit (ExitCode (..), exitFailure, exitWith)
import System.IO (hPutStrLn, stderr)
import System.Posix.Signals (Handler (..), installHandler, sigTERM)

main :: IO ()
main = mainWith empty

-- | 'main' with more commands. An executable that has more commands than
-- the library gives the parser of these commands. The parser gives the
-- action of the command.
mainWith :: Parser (IO ()) -> IO ()
mainWith commands = handle (\Terminated -> exitWith (ExitFailure 143)) $ do
  stopOnTerminate
  result <- try (join (parseCommandIO commands runCommand)) :: IO (Either IOException ())
  case result of
    Right () -> pure ()
    Left err -> do
      hPutStrLn stderr ("xhc: " <> displayException err)
      exitFailure

-- | Make SIGTERM stop aihc as SIGINT does: the signal becomes an exception
-- in the main thread. Thus, an install that stops publishes the packages
-- that it finished, and the next install does not compile them again. A
-- command such as @timeout@ sends SIGTERM. The exit status is the status
-- of a process that SIGTERM stops.
stopOnTerminate :: IO ()
stopOnTerminate = do
  mainThread <- myThreadId
  void (installHandler sigTERM (Catch (throwTo mainThread Terminated)) Nothing)

-- | The exception that SIGTERM gives to the main thread. It is an
-- asynchronous exception, as the exception of SIGINT is. Thus, code that
-- catches only synchronous errors, such as a request to a build cache,
-- does not catch it, and the program stops.
data Terminated = Terminated
  deriving (Show)

instance Exception Terminated where
  toException = asyncExceptionToException
  fromException = asyncExceptionFromException

runCommand :: Command -> IO ()
runCommand (CmdBuild splices warnings hsc2hs opts) = do
  change <- buildConfigChange splices warnings hsc2hs opts
  runBuildWith change opts
runCommand (CmdCache opts) = runCache opts
runCommand (CmdCoverage opts) = runCoverage opts
runCommand (CmdInstall splices warnings hsc2hs opts) = do
  locator <- hsc2hsLocator hsc2hs (planOffline (installPlanOptions opts))
  warnNativeSplices (spliceNativePackages splices)
  runInstallWith (withBuildTools (withHsc2hs locator . withWarningOptions warnings . withSpliceOptions splices)) opts
runCommand (CmdFlatten splices warnings hsc2hs opts) = do
  locator <- hsc2hsLocator hsc2hs (planOffline (installPlanOptions (flattenInstall opts)))
  warnNativeSplices (spliceNativePackages splices)
  runFlatten (withBuildTools (withHsc2hs locator . withWarningOptions warnings . withSpliceOptions splices)) opts
runCommand (CmdLinkExe opts) = runLinkExe opts
runCommand (CmdPlan opts) = runPlan opts
runCommand (CmdRepl opts) = runReplWith (withBuildTools withSandboxedSplices) opts
runCommand (CmdRun splices warnings hsc2hs opts) = do
  change <- buildConfigChange splices warnings hsc2hs (runBuildOptions opts)
  runRun (show splices <> show warnings <> show hsc2hs) change opts
runCommand CmdVersion = do
  identity <- compilerBuildIdentity
  let depActive = xhcStage2DependentActive && fcDependentStage2Active && fcOptDependentStage2Active && grinOptDependentStage2Active && tcSolveDependentStage2Active
  putStrLn ("xhc " <> xhcVersion)
  putStrLn ("compiler identity: " <> identity)
  putStrLn ("dependent+cubical passes: " <> if depActive then "active (fc-syntax, fc-opt, grin-opt, tc-solve)" else "inactive (stage1-ghc)")
runCommand (CmdTest splices warnings hsc2hs opts) = do
  locator <- hsc2hsLocator hsc2hs (planOffline (testPlanOptions opts))
  warnNativeSplices (spliceNativePackages splices)
  runTest (withBuildTools (withHsc2hs locator . withWarningOptions warnings . withSpliceOptions splices)) opts

-- | The change of the compile config that the options of a build command
-- ask for. The function also warns of splices that have no sandbox.
buildConfigChange :: SpliceOptions -> WarningOptions -> Maybe Hsc2hsSource -> BuildOptions -> IO (ModuleCompileConfig -> ModuleCompileConfig)
buildConfigChange splices warnings hsc2hs opts = do
  locator <- hsc2hsLocator hsc2hs (planOffline (buildPlanOptions opts))
  warnNativeSplices (spliceNativePackages splices)
  pure (withBuildTools (withHsc2hs locator . withWarningOptions warnings . withSpliceOptions splices))

-- | Give the warning flags of the command line to the build.
withWarningOptions :: WarningOptions -> ModuleCompileConfig -> ModuleCompileConfig
withWarningOptions warnings config = config {compileWarningOptions = warnings}

-- | The hsc2hs locator of a command: the @--hsc2hs@ option, or else
-- @XHC_HSC2HS@, and whether the command can use the network.
hsc2hsLocator :: Maybe Hsc2hsSource -> Bool -> IO Hsc2hsLocator
hsc2hsLocator option offline = do
  source <- hsc2hsSourceWithEnvironment option
  newHsc2hsLocator source offline

-- | Give the hsc2hs locator of the command to a build.
withHsc2hs :: Hsc2hsLocator -> ModuleCompileConfig -> ModuleCompileConfig
withHsc2hs locator config = config {compileHsc2hs = locator}

-- | Tell the user that the splices of the packages have no sandbox.
warnNativeSplices :: [NativeSplicePackage] -> IO ()
warnNativeSplices packages =
  forM_ packages $ \(name, version) ->
    hPutStrLn stderr ("warning: --unsafe-disable-th-sandbox runs the Template Haskell splices of " <> unPackageName name <> maybe "" (("-" <>) . showVersion) version <> " as native code with all the access of the user. Use it only for packages that you trust.")
