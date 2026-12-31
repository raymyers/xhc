#!/usr/bin/env bash
# Check that xhc rejects false proofs, for the right reason, and accepts good
# ones. Usage: soundness/tests/run.sh [NAME...]   (xhc on PATH, or XHC=...)
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
xhc="${XHC:-xhc}"
mkdir "$work/lib"
cat > "$work/lib/N.hs" <<'X'
{-# LANGUAGE XHC2026, TotalityChecking #-}
module N where
infix 4 :~:
data (a :: k) :~: (b :: k) where { Refl :: a :~: a }
data Nat = Z | S Nat
X
cat > "$work/lib/U.hs" <<'X'
{-# LANGUAGE XHC2026 #-}
module U where
import N
lookupDefault :: a -> a
lookupDefault x = lookupDefault x
clash :: Nat -> Bool
clash n = False
viaClash :: Nat -> Bool
viaClash n = clash n
data Neg = Neg (Neg -> Nat)
X
cat > "$work/lib/V.hs" <<'X'
{-# LANGUAGE XHC2026, TotalityChecking #-}
module V where
import N
data Two = A | B
other :: Two -> Two
other A = B
other B = A
twice :: Nat -> Nat
twice Z = Z
twice (S n) = S (S (twice n))
X
# A module without extensions gives no equations, so op stays as it is in types.
cat > "$work/lib/Plain.hs" <<'X'
module Plain where
import N
op :: Nat -> Nat -> Nat
op a b = Z
flag :: Bool -> Bool
flag b = b
X
cat > "$work/lib/Via.hs" <<'X'
{-# LANGUAGE XHC2026 #-}
module Via where
import N
import Plain
viaOp :: Nat -> Nat -> Nat
viaOp a b = op a b
viaFlag :: Bool -> Bool
viaFlag b = flag b
X
# Split cases.txt into one directory for each case.
awk -v work="$work" '
  /^#/ { next }
  /^=== / { split(substr($0, 5), p, / \| /); d = work "/" p[1]; system("mkdir -p \"" d "\"")
            print p[2] > (d "/want"); close(d "/want"); body = d "/body"; print p[1] >> (work "/names"); next }
  { print >> body }' "$here/cases.txt"
if [ $# -gt 0 ]; then printf '%s\n' "$@" > "$work/names"; fi

one() {
  local d="$work/$1" want log rc
  local ext="XHC2026, TotalityChecking, ViewPatterns"; case "$1" in *+) ext="XHC2026, ViewPatterns";; esac
  { echo "{-# LANGUAGE $ext #-}"; echo "module P where"; echo "import Prelude hiding (otherwise)"
    # The case about its own otherwise must not see the real one.
    [ "$1" = own-otherwise ] || echo "import Prelude (otherwise)"
    echo "import N"; echo "import qualified U"; cat "$d/body"; } > "$d/P.hs"
  printf 'module Main where\nimport P ()\nmain :: IO ()\nmain = putStrLn "built"\n' > "$d/Main.hs"
  (cd "$d" && perl -e 'alarm 60; exec @ARGV' "$xhc" build Main.hs -i . -i "$work/lib" --output out > log 2>&1); rc=$?
  want="$(cat "$d/want")"
  case "$want" in
    accept) if [ $rc = 0 ]; then echo "ok    $1"; else echo "FAIL  $1: rejected: $(grep error: "$d/log" | head -3 | tr "\n" " " | cut -c1-500)"; fi;;
    reject\ *)
      if [ $rc = 0 ]; then echo "FAIL  $1: accepted"
      elif grep -qF -- "${want#reject }" "$d/log"; then echo "ok    $1"
      else echo "FAIL  $1: rejected for another reason: $(grep -m2 error "$d/log" | tr '\n' ' ' | cut -c1-260)"; fi;;
  esac
}
export -f one; export work xhc
# One build first, so the core libraries are in the store.
printf 'main :: IO ()\nmain = pure ()\n' > "$work/W.hs"; (cd "$work" && "$xhc" build W.hs --output w > w.log 2>&1) || { cat "$work/w.log"; exit 1; }
xargs -P 6 -I{} bash -c 'one "$1"' _ {} < "$work/names" | sort > "$work/results"
cat "$work/results"
if grep -q '^FAIL' "$work/results"; then echo "$(grep -c '^FAIL' "$work/results") failed"; exit 1; fi
echo "All $(wc -l < "$work/results" | tr -d ' ') cases passed."
