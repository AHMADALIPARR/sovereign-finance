(* proof_graph.ml -- Phase 11c: the proof graph of an embedding.
   Nodes are sources, matrices, embeddings and certificates; edges are the
   derivation and certification relations the Coq Provenance contract
   formalises and the Prolog theorem_graph queries.
     Source --derived--> Matrix --encoded--> Embedding --certified-by--> Certificate
   A graph is well-formed when every embedding has exactly one source chain
   and at most one certificate. AGPL-3.0-only. *)

open Embedding_ir

type node =
  | Source of string          (* source file + sha256 *)
  | Matrix of string          (* matrix id *)
  | Embedding of string       (* embedding id *)
  | Certificate of string     (* certificate id *)

type edge =
  | DerivedFrom               (* Matrix <- Source *)
  | EncodedFrom               (* Embedding <- Matrix *)
  | CertifiedBy               (* Embedding -> Certificate *)

type graph = {
  nodes : node list;
  edges : (node * edge * node) list;
}

let empty : graph = { nodes = []; edges = [] }

let add_node (g : graph) (n : node) : graph =
  if List.mem n g.nodes then g else { g with nodes = n :: g.nodes }

let add_edge (g : graph) (a : node) (e : edge) (b : node) : graph =
  let g = add_node (add_node g a) b in
  if List.mem (a, e, b) g.edges then g
  else { g with edges = (a, e, b) :: g.edges }

(* Build the graph for one recovered embedding: its source, its matrix,
   itself, and (when present) its certificate. *)
let graph_of_embedding (e : embedding) (matrix_id : string) : graph =
  let g = empty in
  let g = add_edge g (Matrix matrix_id) DerivedFrom (Source e.source_sha256) in
  let g = add_edge g (Embedding e.id) EncodedFrom (Matrix matrix_id) in
  match e.certificate with
  | None -> g
  | Some c -> add_edge g (Embedding e.id) CertifiedBy (Certificate c)

let merge (a : graph) (b : graph) : graph =
  List.fold_left (fun g (x, e, y) -> add_edge g x e y)
    { nodes = a.nodes @ b.nodes; edges = a.edges } b.edges

(* Well-formedness: every Embedding node has exactly one EncodedFrom edge
   (one matrix) and at most one CertifiedBy edge (one certificate). *)
let well_formed (g : graph) : bool =
  let embeddings = List.filter_map (function Embedding id -> Some id | _ -> None) g.nodes in
  List.for_all (fun id ->
    let encoded = List.filter (function
      | (Embedding x, EncodedFrom, Matrix _) -> x = id
      | _ -> false) g.edges in
    let certs = List.filter (function
      | (Embedding x, CertifiedBy, Certificate _) -> x = id
      | _ -> false) g.edges in
    List.length encoded = 1 && List.length certs <= 1
  ) embeddings

(* The admission verdict for an embedding: Admit iff it has a certificate
   and its graph is well-formed; Unresolved iff it has no certificate yet;
   Reject is reserved for a failed certificate check (not constructed here). *)
let verdict_of (e : embedding) (g : graph) : verdict =
  if not (well_formed g) then Reject
  else match e.certificate with
    | Some _ -> Admit
    | None -> Unresolved
