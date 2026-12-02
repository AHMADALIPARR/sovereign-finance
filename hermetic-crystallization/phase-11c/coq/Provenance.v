(* Provenance.v -- Phase 11c: the provenance chain contract.
   A provenance chain is a source (a file and its SHA-256), a deterministic
   derivation, and the embedding that derivation produced. The chain is
   valid when the embedding's source hash is the source's hash, its vector
   hash is the hash of its coordinates, and its provenance names the
   derivation. A chain built by mk_chain is valid by construction, and
   when it carries a certificate it admits the embedding.
   This is the Coq counterpart of glpd/provenance/provenance.json and of
   the OCaml Embedding_ir.mk_embedding constructor.
   AGPL-3.0-only. *)

Require Import List String ZArith Bool.
Require Import EmbeddingIR.
Import ListNotations.
Open Scope string_scope.
Open Scope Z_scope.

(* A source: the file that was read, and its SHA-256. *)
Record source : Type := mkSource {
  src_file : string;
  src_sha256 : string
}.

(* A provenance chain: source + derivation + the embedding it produced. *)
Record chain : Type := mkChain {
  chain_source : source;
  chain_derivation : string;
  chain_embedding : embedding
}.

(* The chain is valid when every link agrees. *)
Definition chain_valid (c : chain) : Prop :=
  emb_source_sha256 (chain_embedding c) = src_sha256 (chain_source c)
  /\ emb_vector_sha256 (chain_embedding c)
     = hash_coords (emb_coordinates (chain_embedding c))
  /\ emb_provenance (chain_embedding c)
     = DeterministicFeature (chain_derivation c).

(* The constructor builds a chain from a source, a derivation and the
   coordinates; the embedding is built by mk_embedding, so the vector
   hash and the dimensions are derived from the coordinates. *)
Definition mk_chain
  (s : source) (derivation : string)
  (id : string) (d : domain) (coords : list Z)
  (cert : option string) : chain :=
  mkChain s derivation
    (mk_embedding id d coords (src_sha256 s)
                  (DeterministicFeature derivation) cert).

Lemma mk_chain_valid :
  forall s derivation id d coords cert,
    chain_valid (mk_chain s derivation id d coords cert).
Proof.
  intros s derivation id d coords cert.
  unfold chain_valid, mk_chain. simpl.
  repeat split; reflexivity.
Qed.

(* A chain built by mk_chain, carrying a certificate, admits the embedding. *)
Lemma mk_chain_admits :
  forall s derivation id d coords cert,
    cert <> None ->
    admitted (chain_embedding (mk_chain s derivation id d coords cert)).
Proof.
  intros s derivation id d coords cert Hcert.
  unfold mk_chain, chain_embedding. simpl.
  apply mk_embedding_admitted. exact Hcert.
Qed.

(* The recovered SNAP-OS source: the JPEG and its SHA-256. *)
Definition snap_os_jpeg : source :=
  mkSource "data/snap-os/original.jpeg"
    "6a3e91849807089ee2dd813a105719c05b05a388892a93e99e9dd76f31b9cb88".

Example snap_os_chain_valid :
  chain_valid
    (mk_chain snap_os_jpeg "snap-os-ir.json 4x3"
       "I4-SNAP-OS-4x3" Visual (repeat 0 12%nat) None).
Proof. apply mk_chain_valid. Qed.

Example snap_os_chain_admits_with_certificate :
  admitted
    (chain_embedding
       (mk_chain snap_os_jpeg "snap-os-ir.json 4x3"
          "I4-SNAP-OS-4x3" Visual (repeat 0 12%nat)
          (Some "cert-snap-os-4x3"))).
Proof.
  apply mk_chain_admits. discriminate.
Qed.
