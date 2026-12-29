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
        name = "xhc-base-wrapped-${config.packages.xhc.version or "0.6.0.4"}";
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
        pkgs.runCommand "xhc-prebuilt-core-store-${config.packages.xhc.version or "0.6.0.4"}"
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
        name = "xhc-wrapped-${config.packages.xhc.version or "0.6.0.4"}";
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
    in
    {
      packages.default = local.lib.mkForce xhc;
      packages.xhc-prebuilt-core-store = xhcPrebuiltCoreStore;

      checks = {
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
          {-# LANGUAGE DataKinds, DependentTypes, EmptyCase, GADTs, NoTypeFamilies, PolyKinds, StandaloneKindSignatures #-}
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
          mkdir -p "$TMPDIR/cubical-pos" "$TMPDIR/cubical-neg"

          cat > "$TMPDIR/cubical-pos/CubicalQuot.hs" <<'EOF'
          {-# LANGUAGE CubicalTypes, DataKinds, DependentTypes, GADTs, PolyKinds, StandaloneKindSignatures, TypeFamilies #-}
          module Main where

          data (a :: k) :~: (b :: k) where
            Refl :: a :~: a
          infix 4 :~:

          data Nat = Z | S Nat

          data Z = Pos Nat | Neg Nat

          normZ :: Z -> Z
          normZ (Neg Z) = Pos Z
          normZ z       = z

          type family NormZ (z :: Z) :: Z where
            NormZ ('Neg 'Z) = 'Pos 'Z
            NormZ z         = z

          zeroQuot :: NormZ ('Neg 'Z) :~: 'Pos 'Z
          zeroQuot = Refl

          data Q = Frac Int Int

          eqQ :: Q -> Q -> Bool
          eqQ (Frac p1 q1) (Frac p2 q2) = p1 * q2 == p2 * q1

          main :: IO ()
          main = case zeroQuot of
            Refl -> case (normZ (Neg Z), eqQ (Frac 2 2) (Frac 1 1)) of
              (Pos Z, True) -> putStrLn "cubical-quot-ok"
              _             -> putStrLn "unexpected"
          EOF
          cd "$TMPDIR/cubical-pos"
          xhc build --keep-grin CubicalQuot.hs --output cubical-pos
          actual="$(./cubical-pos)"
          test "$actual" = "cubical-quot-ok"
          if grep -rnE '\b(hcomp|transp|PathP|unglue|IsOne)\b' . --include='*.grin'; then
            echo "ERROR: cubical construct leaked into GRIN"
            exit 1
          fi

          cat > "$TMPDIR/cubical-neg/BadQuot.hs" <<'EOF'
          {-# LANGUAGE CubicalTypes, DataKinds, DependentTypes, GADTs, PolyKinds, StandaloneKindSignatures, TypeFamilies #-}
          module Main where

          data (a :: k) :~: (b :: k) where
            Refl :: a :~: a
          infix 4 :~:

          data Nat = Z | S Nat

          data Z = Pos Nat | Neg Nat

          type family NormZ (z :: Z) :: Z where
            NormZ ('Neg 'Z) = 'Pos 'Z
            NormZ z         = z

          badQuot :: NormZ ('Neg ('S 'Z)) :~: 'Pos ('S 'Z)
          badQuot = Refl

          main :: IO ()
          main = putStrLn "should not compile"
          EOF
          cd "$TMPDIR/cubical-neg"
          if xhc build BadQuot.hs --output bad-quot; then
            echo "ERROR: false quotient proof unexpectedly compiled"
            exit 1
          fi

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
