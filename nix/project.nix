local:

{
  perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    let
      xhcBaseWrapped = pkgs.symlinkJoin {
        name = "xhc-base-wrapped-${config.packages.xhc.version or "0.6.2.0"}";
        paths = [ config.packages.xhc ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram "$out/bin/xhc" \
            --prefix PATH : "${
              pkgs.lib.makeBinPath [
                pkgs.llvmPackages.clang
                pkgs.llvmPackages.lld
                pkgs.llvmPackages.bintools
              ]
            }" \
            --set-default XHC_CORE_LIBS_ROOT "${local.inputs.horizon-xhc.packages.${system}.xhc-core-libs}" \
            --set-default LANG C.UTF-8
        '';
      };

      xhcPrebuiltCoreStore =
        pkgs.runCommand "xhc-prebuilt-core-store-${config.packages.xhc.version or "0.6.2.0"}"
          {
            nativeBuildInputs = [ xhcBaseWrapped ];
          }
          ''
            set -euo pipefail
            export HOME="$TMPDIR"
            export XDG_CACHE_HOME="$TMPDIR/cache"
            export XDG_DATA_HOME="$TMPDIR/data"
            unset NIX_CFLAGS_COMPILE NIX_LDFLAGS C_INCLUDE_PATH LIBRARY_PATH PKG_CONFIG_PATH NIX_CC_WRAPPER_TARGET_HOST_x86_64_unknown_linux_gnu || true
            mkdir -p "$out" "$TMPDIR/probe"
            cat > "$TMPDIR/probe/Main.hs" <<'EOF'
            module Main where
            main :: IO ()
            main = putStrLn "ok"
            EOF
            cd "$TMPDIR/probe"
            xhc build --store "$out" -O0 Main.hs --output probe-o0
            xhc build --store "$out" -O1 Main.hs --output probe-o1
          '';

      xhc = pkgs.symlinkJoin {
        name = "xhc-wrapped-${config.packages.xhc.version or "0.6.2.0"}";
        paths = [ config.packages.xhc ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram "$out/bin/xhc" \
            --prefix PATH : "${
              pkgs.lib.makeBinPath [
                pkgs.llvmPackages.clang
                pkgs.llvmPackages.lld
                pkgs.llvmPackages.bintools
              ]
            }" \
            --set-default XHC_CORE_LIBS_ROOT "${local.inputs.horizon-xhc.packages.${system}.xhc-core-libs}" \
            --set-default XHC_READONLY_STORES "${xhcPrebuiltCoreStore}" \
            --set-default LANG C.UTF-8
        '';
      };

      xhcBench =
        pkgs.runCommand "xhc-bench-${config.packages.xhc.version or "0.6.2.0"}"
          {
            nativeBuildInputs = [ xhc ];
          }
          ''
            set -euo pipefail
            export HOME="$TMPDIR"
            export XDG_CACHE_HOME="$TMPDIR/cache"
            export XDG_DATA_HOME="$TMPDIR/data"
            unset NIX_CFLAGS_COMPILE NIX_LDFLAGS C_INCLUDE_PATH LIBRARY_PATH PKG_CONFIG_PATH NIX_CC_WRAPPER_TARGET_HOST_x86_64_unknown_linux_gnu || true
            mkdir -p "$out/bin" "$TMPDIR/bench-build"
            cp "${local.self + "/xhc/bench/RunBench.hs"}" "$TMPDIR/bench-build/RunBench.hs"
            cd "$TMPDIR/bench-build"
            xhc build -O1 RunBench.hs -o "$out/bin/xhc-bench"
          '';
    in
    {
      packages.default = local.lib.mkForce xhc;
      packages.xhc-bench = xhcBench;
      packages.xhc-prebuilt-core-store = xhcPrebuiltCoreStore;

      checks = {
        xhc-perf-regression =
          pkgs.runCommand "xhc-perf-regression"
            {
              nativeBuildInputs = [
                xhc
                xhcBench
              ];
            }
            ''
              set -euo pipefail
              export HOME="$TMPDIR"
              export XDG_CACHE_HOME="$TMPDIR/cache"
              export XDG_DATA_HOME="$TMPDIR/data"
              unset NIX_CFLAGS_COMPILE NIX_LDFLAGS C_INCLUDE_PATH LIBRARY_PATH PKG_CONFIG_PATH NIX_CC_WRAPPER_TARGET_HOST_x86_64_unknown_linux_gnu || true
              xhc-bench --ci-deterministic --xhc xhc --bench-dir "${local.self + "/xhc/bench"}"
              touch "$out"
            '';

        xhc-soundness-audit =
          pkgs.runCommand "xhc-soundness-audit"
            {
              nativeBuildInputs = [ xhc ];
            }
            ''
              set -euo pipefail
              export HOME="$TMPDIR"
              export XDG_CACHE_HOME="$TMPDIR/cache"
              export XDG_DATA_HOME="$TMPDIR/data"
              mkdir -p "$TMPDIR/audit"
              cd "$TMPDIR/audit"

              reject() {
                local name="$1"
                local file="$2"
                if xhc build "$file" -o "$TMPDIR/audit/$name.bin" >"$TMPDIR/audit/$name.log" 2>&1; then
                  echo "SOUNDNESS REGRESSION: $name unexpectedly compiled!"
                  cat "$TMPDIR/audit/$name.log"
                  exit 1
                fi
              }

              cat > D1_plamH.hs <<'EOF'
              {-# LANGUAGE XHC2026 #-}
              module Main where
              import Data.Cubical
              badPath :: Path Int [Int]
              badPath = (\x -> x) (plamH (\_ -> ()))
              main :: IO ()
              main = pure ()
              EOF
              reject D1_plamH D1_plamH.hs

              cat > D2_pappH.hs <<'EOF'
              {-# LANGUAGE XHC2026 #-}
              module Main where
              import Data.Cubical
              data Empty
              bad :: Empty
              bad = pappH (refl :: Path () ()) i0
              main :: IO ()
              main = pure ()
              EOF
              reject D2_pappH D2_pappH.hs

              cat > D3_transp.hs <<'EOF'
              {-# LANGUAGE XHC2026, TypeFamilies #-}
              module Main where
              import Data.Kind (Type)
              import Data.Cubical
              data Empty
              type family F (i :: I) :: Type where
                F 'I0 = ()
                F 'I1 = Empty
              bad :: Empty
              bad = transp @F ()
              main :: IO ()
              main = pure ()
              EOF
              reject D3_transp D3_transp.hs

              cat > C1_syn_negrec.hs <<'EOF'
              {-# LANGUAGE XHC2026, TotalityChecking #-}
              module Main where
              data Empty
              type S = Bad -> Empty
              data Bad = MkBad S
              bad :: Bad -> Empty
              bad (MkBad f) = f (MkBad f)
              main :: IO ()
              main = pure ()
              EOF
              reject C1_syn_negrec C1_syn_negrec.hs

              cat > A2c_nonbool.hs <<'EOF'
              {-# LANGUAGE XHC2026, ProofTactics #-}
              module Main where
              import Data.Cubical
              data Tri = A | B | C
              not :: Tri -> Tri
              not A = B
              not B = C
              not C = A
              lem :: foreach (x :: Tri) -> Path (not (not x)) x
              lem _ = by simp
              main :: IO ()
              main = pure ()
              EOF
              reject A2c_nonbool A2c_nonbool.hs

              cat > E1_row.hs <<'EOF'
              {-# LANGUAGE XHC2026, RowTypes, DataKinds #-}
              module Main where
              import Data.Row
              r :: Rec (RowExtend "x" Int RowEmpty)
              r = extendRecEntry @"x" "x" (42 :: Int) emptyRec
              bad :: [Int]
              bad = projectRecByLabel "x" r
              main :: IO ()
              main = pure ()
              EOF
              reject E1_row E1_row.hs

              cat > F1_linear.hs <<'EOF'
              {-# LANGUAGE LinearTypes #-}
              module Main where
              dup :: a %1 -> (a, a)
              dup x = (x, x)
              main :: IO ()
              main = pure ()
              EOF
              reject F1_linear F1_linear.hs

              cat > F1_drop.hs <<'EOF'
              {-# LANGUAGE LinearTypes #-}
              module Main where
              dropLin :: a %1 -> ()
              dropLin _ = ()
              main :: IO ()
              main = pure ()
              EOF
              reject F1_drop F1_drop.hs

              cat > E2b_decomp.hs <<'EOF'
              {-# LANGUAGE XHC2026, TypeFamilies #-}
              module Main where
              import Data.Kind (Type)
              infix 4 :~:
              data (a :: k) :~: (b :: k) where
                Refl :: a :~: a
              data Nat = Z | S Nat
              type family ConstUnit (n :: Nat) :: Type where
                ConstUnit _ = ()
              lem :: forall (f :: Nat -> Type). (f 'Z :~: f ('S 'Z)) -> ('Z :~: 'S 'Z)
              lem Refl = Refl
              bad :: 'Z :~: 'S 'Z
              bad = lem @ConstUnit Refl
              main :: IO ()
              main = pure ()
              EOF
              reject E2b_decomp E2b_decomp.hs

              cat > D4_mkEquiv.hs <<'EOF'
              {-# LANGUAGE XHC2026 #-}
              module Main where
              import Data.Cubical
              badEquiv :: Equiv () Bool
              badEquiv = MkEquiv (\() -> True) (\_ -> ())
              main :: IO ()
              main = pure ()
              EOF
              reject D4_mkEquiv D4_mkEquiv.hs

              cat > D5b_elimProp.hs <<'EOF'
              {-# LANGUAGE XHC2026 #-}
              module Main where
              import Data.Cubical
              data UnitRel a b = MkUnitRel
              p :: Path (quot True :: Quot Bool UnitRel) (quot False :: Quot Bool UnitRel)
              p = eqSlash MkUnitRel
              badPath :: Path (elimProp (\x -> x) (quot True :: Quot Bool UnitRel)) (elimProp (\x -> x) (quot False :: Quot Bool UnitRel))
              badPath = cong @_ @_ @(elimProp (\x -> x)) p
              main :: IO ()
              main = pure ()
              EOF
              reject D5b_elimProp D5b_elimProp.hs

              cat > A7_peano.hs <<'EOF'
              {-# LANGUAGE XHC2026 #-}
              module Main where
              import Data.Cubical
              data BadNat = Z | S BadNat | Inf
              add :: BadNat -> BadNat -> BadNat
              add Z y = y
              add (S x) y = S (add x y)
              bad :: Path (add 'Inf 'Z) 'Inf
              bad = refl
              main :: IO ()
              main = pure ()
              EOF
              reject A7_peano A7_peano.hs

              cat > PosTacticsLinear.hs <<'EOF'
              {-# LANGUAGE XHC2026, ProofTactics, LinearTypes, DataKinds #-}
              module Main where
              import Data.Cubical

              data Nat = Z | S Nat

              add :: Nat -> Nat -> Nat
              add Z y = y
              add (S x) y = S (add x y)

              le :: Nat -> Nat -> Bool
              le Z _ = True
              le (S _) Z = False
              le (S m) (S n) = le m n

              addComm :: foreach (a :: Nat) -> foreach (b :: Nat) -> Path (add a b) (add b a)
              addComm _ _ = by ring

              leRefl :: foreach (a :: Nat) -> Path (le a a) 'True
              leRefl _ = by lia

              bnot :: Bool -> Bool
              bnot True = False
              bnot False = True

              notInvol :: foreach (b :: Bool) -> Path (bnot (bnot b)) b
              notInvol _ = by simp

              idLin :: a %1 -> a
              idLin x = x

              swapLin :: (a, b) %1 -> (b, a)
              swapLin (a, b) = (b, a)

              main :: IO ()
              main = print (fst (swapLin (idLin (1 :: Int, 2 :: Int))))
              EOF
              xhc build PosTacticsLinear.hs -o pos-tactics-linear
              test "$(./pos-tactics-linear)" = "2"

              touch "$out"
            '';
        xhc-smoke = pkgs.runCommand "xhc-smoke" { nativeBuildInputs = [ xhc ]; } ''
          set -euo pipefail
          export HOME="$TMPDIR"
          export XDG_CACHE_HOME="$TMPDIR/cache"
          export XDG_DATA_HOME="$TMPDIR/data"
          mkdir -p "$TMPDIR/src"
          cat > "$TMPDIR/src/Main.hs" <<'EOF'
          module Main where

          main :: IO ()
          main = putStrLn "hello from xhc"
          EOF
          cd "$TMPDIR/src"
          xhc build Main.hs --output hello
          actual="$(./hello)"
          test "$actual" = "hello from xhc"
          touch "$out"
        '';

        xhc-dependent-smoke = pkgs.runCommand "xhc-dependent-smoke" { nativeBuildInputs = [ xhc ]; } ''
          set -euo pipefail
          export HOME="$TMPDIR"
          export XDG_CACHE_HOME="$TMPDIR/cache"
          export XDG_DATA_HOME="$TMPDIR/data"
          mkdir -p "$TMPDIR/pos-rbac" "$TMPDIR/pos-vec" "$TMPDIR/neg-rbac" "$TMPDIR/neg-vec" "$TMPDIR/neg-refl"

          cat > "$TMPDIR/pos-rbac/AccessProof.hs" <<'EOF'
          {-# LANGUAGE DataKinds, EmptyCase, GADTs, NoTypeFamilies, PolyKinds, StandaloneKindSignatures, XHC2026 #-}
          module Main where

          data (a :: k) :~: (b :: k) where
            Refl :: a :~: a
          infix 4 :~:

          data Role = Guest | Developer | Maintainer | Owner

          canWrite :: Role -> Bool
          canWrite Guest      = False
          canWrite Developer  = True
          canWrite Maintainer = True
          canWrite Owner      = True

          canAdmin :: Role -> Bool
          canAdmin Guest      = False
          canAdmin Developer  = False
          canAdmin Maintainer = True
          canAdmin Owner      = True

          adminCanAlwaysWrite ::
            foreach (r :: Role) ->
            canAdmin r :~: 'True ->
            canWrite r :~: 'True
          adminCanAlwaysWrite Guest      eq   = case eq of {}
          adminCanAlwaysWrite Developer  eq   = case eq of {}
          adminCanAlwaysWrite Maintainer Refl = Refl
          adminCanAlwaysWrite Owner      Refl = Refl

          main :: IO ()
          main = case adminCanAlwaysWrite Owner Refl of
            Refl -> putStrLn "rbac-ok"
          EOF
          cd "$TMPDIR/pos-rbac"
          xhc build AccessProof.hs --output dep-rbac
          actual_rbac="$(./dep-rbac)"
          test "$actual_rbac" = "rbac-ok"

          cat > "$TMPDIR/pos-vec/Vec.hs" <<'EOF'
          {-# LANGUAGE DataKinds, DependentTypes, GADTs, PolyKinds, StandaloneKindSignatures, TypeFamilies #-}
          module Main where

          import Data.Kind (Type)

          data Nat = Z | S Nat

          type family Add (m :: Nat) (n :: Nat) :: Nat where
            Add 'Z     n = n
            Add ('S m) n = 'S (Add m n)

          data Vec (n :: Nat) (a :: Type) where
            VNil  :: Vec 'Z a
            VCons :: a -> Vec n a -> Vec ('S n) a

          data Fin (n :: Nat) where
            FZ :: Fin ('S n)
            FS :: Fin n -> Fin ('S n)

          vappend :: Vec m a -> Vec n a -> Vec (Add m n) a
          vappend VNil         ys = ys
          vappend (VCons x xs) ys = VCons x (vappend xs ys)

          index :: Fin n -> Vec n a -> a
          index FZ     (VCons x _)  = x
          index (FS i) (VCons _ xs) = index i xs

          main :: IO ()
          main = do
            let xs = VCons "alpha" (VCons "beta" VNil)
                ys = VCons "gamma" VNil
            putStrLn (index (FS (FS FZ)) (vappend xs ys))
          EOF
          cd "$TMPDIR/pos-vec"
          xhc build Vec.hs --output dep-vec
          actual_vec="$(./dep-vec)"
          test "$actual_vec" = "gamma"

          cat > "$TMPDIR/neg-rbac/BadAccessProof.hs" <<'EOF'
          {-# LANGUAGE DataKinds, DependentTypes, EmptyCase, GADTs, NoTypeFamilies, PolyKinds, StandaloneKindSignatures #-}
          module Main where

          data (a :: k) :~: (b :: k) where
            Refl :: a :~: a
          infix 4 :~:

          data Role = Guest | Developer | Maintainer | Owner

          canWrite :: Role -> Bool
          canWrite Guest      = False
          canWrite Developer  = True
          canWrite Maintainer = False
          canWrite Owner      = True

          canAdmin :: Role -> Bool
          canAdmin Guest      = False
          canAdmin Developer  = False
          canAdmin Maintainer = True
          canAdmin Owner      = True

          adminCanAlwaysWrite ::
            foreach (r :: Role) ->
            canAdmin r :~: 'True ->
            canWrite r :~: 'True
          adminCanAlwaysWrite Guest      eq   = case eq of {}
          adminCanAlwaysWrite Developer  eq   = case eq of {}
          adminCanAlwaysWrite Maintainer Refl = Refl
          adminCanAlwaysWrite Owner      Refl = Refl

          main :: IO ()
          main = putStrLn "should not compile"
          EOF
          cd "$TMPDIR/neg-rbac"
          if xhc build BadAccessProof.hs --output bad-rbac; then
            echo "ERROR: broken RBAC proof unexpectedly compiled"
            exit 1
          fi

          cat > "$TMPDIR/neg-vec/OutOfBounds.hs" <<'EOF'
          {-# LANGUAGE DataKinds, DependentTypes, GADTs, PolyKinds, StandaloneKindSignatures #-}
          module Main where

          import Data.Kind (Type)

          data Nat = Z | S Nat

          data Vec (n :: Nat) (a :: Type) where
            VNil  :: Vec 'Z a
            VCons :: a -> Vec n a -> Vec ('S n) a

          data Fin (n :: Nat) where
            FZ :: Fin ('S n)
            FS :: Fin n -> Fin ('S n)

          index :: Fin n -> Vec n a -> a
          index FZ     (VCons x _)  = x
          index (FS i) (VCons _ xs) = index i xs

          main :: IO ()
          main = do
            let xs = VCons "alpha" (VCons "beta" VNil)
            putStrLn (index (FS (FS FZ)) xs)
          EOF
          cd "$TMPDIR/neg-vec"
          if xhc build OutOfBounds.hs --output bad-oob; then
            echo "ERROR: out-of-bounds Fin index unexpectedly compiled"
            exit 1
          fi

          cat > "$TMPDIR/neg-refl/BadRefl.hs" <<'EOF'
          {-# LANGUAGE DependentTypes, DataKinds, GADTs, PolyKinds #-}
          module Main where

          data PropEq (a :: k) (b :: k) where
            Refl :: PropEq x x

          bad :: PropEq 'True 'False
          bad = Refl

          main :: IO ()
          main = putStrLn "should not compile"
          EOF
          cd "$TMPDIR/neg-refl"
          if xhc build BadRefl.hs --output bad-refl; then
            echo "ERROR: false Refl unexpectedly compiled"
            exit 1
          fi

          touch "$out"
        '';

        xhc-cubical-smoke = pkgs.runCommand "xhc-cubical-smoke" { nativeBuildInputs = [ xhc ]; } ''
          set -euo pipefail
          export HOME="$TMPDIR"
          export XDG_CACHE_HOME="$TMPDIR/cache"
          export XDG_DATA_HOME="$TMPDIR/data"
          mkdir -p "$TMPDIR/funext" "$TMPDIR/univalence" "$TMPDIR/quotient" "$TMPDIR/hit-zq" "$TMPDIR/bad-boundary" "$TMPDIR/bad-recset"

          cat > "$TMPDIR/funext/FunExtPath.hs" <<'EOF'
          {-# LANGUAGE CubicalTypes, DataKinds, DependentTypes #-}
          module Main where

          import Data.Cubical

          data Quote = Quote

          pRefl :: Path 'Quote 'Quote
          pRefl = refl

          pSym :: Path 'Quote 'Quote
          pSym = sym pRefl

          pTrans :: Path 'Quote 'Quote
          pTrans = trans pRefl pSym

          idBool :: Bool -> Bool
          idBool False = False
          idBool True = True

          idBool2 :: Bool -> Bool
          idBool2 False = False
          idBool2 True = True

          pw :: foreach (x :: Bool) -> Path (idBool x :: Bool) (idBool2 x :: Bool)
          pw False = refl
          pw True = refl

          fExt :: Path idBool idBool2
          fExt = funext pw

          diagPath :: Path 'I0 'I1
          diagPath = plamH (\i -> i)

          main :: IO ()
          main = do
            let _ = (pTrans, fExt, diagPath)
            putStrLn "path-proof-ok"
          EOF
          cd "$TMPDIR/funext"
          xhc build --keep-grin FunExtPath.hs --output funext-bin
          test "$(./funext-bin)" = "path-proof-ok"
          if grep -rnE '\b(hcomp|transp|PathP|Path|plam|plamH|papp|pappH|funext|ua|eqSlash|recSet|Quot)\b' . --include='*.grin'; then
            echo "ERROR: cubical construct leaked into GRIN (FunExtPath)"
            exit 1
          fi

          cat > "$TMPDIR/univalence/UnivalenceTransport.hs" <<'EOF'
          {-# LANGUAGE CubicalTypes, DataKinds, DependentTypes, NoImplicitPrelude #-}
          module Main where

          import Data.Cubical
          import Prelude (Bool (..), IO, print)

          data Bit = B0 | B1

          bitToBool :: Bit -> Bool
          bitToBool B0 = False
          bitToBool B1 = True

          boolToBit :: Bool -> Bit
          boolToBit False = B0
          boolToBit True = B1

          sec :: foreach (y :: Bool) -> Path (bitToBool (boolToBit y)) y
          sec False = refl
          sec True = refl

          ret :: foreach (x :: Bit) -> Path (boolToBit (bitToBool x)) x
          ret B0 = refl
          ret B1 = refl

          bitBoolEquiv :: Equiv Bit Bool
          bitBoolEquiv = mkEquiv bitToBool boolToBit sec ret

          main :: IO ()
          main = print (transport (ua bitBoolEquiv) B1)
          EOF
          cd "$TMPDIR/univalence"
          xhc build --keep-grin UnivalenceTransport.hs --output univalence-bin
          test "$(./univalence-bin)" = "True"
          if grep -rnE '\b(hcomp|transp|PathP|Path|plam|plamH|papp|pappH|funext|ua|eqSlash|recSet|Quot)\b' . --include='*.grin'; then
            echo "ERROR: cubical construct leaked into GRIN (UnivalenceTransport)"
            exit 1
          fi

          cat > "$TMPDIR/quotient/QuotientHit.hs" <<'EOF'
          {-# LANGUAGE CubicalTypes, DataKinds, DependentTypes, GADTs #-}
          module Main where

          import Prelude hiding (quot)
          import Data.Cubical

          data SignedZero = PosZ | NegZ
            deriving (Eq, Show)

          data ZeroRel a b where
            MkZeroRel :: ZeroRel 'PosZ 'NegZ

          constPos :: SignedZero -> SignedZero
          constPos PosZ = PosZ
          constPos NegZ = PosZ

          q :: Quot SignedZero ZeroRel
          q = quot NegZ

          qPath :: Path (quot PosZ :: Quot SignedZero ZeroRel) (quot NegZ :: Quot SignedZero ZeroRel)
          qPath = eqSlash MkZeroRel

          constResp :: foreach (x :: SignedZero) -> foreach (y :: SignedZero) -> ZeroRel x y -> Path (constPos x :: SignedZero) (constPos y :: SignedZero)
          constResp PosZ NegZ MkZeroRel = refl

          main :: IO ()
          main = print (recSet constPos constResp q == PosZ)
          EOF
          cd "$TMPDIR/quotient"
          xhc build --keep-grin QuotientHit.hs --output quotient-bin
          test "$(./quotient-bin)" = "True"
          if grep -rnE '\b(hcomp|transp|PathP|Path|plam|plamH|papp|pappH|funext|ua|eqSlash|recSet|Quot)\b' . --include='*.grin'; then
            echo "ERROR: cubical construct leaked into GRIN (QuotientHit)"
            exit 1
          fi

          cat > "$TMPDIR/hit-zq/HitZq.hs" <<'EOF'
          {-# LANGUAGE CubicalTypes, DataKinds, DependentTypes, GADTs, PolyKinds, StandaloneKindSignatures #-}
          module Main where

          import Data.Cubical (I (..), i0, i1, Path, Equiv, mkEquiv, refl, ua, transport)
          import Data.Cubical.Z (Z (..), Nat (..), normZ, zeroPath)
          import Data.Cubical.Q (Q (..), PosInt (..), eqQ)
          import qualified Data.Cubical.SetQuot as SQ

          hit SignedZero where
            PosZero :: SignedZero
            NegZero :: SignedZero
            SignedZeroEq :: I -> SignedZero

          normSigned :: SignedZero -> Bool
          normSigned PosZero          = True
          normSigned NegZero          = True
          normSigned (SignedZeroEq _) = True

          flipBool :: Bool -> Bool
          flipBool True  = False
          flipBool False = True

          flipInv :: foreach (b :: Bool) -> Path (flipBool (flipBool b)) b
          flipInv True  = refl
          flipInv False = refl

          notEquiv :: Equiv Bool Bool
          notEquiv = mkEquiv flipBool flipBool flipInv flipInv

          main :: IO ()
          main = do
            let flipped = transport (ua notEquiv) True
                zOk     = normZ (ZeroEq i0) == Pos ZeroNat
                qOk     = eqQ (Frac 2 (PosS Pos1)) (Frac 1 Pos1)
                sOk     = SQ.elemQuot (2 :: Int) (SQ.unionQuot (SQ.quot [1, 2]) (SQ.quot [2, 3]))
                hOk     = normSigned (SignedZeroEq i0) && normSigned (SignedZeroEq i1)
                _       = zeroPath
            if not flipped && zOk && qOk && sOk && hOk
              then putStrLn "hit-zq-ok"
              else putStrLn "unexpected"
          EOF
          cd "$TMPDIR/hit-zq"
          xhc build --keep-grin HitZq.hs --output hit-zq-bin
          test "$(./hit-zq-bin)" = "hit-zq-ok"
          if grep -rnE '\b(hcomp|transp|PathP|Path|plam|plamH|papp|pappH|funext|ua|eqSlash|recSet|Quot)\b' . --include='*.grin'; then
            echo "ERROR: cubical construct leaked into GRIN (HitZq)"
            exit 1
          fi

          cat > "$TMPDIR/bad-boundary/BadBoundary.hs" <<'EOF'
          {-# LANGUAGE CubicalTypes, DataKinds, DependentTypes, NoImplicitPrelude #-}
          module Main where

          import Data.Cubical
          import Prelude (IO, putStrLn)

          bad :: Path 'I0 'I0
          bad = plamH (\i -> negI i)

          main :: IO ()
          main = putStrLn "should not compile"
          EOF
          cd "$TMPDIR/bad-boundary"
          if xhc build BadBoundary.hs --output bad-boundary > bad-boundary.log 2>&1; then
            echo "ERROR: invalid plamH boundary unexpectedly compiled"
            exit 1
          fi
          grep -q "Cubical path boundary mismatch" bad-boundary.log

          cat > "$TMPDIR/bad-recset/BadRecSet.hs" <<'EOF'
          {-# LANGUAGE CubicalTypes, DataKinds, DependentTypes, GADTs #-}
          module Main where

          import Prelude hiding (quot)
          import Data.Cubical

          data SignedZero = PosZ | NegZ
            deriving (Eq, Show)

          data ZeroRel a b where
            MkZeroRel :: ZeroRel 'PosZ 'NegZ

          main :: IO ()
          main = print (recSet (\x -> x) (\x y r -> refl) (quot NegZ :: Quot SignedZero ZeroRel) == PosZ)
          EOF
          cd "$TMPDIR/bad-recset"
          if xhc build BadRecSet.hs --output bad-recset > bad-recset.log 2>&1; then
            echo "ERROR: invalid recSet coherence unexpectedly compiled"
            exit 1
          fi
          grep -q "recSet coherence error" bad-recset.log

          touch "$out"
        '';

        xhc-self-host-smoke = pkgs.runCommand "xhc-self-host-smoke" { nativeBuildInputs = [ xhc ]; } ''
          set -euo pipefail
          export HOME="$TMPDIR"
          export XDG_CACHE_HOME="$TMPDIR/cache"
          export XDG_DATA_HOME="$TMPDIR/data"
          mkdir -p "$TMPDIR/selfhost"

          cat > "$TMPDIR/selfhost/Main.hs" <<'EOF'
          {-# LANGUAGE CubicalTypes, DependentTypes, DataKinds, GADTs, PolyKinds, TypeFamilies #-}
          module Main where

          data PropEq (a :: k) (b :: k) where
            Refl :: PropEq x x

          data Nat = Z | S Nat

          type family AddN (a :: Nat) (b :: Nat) :: Nat where
            AddN 'Z y = y
            AddN ('S x) y = 'S (AddN x y)

          addN :: Nat -> Nat -> Nat
          addN Z y = y
          addN (S x) y = S (addN x y)

          main :: IO ()
          main = case (Refl :: PropEq (AddN ('S 'Z) ('S 'Z)) ('S ('S 'Z))) of
            Refl -> case addN (S Z) (S Z) of
              S (S Z) -> putStrLn "xhc 0.4.0.0 self-host ok"
              _ -> putStrLn "unexpected"
          EOF
          cd "$TMPDIR/selfhost"
          xhc build -O1 --keep-grin Main.hs --output selfhost-bin
          actual="$(./selfhost-bin)"
          test "$actual" = "xhc 0.4.0.0 self-host ok"

          touch "$out"
        '';

        xhc-nixlab-dependent-smoke =
          pkgs.runCommand "xhc-nixlab-dependent-smoke" { nativeBuildInputs = [ xhc ]; }
            ''
              set -euo pipefail
              export HOME="$TMPDIR"
              export XDG_CACHE_HOME="$TMPDIR/cache"
              export XDG_DATA_HOME="$TMPDIR/data"
              mkdir -p "$TMPDIR/nixlab-dep"

              cat > "$TMPDIR/nixlab-dep/Main.hs" <<'EOF'
              {-# LANGUAGE DataKinds, DependentTypes, EmptyCase, GADTs, LambdaCase, NoTypeFamilies, PolyKinds, StandaloneKindSignatures #-}
              module Main where

              import Data.Kind (Type)

              data (a :: k) :~: (b :: k) where
                Refl :: a :~: a
              infix 4 :~:

              data Role = Guest | Reporter | Developer | Maintainer | Owner

              roleCanRead :: Role -> Bool
              roleCanRead Guest = True
              roleCanRead Reporter = True
              roleCanRead Developer = True
              roleCanRead Maintainer = True
              roleCanRead Owner = True

              roleCanWrite :: Role -> Bool
              roleCanWrite Guest = False
              roleCanWrite Reporter = False
              roleCanWrite Developer = True
              roleCanWrite Maintainer = True
              roleCanWrite Owner = True

              roleCanAdmin :: Role -> Bool
              roleCanAdmin Guest = False
              roleCanAdmin Reporter = False
              roleCanAdmin Developer = False
              roleCanAdmin Maintainer = True
              roleCanAdmin Owner = True

              adminRoleCanAlwaysWrite ::
                foreach (r :: Role) ->
                roleCanAdmin r :~: 'True ->
                roleCanWrite r :~: 'True
              adminRoleCanAlwaysWrite Guest eq = case eq of {}
              adminRoleCanAlwaysWrite Reporter eq = case eq of {}
              adminRoleCanAlwaysWrite Developer eq = case eq of {}
              adminRoleCanAlwaysWrite Maintainer Refl = Refl
              adminRoleCanAlwaysWrite Owner Refl = Refl

              data PlanPhase = PlanQueued | PlanClaimed | PlanDone
              data StopSignal = NoStop | StopRunner

              pairSnd :: (a, b) -> b
              pairSnd (_, b) = b

              cancelPlanTransition :: PlanPhase -> (PlanPhase, StopSignal)
              cancelPlanTransition PlanQueued = (PlanDone, NoStop)
              cancelPlanTransition PlanClaimed = (PlanDone, StopRunner)
              cancelPlanTransition PlanDone = (PlanDone, NoStop)

              acknowledgeCancel :: StopSignal -> StopSignal
              acknowledgeCancel NoStop = NoStop
              acknowledgeCancel StopRunner = NoStop

              propCancelQueued :: cancelPlanTransition 'PlanQueued :~: '( 'PlanDone, 'NoStop)
              propCancelQueued = Refl

              propAckCancel :: acknowledgeCancel (pairSnd (cancelPlanTransition 'PlanClaimed)) :~: 'NoStop
              propAckCancel = Refl

              main :: IO ()
              main = case (adminRoleCanAlwaysWrite Owner Refl, propCancelQueued, propAckCancel) of
                (Refl, Refl, Refl) -> putStrLn "nixlab dependent ok"
              EOF
              cd "$TMPDIR/nixlab-dep"
              xhc build Main.hs --output nixlab-dep-bin
              actual="$(./nixlab-dep-bin)"
              test "$actual" = "nixlab dependent ok"

              touch "$out"
            '';

        xhc-android-arm64-smoke =
          pkgs.runCommand "xhc-android-arm64-smoke"
            {
              nativeBuildInputs = [
                xhc
                pkgs.llvmPackages.clang-unwrapped
                pkgs.llvmPackages.bintools
                pkgs.zip
              ];
            }
            ''
              set -euo pipefail
              export HOME="$TMPDIR"
              export XDG_CACHE_HOME="$TMPDIR/cache"
              export XDG_DATA_HOME="$TMPDIR/data"
              mkdir -p "$TMPDIR/android-sysroot/usr/include/android" "$TMPDIR/android-smoke/lib/arm64-v8a"
              cp -rs "${pkgs.pkgsCross.aarch64-multiplatform.stdenv.cc.libc.dev}/include/." "$TMPDIR/android-sysroot/usr/include/"
              chmod -R u+w "$TMPDIR/android-sysroot/usr/include"
              cat > "$TMPDIR/android-sysroot/usr/include/android/log.h" <<'EOF'
              #pragma once
              typedef enum android_LogPriority { ANDROID_LOG_INFO = 4, ANDROID_LOG_ERROR = 6, ANDROID_LOG_FATAL = 7 } android_LogPriority;
              int __android_log_print(int prio, const char *tag, const char *fmt, ...);
              EOF
              export XHC_ANDROID_CLANG="${pkgs.llvmPackages.clang-unwrapped}/bin/clang"
              export XHC_ANDROID_SYSROOT="$TMPDIR/android-sysroot"

              cat > "$TMPDIR/android-smoke/Main.hs" <<'EOF'
              module Main where

              foreign export ccall "Java_net_openfp_xhc_Smoke_answer"
                answer :: Int -> Int

              answer :: Int -> Int
              answer x = x + 42

              main :: IO ()
              main = pure ()
              EOF
              cd "$TMPDIR/android-smoke"
              xhc build --target android-arm64 --no-link Main.hs --output android-smoke-bundle
              obj="$(find . -name '*.o' | head -n 1)"
              test -n "$obj"
              llvm-readelf -h "$obj" > "$TMPDIR/obj-elf.txt"
              grep -q "AArch64" "$TMPDIR/obj-elf.txt"
              ld.lld -shared -o lib/arm64-v8a/libxhc_smoke.so "$obj"
              llvm-readelf -h lib/arm64-v8a/libxhc_smoke.so > "$TMPDIR/so-elf.txt"
              grep -q "DYN (Shared object file)" "$TMPDIR/so-elf.txt"
              grep -q "AArch64" "$TMPDIR/so-elf.txt"
              printf '<manifest package="net.openfp.xhc.smoke"/>\n' > AndroidManifest.xml
              zip -q smoke-unaligned.apk AndroidManifest.xml lib/arm64-v8a/libxhc_smoke.so
              test -s smoke-unaligned.apk

              touch "$out"
            '';
      };
    };
}
