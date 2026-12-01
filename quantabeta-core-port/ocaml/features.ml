(* Port of crates/quantabeta-core/src/features.rs
   Layer 1: Symbolic Feature Algebra. All arithmetic is exact rational. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

module B = Bigint
module Q = Rational

(* AST node for symbolic feature expressions *)
type feature_expr =
  | LogReturn
  | PartitionVol of int (* window *)
  | HeckeCorr of int (* level, u32 *)
  | Compose of feature_expr * feature_expr

type feature_meta = { arity : int; complexity : int; algebraic_degree : int }
type symbolic_feature = { expr : feature_expr; metadata : feature_meta }

(* p(0)..p(n) by Euler's pentagonal recurrence, exact integers *)
let partition_numbers (n : int) : B.t array =
  let p = Array.make (n + 1) B.zero in
  p.(0) <- B.one;
  for i = 1 to n do
    let sum = ref B.zero in
    let k = ref 1 in
    let fin = ref false in
    while not !fin do
      let g_pos = (!k * (3 * !k - 1)) / 2 in
      let g_neg = (!k * (3 * !k + 1)) / 2 in
      if g_pos > i then fin := true
      else begin
        let sign = if !k mod 2 = 1 then 1 else -1 in
        sum := B.add !sum (B.mul (B.of_int sign) p.(i - g_pos));
        if g_neg <= i then sum := B.add !sum (B.mul (B.of_int sign) p.(i - g_neg));
        incr k
      end
    done;
    p.(i) <- !sum
  done;
  p

(* Ramanujan partition volatility per sliding window, exact Rational *)
let compute_partition_volatility (returns : Q.t array) (window : int) : Q.t list =
  let len = Array.length returns in
  if len < window then []
  else if window = 0 then invalid_arg "window size must be non-zero"
  else begin
    let cache = partition_numbers (window + 10) in
    let ten_k = Q.of_int 10000 in
    List.init (len - window + 1) (fun s ->
      let freq = Hashtbl.create 8 in
      for j = s to s + window - 1 do
        let scaled = Q.mul returns.(j) ten_k in
        let n = B.abs scaled.Q.num in
        let b = B.to_int (B.rem n (B.of_int window)) in
        Hashtbl.replace freq b (1 + (try Hashtbl.find freq b with Not_found -> 0))
      done;
      let p_total = cache.(window) in
      if B.is_zero p_total then Q.zero
      else Hashtbl.fold (fun _ f acc -> Q.add acc (Q.make cache.(min f window) p_total)) freq Q.zero)
  end

(* <T_n(a), b> / len as exact Rational *)
let hecke_cross_correlation (series_a : Q.t array) (series_b : Q.t array) (level : int) : Q.t =
  let n = level in
  let len = min (Array.length series_a) (Array.length series_b) in
  if len < n then Q.zero
  else begin
    let dot = ref Q.zero in
    for m = 0 to len - 1 do
      let nm = m * n in
      let a = if nm < len then series_a.(nm) else Q.zero in
      dot := Q.add !dot (Q.mul a series_b.(m))
    done;
    Q.div !dot (Q.of_int len)
  end
