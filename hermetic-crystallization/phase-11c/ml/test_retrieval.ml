(* test_retrieval.ml -- checks for ml/retrieval.ml and ml/proof_graph.ml.
   Uses synthetic embeddings built with Embedding_ir.make_embedding.
   Exit 0 iff all checks pass. AGPL-3.0-only. *)

open Embedding_ir
open Retrieval
open Proof_graph

let failures = ref 0
let check label ok =
  if ok then Printf.printf "PASS %s\n%!" label
  else begin incr failures; Printf.printf "FAIL %s\n%!" label end

let close a b = abs_float (a -. b) < 1e-12

let () =
  let src = String.make 64 '0' in
  let mk id rows =
    make_embedding ~id ~domain:Visual ~source_sha256:src
      ~provenance:(DeterministicFeature "synthetic test") rows
  in
  let e1 = mk "E1" [| [| 1.0; 0.0 |]; [| 0.0; 1.0 |] |] in
  let e2 = mk "E2" [| [| 1.0; 0.0 |]; [| 0.0; 1.0 |] |] in
  let e3 = mk "E3" [| [| 0.0; 1.0 |]; [| 1.0; 0.0 |] |] in
  let e4 = mk "E4" [| [| 1.0; 1.0 |]; [| 0.0; 0.0 |] |] in
  check "cosine self = 1" (close (cosine_similarity e1 e1) 1.0);
  check "cosine identical = 1" (close (cosine_similarity e1 e2) 1.0);
  check "cosine swapped = 0" (close (cosine_similarity e1 e3) 0.0);
  check "cosine e1 e4 = 1/2"
    (close (cosine_similarity e1 e4) 0.5);
  (match nearest e1 [e2; e3; e4] with
   | Some (cand, s) -> check "nearest is E2" (cand.id = "E2" && close s 1.0)
   | None -> check "nearest is E2" false);
  check "nearest empty = None" (nearest e1 [] = None);
  (match similar_pairs [e1; e2; e3] 0.9 with
   | [(a, b, s)] -> check "similar_pairs threshold 0.9"
       (a = "E1" && b = "E2" && close s 1.0)
   | _ -> check "similar_pairs threshold 0.9" false);
  (* proof graph *)
  let g = graph_of_embedding e1 "M1" in
  check "graph well-formed" (well_formed g);
  check "verdict Unresolved (no certificate)" (verdict_of e1 g = Unresolved);
  let e1c = { e1 with certificate = Some "cert-1" } in
  let g2 = graph_of_embedding e1c "M1" in
  check "verdict Admit (certificate)" (verdict_of e1c g2 = Admit);
  check "merged graph well-formed"
    (well_formed (merge g (graph_of_embedding e2 "M2")));
  Printf.printf "failures=%d\n%!" !failures;
  if !failures > 0 then exit 1
