{-# LANGUAGE BangPatterns #-}
module Main where

import Foreign.Marshal.Alloc (free)
import Foreign.Marshal.Array (mallocArray)
import Foreign.Ptr (Ptr)
import Foreign.Storable (peekElemOff, pokeElemOff)

copyArr :: Int -> Ptr Int -> Ptr Int -> IO ()
copyArr n src dst = go 0
  where
    go !i
      | i >= n = pure ()
      | otherwise = peekElemOff src i >>= pokeElemOff dst i >> go (i + 1)

reversePrefix :: Int -> Ptr Int -> IO ()
reversePrefix k arr = go 0 (k - 1)
  where
    go !lo !hi
      | lo >= hi = pure ()
      | otherwise = do
          !a <- peekElemOff arr lo
          !b <- peekElemOff arr hi
          pokeElemOff arr lo b
          pokeElemOff arr hi a
          go (lo + 1) (hi - 1)

countFlips :: Int -> Ptr Int -> IO Int
countFlips _ perm = do
  !k0 <- peekElemOff perm 0
  if k0 == 0
    then pure 0
    else do
      let loop !flips = do
            !k <- peekElemOff perm 0
            if k == 0
              then pure flips
              else do
                reversePrefix (k + 1) perm
                loop (flips + 1)
      loop 0

rotateLeft :: Int -> Ptr Int -> IO ()
rotateLeft r arr = do
  !first <- peekElemOff arr 0
  let shift !i
        | i >= r = pokeElemOff arr r first
        | otherwise = do
            !next <- peekElemOff arr (i + 1)
            pokeElemOff arr i next
            shift (i + 1)
  shift 0

fannkuch :: Int -> IO (Int, Int)
fannkuch n = do
  perm <- mallocArray n
  perm1 <- mallocArray n
  count <- mallocArray n
  let initLoop !i
        | i >= n = pure ()
        | otherwise = do
            pokeElemOff perm1 i i
            initLoop (i + 1)
  initLoop 0
  let outer !permCount !checksum !maxFlips !r
        | r <= 0 = pure (checksum, maxFlips)
        | otherwise = do
            let decR !r'
                  | r' == 1 = pure ()
                  | otherwise = pokeElemOff count (r' - 1) r' >> decR (r' - 1)
            decR r
            copyArr n perm1 perm
            !flips <- countFlips n perm
            let !maxFlips' = max maxFlips flips
                !checksum' = if even permCount then checksum + flips else checksum - flips
                nextPerm !r'
                  | r' == n = pure (-1)
                  | otherwise = do
                      rotateLeft r' perm1
                      !c <- peekElemOff count r'
                      let !c' = c - 1
                      pokeElemOff count r' c'
                      if c' > 0
                        then pure r'
                        else nextPerm (r' + 1)
            !rNext <- nextPerm 1
            if rNext < 0
              then pure (checksum', maxFlips')
              else outer (permCount + 1) checksum' maxFlips' rNext
  res <- outer 0 0 0 n
  free perm
  free perm1
  free count
  pure res

main :: IO ()
main = do
  (checksum, maxFlips) <- fannkuch 9
  print checksum
  print maxFlips
