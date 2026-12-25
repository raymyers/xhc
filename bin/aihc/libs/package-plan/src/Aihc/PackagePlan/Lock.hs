-- |
-- Module      : Aihc.PackagePlan.Lock
-- Description : The aihc.lock file
--
-- A lock file records a solved plan so that later builds reuse it instead
-- of solving, and so that the plan survives changes on Hackage. It is TOML
-- with the packages sorted by name, one package per line, so that a diff
-- touches only the packages that changed. The format 1 of an earlier aihc
-- was JSON with the same content. aihc still reads it, because a lock that
-- pins a flag must keep the flag for each compiler release.
--
-- The file holds one assignment per target platform, because conditions on
-- @os@ and @arch@ can change a package's dependencies, and names the
-- emulated compiler release it was solved for: the core-library versions
-- differ between releases, so a lock written for another release is
-- ignored and rewritten.
--
-- Each entry also gives the facts that a build outside aihc, as a Nix
-- build, needs to make the plan without a solve: the SHA-256 digests of the
-- release archive and of the cabal file at the locked revision, and the
-- packages that the entry depends on. These keys are optional. An earlier
-- aihc ignores them, so they do not change the format number.
module Aihc.PackagePlan.Lock
  ( LockFile (..),
    LockProblem (..),
    LockEntry (..),
    LockSource (..),
    lockFileName,
    lockFormatVersion,
    platformKey,
    readLockFile,
    writeLockFile,
    renderLockFile,
    parseLockFile,
    lockEntriesFromSolution,
    lockPreferences,
    lockRecorded,
  )
where

import Aihc.Hackage.Package (Arch, FlagAssignment, OS, PackageName, Version, archName, mkFlagAssignment, mkFlagName, mkPackageName, osName, parseVersionString, showVersion, unFlagAssignment, unFlagName, unPackageName)
import Aihc.PackagePlan.Solver (Assignment (..), CandidateSource (..), Preference (..), Solution)
import Control.Exception (bracket)
import Control.Monad (unless, when, (>=>))
import Data.ByteString qualified as BS
import Data.ByteString.Lazy qualified as BL
import Data.Char (isSpace)
import Data.List (nub, sort, sortOn)
import Data.Map.Strict (Map)
import Data.Map.Strict qualified as Map
import Data.Text (Text)
import Data.Text qualified as T
import Data.Text.Encoding qualified as TE
import System.Directory (doesFileExist, removeFile, renameFile)
import System.FilePath (takeDirectory, takeFileName)
import System.IO (hClose, openBinaryTempFileWithDefaultPermissions)

-- | The file is called @aihc.lock@ wherever it lives.
lockFileName :: FilePath
lockFileName = "aihc.lock"

-- | Bumped on each change to the shape of the file that an earlier aihc
-- cannot read. A new optional key does not change it.
lockFormatVersion :: Int
lockFormatVersion = 2

data LockSource = LockCore | LockHackage | LockLocal
  deriving (Eq, Ord, Show)

data LockEntry = LockEntry
  { lockName :: !PackageName,
    lockVersion :: !Version,
    lockSource :: !LockSource,
    -- | The cabal file revision a Hackage release was solved with.
    lockRevision :: !(Maybe Int),
    -- | Every flag the solver searched or a constraint fixed.
    lockFlags :: !FlagAssignment,
    -- | The hexadecimal SHA-256 digest of the release archive of a Hackage
    -- package, as Hackage serves it.
    lockArchiveDigest :: !(Maybe String),
    -- | The hexadecimal SHA-256 digest of the cabal file of a Hackage
    -- package at the locked revision, as Hackage serves it.
    lockCabalDigest :: !(Maybe String),
    -- | The packages of the plan that this package depends on, with their
    -- canonical names, in name order. 'Nothing' when a lock from an
    -- earlier aihc does not give them.
    lockDepends :: !(Maybe [PackageName])
  }
  deriving (Eq, Show)

data LockFile = LockFile
  { -- | The emulated GHC release, as @ghc-9.12.4@.
    lockCompiler :: !String,
    -- | When the Hackage index the plan was solved against was taken, as
    -- an ISO 8601 timestamp. Informational.
    lockIndexState :: !(Maybe String),
    -- | One assignment per platform key, see 'platformKey'.
    lockPlatforms :: !(Map String [LockEntry])
  }
  deriving (Eq, Show)

-- | The key of a platform in the file, as @linux-x86_64@.
platformKey :: OS -> Arch -> String
platformKey os arch = osName os <> "-" <> archName arch

-- | Why a lock file gives no plan.
newtype LockProblem
  = -- | The file does not parse. This is reported rather than ignored,
    -- since a hand edit that broke it should not silently drop every pin.
    LockInvalid String
  deriving (Eq, Show)

-- | The lock beside a package, if there is one.
readLockFile :: FilePath -> IO (Maybe (Either LockProblem LockFile))
readLockFile path = do
  exists <- doesFileExist path
  if not exists
    then pure Nothing
    -- Read strictly: the file is rewritten right after it is read when the
    -- plan changes, and a lazy read would still hold it open.
    else Just . parseLockFile . BL.fromStrict <$> BS.readFile path

-- | Writing @aihc.lock@ is disabled; Horizon Haskell (@horizon.lock@) owns dependency locking.
writeLockFile :: FilePath -> LockFile -> IO ()
writeLockFile _path _lock = pure ()

-- | Render a lock file (disabled; TOML lockfiles are removed).
renderLockFile :: LockFile -> BL.ByteString
renderLockFile _lock = BL.empty

sourceText :: LockSource -> String
sourceText source =
  case source of
    LockCore -> "core"
    LockHackage -> "hackage"
    LockLocal -> "local"

parseLockFile :: BL.ByteString -> Either LockProblem LockFile
parseLockFile _bytes =
  Left (LockInvalid "TOML lockfiles are removed in xhc; use Horizon horizon.lock")

-- | The entries of one platform from a solution. The function gives the
-- dependencies of a package. The entries have no digests.
lockEntriesFromSolution :: (PackageName -> Assignment -> [PackageName]) -> Solution -> [LockEntry]
lockEntriesFromSolution dependenciesOf solution =
  [ LockEntry
      { lockName = name,
        lockVersion = assignmentVersion assignment,
        lockSource = case assignmentSource assignment of
          CandidateHackage -> LockHackage
          CandidateLocal _ -> LockLocal
          CandidateCore _ -> LockCore,
        lockRevision = case assignmentSource assignment of
          CandidateHackage -> Just (assignmentRevision assignment)
          _ -> Nothing,
        lockFlags = assignmentFlags assignment,
        lockArchiveDigest = Nothing,
        lockCabalDigest = Nothing,
        lockDepends = Just (sort (nub (dependenciesOf name assignment)))
      }
  | (name, assignment) <- Map.toAscList solution
  ]

-- | What the entries of one platform prefer, for a solve that keeps as
-- much of the lock as it can.
lockPreferences :: [LockEntry] -> Map PackageName Preference
lockPreferences entries =
  Map.fromList
    [ (lockName entry, Preference (lockVersion entry) (lockRevision entry) (lockFlags entry))
    | entry <- entries
    ]

-- | The entries of one platform in the form 'Aihc.PackagePlan.Solver.verifySolution' checks.
lockRecorded :: [LockEntry] -> Map PackageName (Version, Maybe Int, FlagAssignment)
lockRecorded entries =
  Map.fromList [(lockName entry, (lockVersion entry, lockRevision entry, lockFlags entry)) | entry <- entries]
