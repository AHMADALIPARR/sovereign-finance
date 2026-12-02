(* Hermetic Array — F* refinement specifications.
   Status: UNCHECKED (fstar unavailable on this machine).
   Specification draft, not a verified F* development. No lemma is
   claimed proved. The transpose contract is declared as a val with
   its implementation open; no placeholder body is supplied. *)

module HermeticArray

open FStar.Seq

(* A vector of length n over integers. *)
type vec (n:nat) = v:seq int{Seq.length v = n}

(* Indexing requires the bounds proof in the type. *)
val at : #n:nat -> v:vec n -> i:nat{i < n} -> int
let at #n v i = Seq.index v i

(* Reshape preserves length: the defining shape invariant. *)
val reshape : #n:nat -> #m:nat{m = n} -> v:vec n -> vec m
let reshape #n #m v = v

(* Reduction is exact over integers; the sum of an empty vector is 0. *)
val sum : #n:nat -> v:vec n -> int
let rec sum #n v =
  if Seq.length v = 0 then 0
  else Seq.index v 0 + sum (Seq.slice v 1 (Seq.length v))
  (* decreases (Seq.length v) *)

(* Transpose of a 2D matrix swaps its dimensions.
   Implementation: result (c x r) flat index k holds source element
   (j,i) = (k % r, k / r), i.e. source flat index (k % r) * c + (k / r).
   OPEN VERIFICATION OBLIGATION: the index-bounds proof (index < r*c)
   needs division/modulo lemmas; not discharged here. fstar unavailable. *)
type mat (r:nat) (c:nat) = v:seq int{Seq.length v = r * c}

val transpose : #r:nat -> #c:nat -> m:mat r c -> mat c r
let transpose #r #c m =
  if r = 0 then m
  else Seq.init (c * r) (fun k -> Seq.index m ((k % r) * c + (k / r)))
