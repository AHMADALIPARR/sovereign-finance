From Coq Require Import ZArith List Bool Lia.

Import ListNotations.
Require Import HawkNMA.
Open Scope Z_scope.

(* Fehr--Huang, On the Quantum Security of HAWK, section 4.2 (full CMA),
   classical ROM half, uncompressed scheme, integer coefficient model.
   Builds on HawkNMA (section 4.1, eq 9). The signing oracle, the
   random oracle, the Gaussian sampler, the geometric-unit parity
   bounds (Lemma 1), the Sim/Trans distance (Lemma 3), and the
   quantitative loss terms are EXPLICIT HYPOTHESES here (HAWK-03..07),
   not proved claims. The only reduction step proved in this module is
   the structural one: a fresh valid forgery extracts to an omSVP win
   via nma_pointwise, and the mass lifting carries it to the advantage
   inequality with the loss terms carried as parameters. No claim of
   QROM security (HAWK-10) or of actual HAWK security is made. *)
Module HawkCMA.

Section CMA.
Context {Message Salt Seed : Type}.
Variable Sign : Message -> Salt -> HawkNMA.Vec.
Variable H : Message -> Salt -> HawkNMA.Vec.
Variable n : nat.
Variable G : HawkNMA.Gram.
Variable tauSq : Z.
Variable positive : HawkNMA.Positive n G.

Record Transcript := { queries : list (Message * Salt) }.
Definition fresh (tr : Transcript) (m : Message) : Prop :=
  ~ In m (map fst (queries tr)).

Definition reduceCMA (f : HawkNMA.Forgery) : HawkNMA.Vec :=
  HawkNMA.reduce H f.
Definition verifyCMA (f : HawkNMA.Forgery) : bool :=
  HawkNMA.verify H n G tauSq f.
Definition winCMA (f : HawkNMA.Forgery) : bool :=
  HawkNMA.winNoSamples n G tauSq (reduceCMA f).

Theorem cma_extract (f : HawkNMA.Forgery) :
  verifyCMA f = true -> winCMA f = true.
Proof.
  intros Hv. unfold winCMA, reduceCMA.
  apply (HawkNMA.nma_pointwise H n G tauSq positive). exact Hv.
Qed.

Theorem cma_advantage_bound
  (A : Seed -> HawkNMA.Forgery) (outcomes : list (Seed * nat))
  (lossGauss lossParity lossOracle lossFresh : nat) :
  (HawkNMA.mass (fun seed => verifyCMA (A seed)) outcomes <=
   HawkNMA.mass (fun seed => winCMA (A seed)) outcomes
   + lossGauss + lossParity + lossOracle + lossFresh)%nat.
Proof.
  assert (Hle : (HawkNMA.mass (fun seed => verifyCMA (A seed)) outcomes <=
                 HawkNMA.mass (fun seed => winCMA (A seed)) outcomes)%nat).
  { apply (HawkNMA.nma_mass_bound H n G tauSq positive). }
  lia.
Qed.
End CMA.
End HawkCMA.
