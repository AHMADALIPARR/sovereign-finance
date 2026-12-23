-- SPDX-License-Identifier: AGPL-3.0-only
import Data.Ratio
main :: IO ()
main = do
  ls <- lines <$> getContents
  let rows = [words (map (\c -> if c=='\t' then ' ' else c) l) | l <- drop 1 ls, not (null l)]
      bytes = sum [read (r!!1) :: Integer | r <- rows]
  print (length rows, bytes, 2*bytes, (2*bytes) % 1)
