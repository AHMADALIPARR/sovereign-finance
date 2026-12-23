-- SPDX-License-Identifier: AGPL-3.0-only
-- Sovereign Finance exact validation: postings "account debitCents creditCents"
-- integer minor units only; Rational sum must be exactly zero net.
import Data.Ratio ((%))
import System.Exit (exitFailure, exitSuccess)
import System.IO (hPutStrLn, stderr)

parseLine :: String -> Maybe (String, Rational, Rational)
parseLine l = case words l of
  [acct, d, c] -> (,,) acct <$> int d <*> int c
  _ -> Nothing
  where
    int s = case reads s of
      [(n, "")] | n >= 0 -> Just (n % 1)
      _ -> Nothing

main :: IO ()
main = do
  ls <- filter (not . null) . lines <$> getContents
  case mapM parseLine ls of
    Nothing -> hPutStrLn stderr "INVALID_POSTING" >> exitFailure
    Just ps
      | null ps -> hPutStrLn stderr "EMPTY_JOURNAL" >> exitFailure
      | sum [d | (_, d, _) <- ps] == sum [c | (_, _, c) <- ps]
          && sum [d | (_, d, _) <- ps] > 0 ->
          putStrLn "SF_VALID" >> exitSuccess
      | otherwise -> hPutStrLn stderr "UNBALANCED" >> exitFailure
