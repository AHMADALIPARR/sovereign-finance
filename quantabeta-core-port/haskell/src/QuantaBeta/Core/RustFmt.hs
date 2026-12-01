-- Display helpers matching rug's Display for Integer / Rational and sha2 hex.
-- SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
-- Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
module QuantaBeta.Core.RustFmt (showInteger, showRational, sha256Hex) where

import qualified Crypto.Hash.SHA256 as SHA256
import qualified Data.ByteString as BS
import Data.Ratio (numerator, denominator)
import Numeric (showHex)

-- | rug::Integer Display: plain decimal.
showInteger :: Integer -> String
showInteger = show

-- | rug::Rational Display: "num" when den == 1, else "num/den".
showRational :: Rational -> String
showRational r
  | denominator r == 1 = show (numerator r)
  | otherwise          = show (numerator r) ++ "/" ++ show (denominator r)

-- | format!("{:x}", Sha256::digest(s.as_bytes())) for a UTF-8 string.
sha256Hex :: String -> String
sha256Hex s = concatMap byteHex (BS.unpack (SHA256.hash (encodeUtf8 s)))
  where
    byteHex w = let h = showHex w "" in if length h == 1 then '0' : h else h

encodeUtf8 :: String -> BS.ByteString
encodeUtf8 = BS.pack . concatMap enc
  where
    enc c
      | o < 0x80    = [fromIntegral o]
      | o < 0x800   = [fromIntegral (0xC0 + o `div` 64), fromIntegral (0x80 + o `mod` 64)]
      | o < 0x10000 = [ fromIntegral (0xE0 + o `div` 4096)
                      , fromIntegral (0x80 + (o `div` 64) `mod` 64)
                      , fromIntegral (0x80 + o `mod` 64) ]
      | otherwise   = [ fromIntegral (0xF0 + o `div` 262144)
                      , fromIntegral (0x80 + (o `div` 4096) `mod` 64)
                      , fromIntegral (0x80 + (o `div` 64) `mod` 64)
                      , fromIntegral (0x80 + o `mod` 64) ]
      where o = fromEnum c
