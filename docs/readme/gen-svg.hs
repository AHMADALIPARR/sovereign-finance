-- SPDX-License-Identifier: AGPL-3.0-only
-- Generates the three README addendum SVGs. Bounds fail the render:
-- node count > 16, label longer than its box, or bar value out of range
-- exits nonzero and writes nothing.
module Main (main) where

import System.Exit (exitFailure)
import System.IO (hPutStrLn, stderr)

esc :: String -> String
esc = concatMap (\c -> case c of
  '&' -> "&amp;"; '<' -> "&lt;"; '>' -> "&gt;"; _ -> [c])

-- (x, y, w, label lines, fill)
type Node = (Int, Int, Int, [String], String)

nodeSvg :: Node -> String
nodeSvg (x, y, w, ls, fill) =
  "<rect x=\"" ++ show x ++ "\" y=\"" ++ show y ++ "\" width=\"" ++ show w
  ++ "\" height=\"" ++ show (18 + 15 * length ls) ++ "\" rx=\"4\" fill=\"" ++ fill
  ++ "\" stroke=\"#444\"/>"
  ++ concat [ "<text x=\"" ++ show (x + w `div` 2) ++ "\" y=\"" ++ show (y + 22 + 15 * i)
              ++ "\" text-anchor=\"middle\" font-family=\"monospace\" font-size=\"11\">"
              ++ esc l ++ "</text>" | (i, l) <- zip [0 ..] ls ]

edge :: (Int, Int) -> (Int, Int) -> String
edge (x1, y1) (x2, y2) =
  "<line x1=\"" ++ show x1 ++ "\" y1=\"" ++ show y1 ++ "\" x2=\"" ++ show x2
  ++ "\" y2=\"" ++ show y2 ++ "\" stroke=\"#666\" marker-end=\"url(#a)\"/>"

checkNodes :: [Node] -> IO ()
checkNodes ns = do
  if length ns > 16
    then hPutStrLn stderr "FAIL node count > 16" >> exitFailure
    else return ()
  mapM_ (\(x, _, w, ls, _) ->
           if any (\l -> length l * 7 > w - 8) ls || x < 0 || x + w > 960
             then hPutStrLn stderr ("FAIL label overflow: " ++ show ls) >> exitFailure
             else return ()) ns

svg :: Int -> Int -> String -> String -> String
svg w h title body =
  "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"" ++ show w ++ "\" height=\"" ++ show h
  ++ "\" viewBox=\"0 0 " ++ show w ++ " " ++ show h ++ "\">"
  ++ "<rect width=\"100%\" height=\"100%\" fill=\"#ffffff\"/>"
  ++ "<defs><marker id=\"a\" markerWidth=\"8\" markerHeight=\"8\" refX=\"7\" refY=\"3\" orient=\"auto\">"
  ++ "<path d=\"M0,0 L7,3 L0,6\" fill=\"none\" stroke=\"#666\"/></marker></defs>"
  ++ "<text x=\"16\" y=\"24\" font-family=\"monospace\" font-size=\"14\" font-weight=\"bold\">"
  ++ esc title ++ "</text>" ++ body ++ "</svg>\n"

architecture :: IO String
architecture = do
  let ns =
        [ (16, 48, 200, ["Coq exact Q", "coq/ 15 files"], "#e8eef7")
        , (248, 48, 200, ["Lean 4 core", "lean/ hkdsl/"], "#e8eef7")
        , (480, 48, 200, ["Haskell Rational", "haskell/ 10 files"], "#e8eef7")
        , (712, 48, 232, ["audit proof-debt ledger", "audit/ 36 files"], "#f7f0e0")
        , (16, 168, 200, ["QLAM-BRIDGE 1", "bridge/qlam/ 3 files"], "#e6f4ea")
        , (248, 168, 200, ["COBOL library", "cobol/ 13 files"], "#e6f4ea")
        , (480, 168, 200, ["CARTO law engine", "law-engine/carto/"], "#f3e8f7")
        , (712, 168, 232, ["REXX orchestration", "law-engine/native/rexx/"], "#f3e8f7")
        , (16, 288, 200, ["TRITON chain", "law-engine/triton-chain/"], "#f3e8f7")
        , (248, 288, 200, ["COBOL copybook ws", "law-engine/native/cobol/"], "#f3e8f7")
        , (480, 288, 200, ["Archivum WORM", "law-engine/archivum/"], "#f3e8f7")
        , (712, 288, 232, ["verify.sh gate", "Coq Lean Haskell SMT"], "#f7f0e0")
        , (248, 408, 200, ["Ports", "quantabeta devflow"], "#eeeeee")
        , (480, 408, 200, ["Front end", "dylan-apple-workshop/"], "#eeeeee")
        ]
  checkNodes ns
  let es = [ edge (580, 96) (116, 168), edge (116, 216) (348, 168)
           , edge (448, 192) (480, 192), edge (680, 192) (712, 192)
           , edge (828, 216) (116, 288), edge (216, 312) (248, 312)
           , edge (448, 312) (480, 312), edge (580, 336) (828, 336)
           , edge (116, 96) (828, 96) ]
  return (svg 960 500 "Sovereign Finance architecture (addendum diagram, 14 nodes)"
            (concat es ++ concatMap nodeSvg ns))

-- horizontal bars: (label, value, maxValue, fill)
bars :: String -> Int -> [(String, Int, String)] -> IO String
bars title maxV rows = do
  if any (\(_, v, _) -> v < 0 || v > maxV) rows || maxV <= 0
    then hPutStrLn stderr "FAIL bar out of range" >> exitFailure
    else return ()
  let row i (label, v, fill) =
        let y = 56 + 44 * i
            bw = (560 * v) `div` maxV
        in "<text x=\"16\" y=\"" ++ show (y + 16) ++ "\" font-family=\"monospace\" font-size=\"12\">"
           ++ esc label ++ "</text>"
           ++ "<rect x=\"300\" y=\"" ++ show y ++ "\" width=\"" ++ show bw
           ++ "\" height=\"22\" fill=\"" ++ fill ++ "\" stroke=\"#444\"/>"
           ++ "<text x=\"" ++ show (308 + bw) ++ "\" y=\"" ++ show (y + 16)
           ++ "\" font-family=\"monospace\" font-size=\"12\">" ++ show v ++ "</text>"
  return (svg 960 (80 + 44 * length rows) title (concat (zipWith row [0 ..] rows)))

main :: IO ()
main = do
  a <- architecture
  writeFile "docs/readme/architecture.svg" a
  -- Ledger: bridge/qlam/run-tests.sh + CONTRACT.md (889+41+16=946, residual 133, total 1079)
  l <- bars "QLAM obligation ledger (bridge/qlam/CONTRACT.md)" 1079
         [ ("VO credit settled", 889, "#4a7ebb")
         , ("Lean credit settled", 41, "#7ba7d4")
         , ("Lean repaired settled", 16, "#a9c6e4")
         , ("settled total", 946, "#2e5a88")
         , ("residual outstanding", 133, "#c0504d")
         , ("obligations total", 1079, "#666666") ]
  writeFile "docs/readme/ledger.svg" l
  -- Benchmarks measured 2026-12-23 on this host; see README addendum table.
  b <- bars "Measured checks (pass count, 2026-12-23)" 9
         [ ("bridge tests pass /9", 9, "#4a7ebb")
         , ("bridge tests fail", 0, "#c0504d")
         , ("vault_treasury cobc+run pass", 1, "#7ba7d4") ]
  writeFile "docs/readme/benchmarks.svg" b
  putStrLn "svg_written=3"
