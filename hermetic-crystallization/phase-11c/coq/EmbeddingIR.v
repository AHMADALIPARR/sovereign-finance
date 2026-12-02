(* EmbeddingIR.v -- Phase 11c: the proof-carrying embedding record.
   The Coq counterpart of the OCaml type in ml/embedding_ir.ml:
   an embedding carries its domain, its coordinates as integers
   (the IEEE-754 binary64 bit patterns of the source doubles), the
   SHA-256 of its source and of its vector, its provenance, and an
   optional certificate. The vector hash is a deterministic function of
   the coordinates, so equal coordinates give equal hashes.
   AGPL-3.0-only. *)

Require Import List String ZArith Bool.
Import ListNotations.
Open Scope string_scope.
Open Scope Z_scope.

Inductive domain : Type :=
  | Visual
  | Symbolic
  | Mathematical
  | Financial
  | Temporal.

Inductive provenance : Type :=
  | DeterministicFeature : string -> provenance
  | NeuralModel : string -> string -> provenance
  | ImportedUnverified : provenance
  | CalibrationFixture : provenance.

Inductive verdict : Type :=
  | Admit
  | Reject
  | Unresolved.

Record embedding : Type := mkEmbedding {
  emb_id : string;
  emb_domain : domain;
  emb_dimensions : nat;
  emb_coordinates : list Z;
  emb_source_sha256 : string;
  emb_vector_sha256 : string;
  emb_provenance : provenance;
  emb_certificate : option string
}.

(* The vector hash: an abstract deterministic function of the coordinates.
   (The concrete SHA-256 is computed in OCaml ml/embedding_ir.ml and in
   Perl recover.pl; here only determinism is needed.) *)
Parameter hash_coords : list Z -> string.

(* Constructor: dimensions and vector hash are derived from the coordinates,
   never supplied independently, so the record invariants hold by construction. *)
Definition mk_embedding
  (id : string) (d : domain) (coords : list Z)
  (src : string) (prov : provenance) (cert : option string) : embedding :=
  mkEmbedding id d (List.length coords) coords src (hash_coords coords) prov cert.

(* --- record invariants, by construction --- *)

Lemma mk_embedding_dimensions :
  forall id d coords src prov cert,
    emb_dimensions (mk_embedding id d coords src prov cert) = List.length coords.
Proof. intros. reflexivity. Qed.

Lemma mk_embedding_vector_hash :
  forall id d coords src prov cert,
    emb_vector_sha256 (mk_embedding id d coords src prov cert)
    = hash_coords coords.
Proof. intros. reflexivity. Qed.

Lemma mk_embedding_coordinates :
  forall id d coords src prov cert,
    emb_coordinates (mk_embedding id d coords src prov cert) = coords.
Proof. intros. reflexivity. Qed.

(* Determinism: equal coordinates give equal vector hashes and dimensions. *)
Lemma embedding_hash_deterministic :
  forall e1 e2,
    emb_coordinates e1 = emb_coordinates e2 ->
    emb_vector_sha256 (mk_embedding (emb_id e1) (emb_domain e1)
                        (emb_coordinates e1) (emb_source_sha256 e1)
                        (emb_provenance e1) (emb_certificate e1))
    = emb_vector_sha256 (mk_embedding (emb_id e2) (emb_domain e2)
                        (emb_coordinates e2) (emb_source_sha256 e2)
                        (emb_provenance e2) (emb_certificate e2)).
Proof.
  intros e1 e2 H. rewrite H. reflexivity.
Qed.

(* Admission: an embedding is admitted iff it carries a certificate and its
   recorded dimensions agree with its coordinates. *)
Definition admitted (e : embedding) : Prop :=
  emb_certificate e <> None /\ emb_dimensions e = List.length (emb_coordinates e).

Lemma mk_embedding_admitted :
  forall id d coords src prov cert,
    cert <> None ->
    admitted (mk_embedding id d coords src prov cert).
Proof.
  intros id d coords src prov cert Hcert.
  unfold admitted. split.
  - simpl. exact Hcert.
  - simpl. reflexivity.
Qed.

Lemma mk_embedding_unresolved_without_certificate :
  forall id d coords src prov,
    ~ admitted (mk_embedding id d coords src prov None).
Proof.
  intros id d coords src prov [Hcert _].
  simpl in Hcert. congruence.
Qed.

(* The recovered SNAP-OS record: dimensions are the flattened size. *)
Example snap_os_4x3_dimensions :
  emb_dimensions
    (mk_embedding "I4-SNAP-OS-4x3" Visual
       (repeat 0 12%nat)
       "6a3e91849807089ee2dd813a105719c05b05a388892a93e99e9dd76f31b9cb88"
       (DeterministicFeature "snap-os-ir.json 4x3") None)
  = 12%nat.
Proof. reflexivity. Qed.
