(* tensor.ml -- Phase 11c: dense float matrices (row-major float array array).
   The numeric substrate for proof-carrying embeddings: Gram, QR, SVD,
   entropy and Boolean products are built on these operations.
   AGPL-3.0-only. *)

type mat = float array array

let rows (a : mat) : int = Array.length a
let cols (a : mat) : int = if rows a = 0 then 0 else Array.length a.(0)

let make (m : int) (n : int) (x : float) : mat =
  Array.init m (fun _ -> Array.make n x)

let of_list (ll : float list list) : mat =
  Array.of_list (List.map Array.of_list ll)

let to_list (a : mat) : float list list =
  Array.to_list (Array.map Array.to_list a)

let copy (a : mat) : mat = Array.map Array.copy a

let get (a : mat) (i : int) (j : int) : float = a.(i).(j)
let set (a : mat) (i : int) (j : int) (x : float) : unit = a.(i).(j) <- x

let transpose (a : mat) : mat =
  let m = rows a and n = cols a in
  let t = make n m 0.0 in
  for i = 0 to m - 1 do
    for j = 0 to n - 1 do t.(j).(i) <- a.(i).(j) done
  done;
  t

let mul (a : mat) (b : mat) : mat =
  let m = rows a and k = cols a and n = cols b in
  assert (k = rows b);
  let c = make m n 0.0 in
  for i = 0 to m - 1 do
    for j = 0 to n - 1 do
      let s = ref 0.0 in
      for p = 0 to k - 1 do s := !s +. a.(i).(p) *. b.(p).(j) done;
      c.(i).(j) <- !s
    done
  done;
  c

let identity (n : int) : mat =
  let i = make n n 0.0 in
  for k = 0 to n - 1 do i.(k).(k) <- 1.0 done;
  i

let diag (v : float array) : mat =
  let n = Array.length v in
  let d = make n n 0.0 in
  for k = 0 to n - 1 do d.(k).(k) <- v.(k) done;
  d

let sub (a : mat) (b : mat) : mat =
  let m = rows a and n = cols a in
  assert (m = rows b && n = cols b);
  let c = make m n 0.0 in
  for i = 0 to m - 1 do
    for j = 0 to n - 1 do c.(i).(j) <- a.(i).(j) -. b.(i).(j) done
  done;
  c

let frobenius (a : mat) : float =
  let s = ref 0.0 in
  for i = 0 to rows a - 1 do
    for j = 0 to cols a - 1 do s := !s +. a.(i).(j) *. a.(i).(j) done
  done;
  sqrt !s

let flatten_row_major (a : mat) : float array =
  let m = rows a and n = cols a in
  let v = Array.make (m * n) 0.0 in
  for i = 0 to m - 1 do
    for j = 0 to n - 1 do v.(i * n + j) <- a.(i).(j) done
  done;
  v

let col_norm (a : mat) (j : int) : float =
  let s = ref 0.0 in
  for i = 0 to rows a - 1 do s := !s +. a.(i).(j) *. a.(i).(j) done;
  sqrt !s

let allclose (a : mat) (b : mat) (atol : float) : bool =
  rows a = rows b && cols a = cols b &&
  (let ok = ref true in
   for i = 0 to rows a - 1 do
     for j = 0 to cols a - 1 do
       if abs_float (a.(i).(j) -. b.(i).(j)) > atol then ok := false
     done
   done;
   !ok)

let max_abs_diff (a : mat) (b : mat) : float =
  let d = ref 0.0 in
  for i = 0 to rows a - 1 do
    for j = 0 to cols a - 1 do
      d := max !d (abs_float (a.(i).(j) -. b.(i).(j)))
    done
  done;
  !d
