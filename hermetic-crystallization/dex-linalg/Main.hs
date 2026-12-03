module Main where

-- Pure functional linear algebra corresponding to Chapter 3 (Sec 3.1-3.3)
-- and the Dex pure ISA index-typed array calculus (i => Float).

type Vec i = i -> Double
type Mat r c = r -> c -> Double

standardBasis :: Eq i => i -> Vec i
standardBasis k x = if x == k then 1.0 else 0.0

vadd :: Vec i -> Vec i -> Vec i
vadd a b k = a k + b k

vscale :: Double -> Vec i -> Vec i
vscale c a k = c * a k

vnorm :: [i] -> Vec i -> Double
vnorm idx a = sqrt (abs (sum [a k * a k | k <- idx]))

tensorProd :: Vec i -> Vec j -> Vec (i, j)
tensorProd a b (i, j) = a i * b j

identityMat :: Eq i => Mat i i
identityMat r c = if r == c then 1.0 else 0.0

matvec :: [c] -> Mat r c -> Vec c -> Vec r
matvec cols u a r = sum [u r c * a c | c <- cols]

matmul :: [k] -> Mat r k -> Mat k c -> Mat r c
matmul ks u v r c = sum [u r k * v k c | k <- ks]

main :: IO ()
main = do
  let idx2 = [0 :: Int, 1]
      a k = if k == 0 then 3.0 else 4.0
      b k = if k == 0 then 1.0 else -2.0
      e00 = tensorProd (standardBasis False) (standardBasis False)
      e11 = tensorProd (standardBasis True)  (standardBasis True)
      bell = vscale (1.0 / sqrt 2.0) (vadd e00 e11)
      u r c = if r /= c then 1.0 else 0.0
      v r c = if r == 0 && c == 0 then 1.0 else if r == 1 && c == 1 then -1.0 else 0.0
  putStrLn $ "vnorm((3,4)) = " ++ show (vnorm idx2 a)
  putStrLn $ "vadd((3,4),(1,-2)) = (" ++ show (vadd a b 0) ++ ", " ++ show (vadd a b 1) ++ ")"
  putStrLn $ "bell((False,False)) = " ++ show (bell (False, False))
  putStrLn $ "(UV)a[0] = " ++ show (matvec idx2 (matmul idx2 u v) a 0)
  putStrLn $ "U(Va)[0] = " ++ show (matvec idx2 u (matvec idx2 v a) 0)
  putStrLn $ "I_2[0,0] = " ++ show (identityMat (0 :: Int) 0)
