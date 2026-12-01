-- Contracts.hs — compositional financial contracts over exact Rational.
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- A contract is a claim of the holder against the counterparty.
-- The combinators are the certain-cashflow fragment (zero, unit,
-- give, and, scale, when). European call and put appear only as
-- payoff functions of a supplied spot, not as a pricing model: no
-- stochastic calculus, no floats. Discounting, compounding, NPV and
-- coupon-bond prices are the exact-Q identities already proved in
-- coq/CompoundInterest.v, coq/NetPresentValue.v, coq/BondPricing.v,
-- coq/PutCallParity.v and coq/NoArbitrage.v. This module is an
-- executable Rational mirror of those statements plus the combinator
-- algebra; it is not a kernel proof.
module Contracts
  ( Contract (..)
  , zcb
  , couponBond
  , cashflows
  , aggregateFlows
  , sameFlows
  , qpow
  , discountFactor
  , compoundRec
  , compoundClosed
  , npv
  , couponSum
  , bondPrice
  , bondPriceClosed
  , callPayoff
  , putPayoff
  , presentValue
  , settleContract
  , contractChecks
  ) where

import Currency (Money)
import Data.Function (on)
import Data.List (groupBy, sort)
import Ledger (Entry (..), Transaction, balanced)

-- | Certain cash-flow contracts. 'When' n delays acquisition by n
-- periods; n must be >= 0.
data Contract
  = Zero
  | One
  | Give Contract
  | And Contract Contract
  | Scale Money Contract
  | When Int Contract
  deriving (Eq, Show)

-- | Zero-coupon bond: k units paid at time t.
zcb :: Int -> Money -> Contract
zcb t k = When t (Scale k One)

-- | Coupon bond: coupon c at each t = 1..n, plus face f at t = n.
-- For n = 0 this is an immediate payment of the face.
couponBond :: Int -> Money -> Money -> Contract
couponBond n c f
  | n < 0 = error "couponBond: negative maturity"
  | n == 0 = Scale f One
  | otherwise = foldr And (zcb n f) [zcb t c | t <- [1 .. n]]

-- | Holder receipts, positive to the holder, as (time, amount) pairs.
-- Times are not aggregated; use 'aggregateFlows' for comparison.
cashflows :: Contract -> [(Int, Money)]
cashflows Zero = []
cashflows One = [(0, 1)]
cashflows (Give c) = [(t, -a) | (t, a) <- cashflows c]
cashflows (And a b) = cashflows a ++ cashflows b
cashflows (Scale k c) = [(t, k * a) | (t, a) <- cashflows c]
cashflows (When n c)
  | n < 0 = error "When: negative delay"
  | otherwise = [(t + n, a) | (t, a) <- cashflows c]

-- | Merge flows at the same time; drop zero residuals.
aggregateFlows :: [(Int, Money)] -> [(Int, Money)]
aggregateFlows =
  filter ((/= 0) . snd)
    . map (\xs -> (fst (head xs), sum (map snd xs)))
    . groupBy ((==) `on` fst)
    . sort

sameFlows :: Contract -> Contract -> Bool
sameFlows a b = aggregateFlows (cashflows a) == aggregateFlows (cashflows b)

-- | Natural-power on exact rationals: q^0 = 1. Mirrors Coq qpow.
qpow :: Money -> Int -> Money
qpow q n
  | n < 0 = error "qpow: negative exponent"
  | otherwise = q ^ n

-- | d = 1 / (1 + r)^n. Requires 1 + r /= 0.
discountFactor :: Money -> Int -> Money
discountFactor r n = 1 / qpow (1 + r) n

-- | Recurrence a_{n+1} = a_n * (1 + r).
compoundRec :: Money -> Money -> Int -> Money
compoundRec a r n
  | n < 0 = error "compoundRec: negative periods"
  | n == 0 = a
  | otherwise = compoundRec a r (n - 1) * (1 + r)

-- | Closed form a * (1 + r)^n.
compoundClosed :: Money -> Money -> Int -> Money
compoundClosed a r n = a * qpow (1 + r) n

-- | Finite sum of discounted cash flows (t, cf).
npv :: Money -> [(Int, Money)] -> Money
npv _r [] = 0
npv r ((t, cf) : cfs) = cf * discountFactor r t + npv r cfs

-- | Sum of discounted coupons C at t = 1..n.
couponSum :: Money -> Money -> Int -> Money
couponSum _r _c n
  | n < 0 = error "couponSum: negative maturity"
couponSum _r _c 0 = 0
couponSum r c n = couponSum r c (n - 1) + c * discountFactor r n

-- | Coupon bond price: coupon_sum + F * d_n.
bondPrice :: Money -> Money -> Money -> Int -> Money
bondPrice r c f n = couponSum r c n + f * discountFactor r n

-- | Geometric closed form of bondPrice, valid for r /= 0 and 1+r /= 0.
bondPriceClosed :: Money -> Money -> Money -> Int -> Money
bondPriceClosed r c f n =
  let d1 = discountFactor r 1
  in c * d1 * (1 - qpow d1 n) / (1 - d1) + f * discountFactor r n

-- | European call payoff at a supplied spot S against strike K.
callPayoff :: Money -> Money -> Money
callPayoff s k = if k < s then s - k else 0

-- | European put payoff at a supplied spot S against strike K.
putPayoff :: Money -> Money -> Money
putPayoff s k = if s < k then k - s else 0

-- | Present value of a certain contract at per-period rate r.
presentValue :: Money -> Contract -> Money
presentValue r c = npv r (cashflows c)

-- | Settle every (undiscounted) holder flow as one balanced
-- transaction between holder and counterparty.
settleContract :: Contract -> Transaction
settleContract c =
  let net = sum (map snd (cashflows c))
  in [Entry "holder" net, Entry "counterparty" (-net)]

-- | Sample contracts used by the executable properties.
fixtures :: [Contract]
fixtures =
  [ Zero
  , One
  , Scale (3 / 2) One
  , Give (Scale 5 One)
  , And One (Scale (1 / 3) One)
  , zcb 2 100
  , couponBond 3 5 100
  , When 1 (And (Scale 2 One) (Give (Scale (1 / 2) One)))
  , couponBond 0 0 25
  ]

rates :: [Money]
rates = [0, 1 / 10, 1, 1 / 4, -1 / 2]

-- Rates at which 1 + r /= 0, so discounting is defined.
discountable :: [Money]
discountable = filter (\r -> 1 + r /= 0) rates

allOn :: [a] -> (a -> Bool) -> Bool
allOn xs p = all p xs

-- | Named executable properties. Every entry is an exact Rational
-- (or Bool) identity; nothing is approximate and nothing is mocked.
contractChecks :: [(String, Bool)]
contractChecks =
  [ ("give involution, same aggregated flows",
      allOn fixtures (\c -> sameFlows (Give (Give c)) c))
  , ("give negates present value",
      allOn fixtures $ \c ->
        allOn discountable $ \r ->
          presentValue r (Give c) == - presentValue r c)
  , ("holder and counterparty present values sum to zero",
      allOn fixtures $ \c ->
        allOn discountable $ \r ->
          presentValue r c + presentValue r (Give c) == 0)
  , ("And Zero c same flows as c",
      allOn fixtures (\c -> sameFlows (And Zero c) c))
  , ("And c Zero same flows as c",
      allOn fixtures (\c -> sameFlows (And c Zero) c))
  , ("And is commutative on aggregated flows",
      allOn fixtures $ \a ->
        allOn fixtures $ \b ->
          sameFlows (And a b) (And b a))
  , ("And is associative on aggregated flows",
      allOn fixtures $ \a ->
        allOn fixtures $ \b ->
          allOn fixtures $ \c ->
            sameFlows (And (And a b) c) (And a (And b c)))
  , ("Scale k (Scale k' c) same flows as Scale (k*k') c",
      allOn fixtures $ \c ->
        let k = 2 / 3; k' = -5
        in sameFlows (Scale k (Scale k' c)) (Scale (k * k') c))
  , ("Scale 0 c has zero present value",
      allOn fixtures $ \c ->
        allOn discountable $ \r ->
          presentValue r (Scale 0 c) == 0)
  , ("Scale 1 c same flows as c",
      allOn fixtures (\c -> sameFlows (Scale 1 c) c))
  , ("Scale distributes over And",
      allOn fixtures $ \a ->
        allOn fixtures $ \b ->
          let k = 7 / 2
          in sameFlows (Scale k (And a b)) (And (Scale k a) (Scale k b)))
  , ("When 0 c same flows as c",
      allOn fixtures (\c -> sameFlows (When 0 c) c))
  , ("When n shifts every cashflow time by n",
      allOn fixtures $ \c ->
        cashflows (When 3 c)
          == [(t + 3, a) | (t, a) <- cashflows c])
  , ("settlement of every fixture is a balanced transaction",
      allOn fixtures (balanced . settleContract))
  , ("settling Give c negates the holder net of c",
      allOn fixtures $ \c ->
        let net x = sum (map snd (cashflows x))
        in net (Give c) == - net c
           && balanced (settleContract (Give c)))
  , ("zcb t k present value is k * discountFactor r t",
      allOn discountable $ \r ->
        allOn [0, 1, 2, 5] $ \t ->
          presentValue r (zcb t 100) == 100 * discountFactor r t)
  , ("couponBond present value equals bondPrice",
      allOn discountable $ \r ->
        allOn [0, 1, 2, 4] $ \n ->
          presentValue r (couponBond n 5 100) == bondPrice r 5 100 n)
  , ("qpow 1 n = 1",
      allOn [0, 1, 2, 8] (\n -> qpow 1 n == 1))
  , ("discountFactor is the inverse of compounding",
      allOn discountable $ \r ->
        allOn [0, 1, 2, 5] $ \n ->
          discountFactor r n * qpow (1 + r) n == 1)
  , ("present-value-then-forward returns K",
      allOn discountable $ \r ->
        allOn [0, 1, 3] $ \n ->
          let k = 8
          in k * discountFactor r n * qpow (1 + r) n == k)
  , ("compoundRec equals compoundClosed",
      allOn [100, 0, -3 / 2] $ \a ->
        allOn discountable $ \r ->
          allOn [0, 1, 2, 4] $ \n ->
            compoundRec a r n == compoundClosed a r n)
  , ("compound example: 100 at 1/10 for 2 periods is 121",
      compoundRec 100 (1 / 10) 2 == 121
        && compoundClosed 100 (1 / 10) 2 == 121)
  , ("compound is not simple interest (121 /= 120)",
      compoundRec 100 (1 / 10) 2
        /= 100 * (1 + 2 * (1 / 10)))
  , ("compound at zero rate returns the principal",
      allOn [100, -7, 0] $ \a ->
        allOn [0, 1, 5] $ \n ->
          compoundRec a 0 n == a)
  , ("npv of no cashflows is 0",
      allOn discountable (\r -> npv r [] == 0))
  , ("npv example: r=1, flow 2 at t=1, is 1",
      npv 1 [(1, 2)] == 1)
  , ("npv at time zero is the cashflow itself",
      allOn discountable $ \r ->
        npv r [(0, 17 / 3)] == 17 / 3)
  , ("npv of a concatenation is the sum of npvs",
      let xs = [(0, 1), (2, 4)]
          ys = [(1, -3 / 2)]
      in allOn discountable $ \r ->
           npv r (xs ++ ys) == npv r xs + npv r ys)
  , ("npv scales linearly",
      let xs = [(0, 2), (1, -5), (3, 1 / 2)]
          k = 4 / 3
      in allOn discountable $ \r ->
           npv r [(t, k * cf) | (t, cf) <- xs] == k * npv r xs)
  , ("npv is not the undiscounted sum (1 /= 2)",
      npv 1 [(1, 2)] /= 2)
  , ("bondPrice equals the geometric closed form, r /= 0",
      let nonzero = filter (/= 0) discountable
      in allOn nonzero $ \r ->
           allOn [0, 1, 2, 4] $ \n ->
             bondPrice r 5 100 n == bondPriceClosed r 5 100 n)
  , ("bondPrice at zero rate is n*C + F",
      allOn [0, 1, 2, 5] $ \n ->
        bondPrice 0 5 100 n == fromIntegral n * 5 + 100)
  , ("call minus put payoff equals S - K (ITM, OTM, ATM, equal negatives)",
      allOn [10, 8, 0, -3, 5 / 2] $ \s ->
        allOn [8, 10, 0, -3, 5 / 2] $ \k ->
          callPayoff s k - putPayoff s k == s - k)
  , ("discounted put-call example: S=10, K=8, r=1, n=1, C-P = 6",
      let d = discountFactor 1 1
          -- replication hypothesis: C = S - K*d + P, here P = 0, C = 6
          c = 10 - 8 * d
          p = 0
      in d == 1 / 2 && c - p == 6 && c - p == 10 - 8 * d)
  , ("discounted parity is not the undiscounted identity (6 /= 2)",
      10 - 8 * discountFactor 1 1 /= 10 - 8)
  , ("in-the-money call payoff 10 vs 8 is 2; put is 0",
      callPayoff 10 8 == 2 && putPayoff 10 8 == 0)
  , ("in-the-money put payoff 8 vs 10 is 2; call is 0",
      putPayoff 8 10 == 2 && callPayoff 8 10 == 0)
  ]
