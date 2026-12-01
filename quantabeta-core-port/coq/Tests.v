(* Ports of the #[cfg(test)] modules in crates/*, the plunit tests in
   logic/factor_synthesis.pl, and theorem phi_approx_property in
   lean/Quantabeta/Validation.lean, as Coq Examples checked by coqc. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith QArith Qabs List String Lia.
From QuantaBeta Require Features Backtest Worm Partition Hecke QSeries TrueEntropy FactorSynthesis Validation.
Import ListNotations.
Open Scope Z_scope.

(* ── crates/quantabeta-core/src/features.rs ── *)
Example features_test_partition_numbers_known_values :
  let p := Features.partition_numbers 10 in
  map (fun i => nth i p 0) [0; 1; 2; 3; 4; 5; 10]%nat = [1; 1; 2; 3; 5; 7; 42].
Proof. vm_compute. reflexivity. Qed.

Definition r1 : list Q := [1 # 100; 2 # 100; 3 # 100; 4 # 100]%Q.

Example features_test_partition_volatility_deterministic :
  match Features.compute_partition_volatility r1 3, Features.compute_partition_volatility r1 3 with
  | Some v1, Some v2 => List.length v1 = List.length v2 /\ v1 = v2
  | _, _ => False
  end.
Proof. vm_compute. split; reflexivity. Qed.

(* ── crates/quantabeta-core/src/backtest.rs ── *)
Definition bt_ticks : list Backtest.Tick :=
  map (fun i => {| Backtest.price := 100 + Z.of_nat i; Backtest.volume := 1000; Backtest.clock := Z.of_nat i |})
      (seq 0 5).
Definition bt_signals : list Backtest.Signal := [1; 1; -1; 0; 1].

Example backtest_test_backtest_deterministic :
  match Backtest.run (Backtest.new_backtest 1) bt_ticks bt_signals,
        Backtest.run (Backtest.new_backtest 1) bt_ticks bt_signals with
  | Some (_, a), Some (_, b) =>
    String.eqb (Backtest.pnl a) (Backtest.pnl b) && String.eqb (Backtest.audit_hash a) (Backtest.audit_hash b) = true
  | _, _ => False
  end.
Proof. vm_compute. reflexivity. Qed.

(* ── crates/quantabeta-core/src/worm.rs (any timestamps) ── *)
Example worm_test_worm_chain_integrity : forall ts1 ts2,
  let a1 := Worm.new_artifact ts1 "QB-HECKE-VOL-0001" "Hecke_T11_Weight2" "0xproof1" "0xcode1"
              "1.82" "1.91" "4523000" "0xentropy1" "Ahmad_Ali_Parr" None in
  let a2 := Worm.new_artifact ts2 "QB-PARTITION-VOL-0002" "Ramanujan_p5k4_Congruence" "0xproof2" "0xcode2"
              "1.65" "1.73" "3100000" "0xentropy2" "Ahmad_Ali_Parr" None in
  let ledger := Worm.append (Worm.append [] a1) a2 in
  Worm.verify_chain ledger = true /\ List.length ledger = 2%nat.
Proof.
  intros ts1 ts2 a1 a2 ledger. split.
  - apply Worm.append_preserves_chain. reflexivity.
  - unfold ledger, Worm.append. rewrite !length_app. reflexivity.
Qed.

(* ── crates/ramanujan-ops/src/partition.rs ── *)
Example partition_test_oeis_a000041 :
  Features.partition_numbers 20 =
  [1; 1; 2; 3; 5; 7; 11; 15; 22; 30; 42; 56; 77; 101; 135; 176; 231; 297; 385; 490; 627].
Proof. vm_compute. reflexivity. Qed.

Example partition_test_ramanujan_congruence_5 : Partition.verify_ramanujan_congruence_5 10 = true.
Proof. vm_compute. reflexivity. Qed.

Example partition_test_ramanujan_congruence_7 : Partition.verify_ramanujan_congruence_7 5 = true.
Proof. vm_compute. reflexivity. Qed.

(* ── crates/ramanujan-ops/src/hecke.rs ── *)
Definition f10 : Hecke.ModularForm :=
  {| Hecke.level := 1; Hecke.weight := 12; Hecke.coeffs := map Z.of_nat (seq 0 10) |}.

Example hecke_test_hecke_t2_identity :
  option_map Hecke.coeffs (Hecke.apply {| Hecke.index := 1; Hecke.op_weight := 12 |} f10 10)
  = Some (Hecke.coeffs f10).
Proof. vm_compute. reflexivity. Qed.

Example hecke_test_deligne_bound : Hecke.deligne_bound_holds 24 2 12 = Some true.
Proof. vm_compute. reflexivity. Qed.

(* ── crates/ramanujan-ops/src/qseries.rs ── *)
Example qseries_test_q_integer_at_1 : QSeries.q_integer 5 1 = Some (inject_Z 5).
Proof. reflexivity. Qed.

Example qseries_test_q_pochhammer_n0 : Qeq_bool (QSeries.q_pochhammer 1 (1 # 2) 0) 1 = true.
Proof. reflexivity. Qed.

Example qseries_test_rogers_ramanujan_small_q : QSeries.rogers_ramanujan_check (1 # 10) 20 = true.
Proof. vm_compute. reflexivity. Qed.

(* ── crates/true-entropy/src/lib.rs (1e-10 tolerance written as 1/10^10) ── *)
Definition tol : Q := 1 # 10000000000.

Definition qltb (a b : Q) : bool := Z.ltb (Qnum a * Zpos (Qden b)) (Qnum b * Zpos (Qden a)).

Example true_entropy_test_uniform_entropy :
  match TrueEntropy.shannon_entropy_exact [1; 1] 256 with
  | Some h => qltb (Qabs (h - 1)) tol = true
  | None => False
  end.
Proof. vm_compute. reflexivity. Qed.

Example true_entropy_test_certain_entropy :
  match TrueEntropy.shannon_entropy_exact [1; 0] 256 with
  | Some h => qltb (Qabs h) tol = true
  | None => False
  end.
Proof. vm_compute. reflexivity. Qed.

Example true_entropy_test_interval_contains_point :
  match TrueEntropy.shannon_entropy_exact [3; 1; 2; 4] 256,
        TrueEntropy.shannon_entropy_interval [3; 1; 2; 4] 256 with
  | Some h_point, Some (h_lo, h_hi) => Qle_bool h_lo h_point && Qle_bool h_point h_hi = true
  | _, _ => False
  end.
Proof. vm_compute. reflexivity. Qed.

Example true_entropy_test_symbolic_terms_count :
  List.length (TrueEntropy.shannon_entropy_symbolic [1; 2; 3]) = 4%nat.
Proof. reflexivity. Qed.

(* ── logic/factor_synthesis.pl plunit tests ── *)
Example factor_synthesis_hecke_synthesis :
  FactorSynthesis.ast (FactorSynthesis.synthesize_factor (FactorSynthesis.hecke_corr 11 2))
  = {| FactorSynthesis.kind := FactorSynthesis.hecke; FactorSynthesis.a := 11; FactorSynthesis.b := 2 |}.
Proof. reflexivity. Qed.

Example factor_synthesis_partition_synthesis :
  FactorSynthesis.ast (FactorSynthesis.synthesize_factor (FactorSynthesis.partition_vol 20))
  = {| FactorSynthesis.kind := FactorSynthesis.partition; FactorSynthesis.a := 20; FactorSynthesis.b := 0 |}.
Proof. reflexivity. Qed.

(* ── lean/Quantabeta/Validation.lean ── *)
Example validation_phi_approx_property : (Validation.phi > 1)%Q.
Proof. exact Validation.phi_approx_property. Qed.
