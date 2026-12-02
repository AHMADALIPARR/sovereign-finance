(* retrieval.ml -- Phase 11c: retrieval over proof-carrying embeddings.
   Similarity is cosine similarity over the decoded float64 coordinates
   (the int64 coordinates are the IEEE-754 bit patterns; decoding is exact).
   A retrieval returns the nearest embedding and its similarity; the
   certificate for a retrieval is established in Coq (RetrievalCertificate)
   and checked by CLOQ once matrix-operation certificates are supported.
   AGPL-3.0-only. *)

open Embedding_ir

let decoded (e : embedding) : float array =
  Array.map i64_to_f64 e.coordinates

let dot (a : float array) (b : float array) : float =
  assert (Array.length a = Array.length b);
  let s = ref 0.0 in
  for i = 0 to Array.length a - 1 do s := !s +. a.(i) *. b.(i) done;
  !s

let norm (a : float array) : float = sqrt (dot a a)

(* cosine similarity; 1.0 for identical vectors, 0.0 for orthogonal. *)
let cosine_similarity (a : embedding) (b : embedding) : float =
  assert (a.dimensions = b.dimensions);
  let va = decoded a and vb = decoded b in
  let na = norm va and nb = norm vb in
  if na = 0.0 || nb = 0.0 then 0.0
  else dot va vb /. (na *. nb)

(* nearest neighbour by cosine similarity; None on an empty corpus. *)
let nearest (query : embedding) (corpus : embedding list) : (embedding * float) option =
  let best = ref None in
  List.iter (fun cand ->
    let sim = cosine_similarity query cand in
    match !best with
    | None -> best := Some (cand, sim)
    | Some (_, s) -> if sim > s then best := Some (cand, sim)
  ) corpus;
  !best

(* all pairs above a threshold, as (id_a, id_b, similarity). *)
let similar_pairs (corpus : embedding list) (threshold : float) :
    (string * string * float) list =
  let rec pairs acc = function
    | [] -> acc
    | x :: rest ->
        let acc = List.fold_left (fun acc y ->
          let s = cosine_similarity x y in
          if s >= threshold then (x.id, y.id, s) :: acc else acc
        ) acc rest in
        pairs acc rest
  in
  List.rev (pairs [] corpus)
