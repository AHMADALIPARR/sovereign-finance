(* Hermetic Array — ATS dependent and linear typing.
   Status: UNCHECKED (atscc unavailable on this machine).
   Specification draft, not a compiled ATS program. The contracts
   below are the intended typing obligations: array access requires
   a proof that the index is in bounds; array ownership is linear,
   so an array is consumed exactly once on transfer. *)

(* An array of length n holding values of type a. *)
abstype array (a:t@ype, n:int) = ptr

(* Length is the declared size. *)
fn {a:t@ype} {n:int}
array_length (A: array (a, n)): int n

(* Access requires the index proof i < n; no unchecked access exists. *)
fn {a:t@ype} {n:int} {i:nat | i < n}
array_get (A: array (a, n), i: int i): a

(* Linear transfer: the source array is consumed by the move. *)
fn {a:t@ype} {n:int}
array_move (A: array (a, n)): array (a, n)

(* Reshape preserves the element count. *)
fn {a:t@ype} {n:int} {m:int | m == n}
array_reshape (A: array (a, n)): array (a, m)

(* A stack slot holds one value; push/pop preserve stack discipline. *)
abstype stack (n:int) = ptr

fn {n:int}
stack_push {a:t@ype} (S: stack n, x: a): stack (n+1)

fn {n:int | n > 0} {a:t@ype}
stack_pop (S: stack n): (stack (n-1), a)
