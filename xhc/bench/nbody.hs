{-# LANGUAGE BangPatterns #-}
module Main where

import Numeric (showFFloat)

data Vec3 = Vec3 !Double !Double !Double

data Body = Body !Vec3 !Vec3 !Double

piVal :: Double
piVal = 3.14159265358979323

solarMass :: Double
solarMass = 4.0 * piVal * piVal

daysPerYear :: Double
daysPerYear = 365.24

initBodies :: [Body]
initBodies =
  let sun = Body (Vec3 0 0 0) (Vec3 0 0 0) solarMass
      jupiter =
        Body
          (Vec3 4.84143144246472090e+00 (-1.16032004402742839e+00) (-1.03622044471123109e-01))
          (Vec3 (1.66007664274403694e-03 * daysPerYear) (7.69901118419740425e-03 * daysPerYear) (-6.90460016972063023e-05 * daysPerYear))
          (9.54791938424326609e-04 * solarMass)
      saturn =
        Body
          (Vec3 8.34336671824457987e+00 4.12479856412430479e+00 (-4.03523417114321381e-01))
          (Vec3 (-2.76742510726862411e-03 * daysPerYear) (4.99852801234917238e-03 * daysPerYear) (2.30417297573763929e-05 * daysPerYear))
          (2.85885980666130812e-04 * solarMass)
      uranus =
        Body
          (Vec3 1.28943695621391310e+01 (-1.51111514016986312e+01) (-2.23307578892655734e-01))
          (Vec3 (2.96460137564761618e-03 * daysPerYear) (2.37847173959480950e-03 * daysPerYear) (-2.96589568540237556e-05 * daysPerYear))
          (4.36624404335156298e-05 * solarMass)
      neptune =
        Body
          (Vec3 1.53796971148509165e+01 (-2.59193146099879641e+01) 1.79258772950371181e-01)
          (Vec3 (2.68067772490389322e-03 * daysPerYear) (1.62824170038242295e-03 * daysPerYear) (-9.51592254519715870e-05 * daysPerYear))
          (5.15138902046611451e-05 * solarMass)
      rest = [jupiter, saturn, uranus, neptune]
      offset (Body _ (Vec3 vx vy vz) m) (px, py, pz) = (px + vx * m, py + vy * m, pz + vz * m)
      (sx, sy, sz) = foldr offset (0, 0, 0) rest
      sun' = case sun of
        Body p _ m -> Body p (Vec3 (-sx / solarMass) (-sy / solarMass) (-sz / solarMass)) m
   in sun' : rest

energy :: [Body] -> Double
energy bs = go bs 0.0
  where
    go [] !acc = acc
    go (Body (Vec3 x y z) (Vec3 vx vy vz) m : rest) !acc =
      let !ke = 0.5 * m * (vx * vx + vy * vy + vz * vz)
          !pe = pairPE x y z m rest 0.0
       in go rest (acc + ke - pe)
    pairPE _ _ _ _ [] !acc = acc
    pairPE !x !y !z !m (Body (Vec3 x2 y2 z2) _ m2 : rest) !acc =
      let !dx = x - x2
          !dy = y - y2
          !dz = z - z2
          !dist = sqrt (dx * dx + dy * dy + dz * dz)
       in pairPE x y z m rest (acc + (m * m2) / dist)

advance :: Double -> [Body] -> [Body]
advance dt bodies = map step bodies
  where
    step b@(Body (Vec3 x y z) (Vec3 vx vy vz) m) =
      let (vx', vy', vz') = foldl' (accVel x y z) (vx, vy, vz) bodies
       in Body (Vec3 (x + dt * vx') (y + dt * vy') (z + dt * vz')) (Vec3 vx' vy' vz') m
    accVel !x !y !z (!vx, !vy, !vz) (Body (Vec3 x2 y2 z2) _ m2) =
      let !dx = x - x2
          !dy = y - y2
          !dz = z - z2
          !d2 = dx * dx + dy * dy + dz * dz
       in if d2 == 0.0
            then (vx, vy, vz)
            else
              let !mag = dt / (d2 * sqrt d2)
               in (vx - dx * m2 * mag, vy - dy * m2 * mag, vz - dz * m2 * mag)

runN :: Int -> Double -> [Body] -> [Body]
runN 0 _ bs = bs
runN !n dt bs = runN (n - 1) dt (advance dt bs)

main :: IO ()
main = do
  let bs0 = initBodies
      !e0 = energy bs0
      bs1 = runN 200000 0.01 bs0
      !e1 = energy bs1
  putStrLn (showFFloat (Just 9) e0 "")
  putStrLn (showFFloat (Just 9) e1 "")
