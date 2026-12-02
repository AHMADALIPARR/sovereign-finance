(* geometry.ml -- Phase 11c: the matrix geometry of proof-carrying embeddings.
   Gram (Z^T Z), Householder QR, one-sided Jacobi SVD, spectral entropy,
   and the Boolean co-occurrence product. These are the operations the
   Coq GramMatrix / BooleanProduct contracts formalise, and the operations
   the q and Scheme ports reproduce.
   AGPL-3.0-only. *)

open Tensor

(* ---- Gram: G = Z^T Z ---- *)
let gram (z : mat) : mat = mul (transpose z) z

(* ---- Householder QR: Z (m x n, m >= n) -> (Q m x m, R m x n), Z = Q R ---- *)
let qr (z : mat) : mat * mat =
  let m = rows z and n = cols z in
  assert (m >= n);
  let r = copy z in
  let q = identity m in
  for k = 0 to n - 1 do
    (* Householder vector for column k below row k. *)
    let norm_x = ref 0.0 in
    for i = k to m - 1 do norm_x := !norm_x +. r.(i).(k) *. r.(i).(k) done;
    let norm_x = sqrt !norm_x in
    if norm_x > 0.0 then begin
      let alpha = if r.(k).(k) >= 0.0 then -.norm_x else norm_x in
      let v = Array.make m 0.0 in
      for i = 0 to m - 1 do v.(i) <- 0.0 done;
      v.(k) <- r.(k).(k) -. alpha;
      for i = k + 1 to m - 1 do v.(i) <- r.(i).(k) done;
      let vv = ref 0.0 in
      for i = k to m - 1 do vv := !vv +. v.(i) *. v.(i) done;
      let beta = 2.0 /. !vv in
      (* R := (I - beta v v^T) R *)
      for j = k to n - 1 do
        let dot = ref 0.0 in
        for i = k to m - 1 do dot := !dot +. v.(i) *. r.(i).(j) done;
        let d = beta *. !dot in
        for i = k to m - 1 do r.(i).(j) <- r.(i).(j) -. d *. v.(i) done
      done;
      (* Q := Q (I - beta v v^T) *)
      for i = 0 to m - 1 do
        let dot = ref 0.0 in
        for p = k to m - 1 do dot := !dot +. q.(i).(p) *. v.(p) done;
        let d = beta *. !dot in
        for p = k to m - 1 do q.(i).(p) <- q.(i).(p) -. d *. v.(p) done
      done;
      (* exact zeros below the diagonal *)
      for i = k + 1 to m - 1 do r.(i).(k) <- 0.0 done;
      r.(k).(k) <- alpha
    end
  done;
  (q, r)

let qr_residual (z : mat) : float =
  let (q, r) = qr z in
  frobenius (sub z (mul q r))

(* ---- One-sided Jacobi SVD: Z (m x n) -> (U m x n, s n, V n x n) ----
   Columns of Z are orthogonalised by Jacobi rotations; s is descending. *)
let svd (z : mat) : mat * float array * mat =
  let m = rows z and n = cols z in
  let a = copy z in
  let v = identity n in
  let tol = 1e-13 in
  let max_sweeps = 100 in
  let converged = ref false in
  let sweep = ref 0 in
  while not !converged && !sweep < max_sweeps do
    incr sweep;
    converged := true;
    for p = 0 to n - 2 do
      for q = p + 1 to n - 1 do
        let app = ref 0.0 and aqq = ref 0.0 and apq = ref 0.0 in
        for i = 0 to m - 1 do
          app := !app +. a.(i).(p) *. a.(i).(p);
          aqq := !aqq +. a.(i).(q) *. a.(i).(q);
          apq := !apq +. a.(i).(p) *. a.(i).(q)
        done;
        let scale = sqrt (!app *. !aqq) in
        if scale > 0.0 && abs_float !apq > tol *. scale then begin
          converged := false;
          let theta = (!aqq -. !app) /. (2.0 *. !apq) in
          let t =
            let sgn = if theta >= 0.0 then 1.0 else -1.0 in
            sgn /. (abs_float theta +. sqrt (1.0 +. theta *. theta))
          in
          let c = 1.0 /. sqrt (1.0 +. t *. t) in
          let s = t *. c in
          (* rotate columns p, q of A and V *)
          for i = 0 to m - 1 do
            let ap = a.(i).(p) and aq = a.(i).(q) in
            a.(i).(p) <- c *. ap -. s *. aq;
            a.(i).(q) <- s *. ap +. c *. aq
          done;
          for i = 0 to n - 1 do
            let vp = v.(i).(p) and vq = v.(i).(q) in
            v.(i).(p) <- c *. vp -. s *. vq;
            v.(i).(q) <- s *. vp +. c *. vq
          done
        end
      done
    done
  done;
  (* singular values = column norms of A; U = A / s *)
  let s = Array.init n (fun j -> col_norm a j) in
  let u = make m n 0.0 in
  for j = 0 to n - 1 do
    if s.(j) > 0.0 then
      for i = 0 to m - 1 do u.(i).(j) <- a.(i).(j) /. s.(j) done
  done;
  (* sort descending by s, permuting U and V columns *)
  let idx = Array.init n (fun j -> j) in
  Array.sort (fun i j -> compare s.(j) s.(i)) idx;
  let s_sorted = Array.init n (fun k -> s.(idx.(k))) in
  let u_sorted = make m n 0.0 in
  let v_sorted = make n n 0.0 in
  for k = 0 to n - 1 do
    for i = 0 to m - 1 do u_sorted.(i).(k) <- u.(i).(idx.(k)) done;
    for i = 0 to n - 1 do v_sorted.(i).(k) <- v.(i).(idx.(k)) done
  done;
  (u_sorted, s_sorted, v_sorted)

let svd_residual (z : mat) : float =
  let (u, s, v) = svd z in
  let recon = mul (mul u (diag s)) (transpose v) in
  frobenius (sub z recon)

(* ---- Spectral entropy from singular values ----
   p_i = s_i^2 / sum s_j^2 ; H = - sum p_i log2 p_i (0 log 0 = 0). *)
let entropy_bits (s : float array) : float =
  let total = ref 0.0 in
  Array.iter (fun x -> total := !total +. x *. x) s;
  if !total = 0.0 then 0.0
  else
    let h = ref 0.0 in
    Array.iter (fun x ->
      let p = (x *. x) /. !total in
      if p > 0.0 then h := !h -. p *. (log p /. log 2.0)
    ) s;
    !h

let energy (s : float array) : float array =
  let total = ref 0.0 in
  Array.iter (fun x -> total := !total +. x *. x) s;
  if !total = 0.0 then Array.map (fun _ -> 0.0) s
  else Array.map (fun x -> (x *. x) /. !total) s

(* ---- Boolean matrices ----
   b = Z > threshold (0/1). C = b^T (boolean) b, i.e. the OR-AND product:
   C[i,j] = OR_k (b[k,i] AND b[k,j]). Reference: (b^T b) > 0 via integer
   multiply, which must agree exactly. *)
let boolean_of (z : mat) (threshold : float) : int array array =
  Array.init (rows z) (fun i ->
    Array.init (cols z) (fun j -> if z.(i).(j) > threshold then 1 else 0))

let boolean_product (a : int array array) (b : int array array) : int array array =
  let m = Array.length a and k = Array.length a.(0) and n = Array.length b.(0) in
  assert (k = Array.length b);
  Array.init m (fun i ->
    Array.init n (fun j ->
      let acc = ref false in
      for p = 0 to k - 1 do
        if a.(i).(p) = 1 && b.(p).(j) = 1 then acc := true
      done;
      if !acc then 1 else 0))

let boolean_transpose (b : int array array) : int array array =
  let m = Array.length b and n = Array.length b.(0) in
  Array.init n (fun j -> Array.init m (fun i -> b.(i).(j)))

let cooccurrence (b : int array array) : int array array =
  boolean_product (boolean_transpose b) b

let cooccurrence_reference (b : int array array) : int array array =
  (* integer multiply b^T b, then threshold > 0 *)
  let bt = boolean_transpose b in
  let m = Array.length bt and k = Array.length bt.(0) and n = Array.length b.(0) in
  Array.init m (fun i ->
    Array.init n (fun j ->
      let s = ref 0 in
      for p = 0 to k - 1 do s := !s + bt.(i).(p) * b.(p).(j) done;
      if !s > 0 then 1 else 0))

let boolean_equal (a : int array array) (b : int array array) : bool =
  Array.length a = Array.length b &&
  (let ok = ref true in
   for i = 0 to Array.length a - 1 do
     for j = 0 to Array.length a.(i) - 1 do
       if a.(i).(j) <> b.(i).(j) then ok := false
     done
   done;
   !ok)

let boolean_density (b : int array array) : float =
  (* fraction of 1s in a boolean matrix; the stored `density` in
     recomputed.jsonl is the density of b = (Z > threshold), not of C. *)
  let ones = ref 0 and total = ref 0 in
  for i = 0 to Array.length b - 1 do
    for j = 0 to Array.length b.(i) - 1 do
      incr total; if b.(i).(j) = 1 then incr ones
    done
  done;
  if !total = 0 then 0.0 else float_of_int !ones /. float_of_int !total
