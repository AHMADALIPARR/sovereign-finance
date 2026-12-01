(* Ports of the #[cfg(test)] modules in crates/*, the plunit tests in
   logic/factor_synthesis.pl, and theorem phi_approx_property in
   lean/Quantabeta/Validation.lean.
   SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

module B = Bigint
module Q = Rational

let failures = ref 0
let passed = ref 0

let check name cond =
  if cond then (incr passed; Printf.printf "ok   %s\n" name)
  else (incr failures; Printf.printf "FAIL %s\n" name)

let test name f =
  match f () with
  | b -> check name b
  | exception e -> incr failures; Printf.printf "FAIL %s (%s)\n" name (Printexc.to_string e)

let bi = B.of_int

let () =
  test "features::test_partition_numbers_known_values" (fun () ->
      let p = Features.partition_numbers 10 in
      List.for_all2 (fun i e -> B.equal p.(i) (bi e)) [0; 1; 2; 3; 4; 5; 10] [1; 1; 2; 3; 5; 7; 42]);
  test "features::test_partition_volatility_deterministic" (fun () ->
      let r1 = [| Q.of_ints 1 100; Q.of_ints 2 100; Q.of_ints 3 100; Q.of_ints 4 100 |] in
      let v1 = Features.compute_partition_volatility r1 3 and v2 = Features.compute_partition_volatility r1 3 in
      List.length v1 = List.length v2 && List.for_all2 Q.equal v1 v2);
  test "backtest::test_backtest_deterministic" (fun () ->
      let ticks = Array.init 5 (fun i -> { Backtest.price = bi (100 + i); volume = bi 1000; clock = i }) in
      let signals = [| 1; 1; -1; 0; 1 |] in
      let r1 = Backtest.run (Backtest.create 1) ticks signals in
      let r2 = Backtest.run (Backtest.create 1) ticks signals in
      r1.Backtest.pnl = r2.Backtest.pnl && r1.Backtest.audit_hash = r2.Backtest.audit_hash);
  test "worm::test_worm_chain_integrity" (fun () ->
      let ledger = Worm.new_ledger () in
      ignore (Worm.append ledger (Worm.create ~factor_id:"QB-HECKE-VOL-0001" ~arithmetic_invariant:"Hecke_T11_Weight2"
        ~proof_hash:"0xproof1" ~code_hash:"0xcode1" ~sharpe_low:"1.82" ~sharpe_high:"1.91" ~pnl:"4523000"
        ~entropy_signature:"0xentropy1" ~operator:"Ahmad_Ali_Parr" ~previous_seal:None));
      ignore (Worm.append ledger (Worm.create ~factor_id:"QB-PARTITION-VOL-0002" ~arithmetic_invariant:"Ramanujan_p5k4_Congruence"
        ~proof_hash:"0xproof2" ~code_hash:"0xcode2" ~sharpe_low:"1.65" ~sharpe_high:"1.73" ~pnl:"3100000"
        ~entropy_signature:"0xentropy2" ~operator:"Ahmad_Ali_Parr" ~previous_seal:None));
      Worm.verify_chain ledger && Worm.len ledger = 2);
  test "partition::test_oeis_a000041" (fun () ->
      let p = Partition.partition_numbers 20 in
      let expected = [1;1;2;3;5;7;11;15;22;30;42;56;77;101;135;176;231;297;385;490;627] in
      Array.length p = 21 && List.for_all2 (fun a e -> B.equal a (bi e)) (Array.to_list p) expected);
  test "partition::test_ramanujan_congruence_5" (fun () -> Partition.verify_ramanujan_congruence_5 10);
  test "partition::test_ramanujan_congruence_7" (fun () -> Partition.verify_ramanujan_congruence_7 5);
  test "hecke::test_hecke_t2_identity" (fun () ->
      let coeffs = Array.init 10 bi in
      let f = { Hecke.level = 1; weight = 12; coeffs } in
      let r = Hecke.apply { Hecke.index = 1; op_weight = 12 } f 10 in
      Array.for_all2 B.equal r.Hecke.coeffs coeffs);
  test "hecke::test_deligne_bound" (fun () -> Hecke.deligne_bound_holds (bi 24) 2 12);
  test "qseries::test_q_integer_at_1" (fun () -> Q.equal (Qseries.q_integer 5 Q.one) (Q.of_int 5));
  test "qseries::test_q_pochhammer_n0" (fun () -> Q.equal (Qseries.q_pochhammer Q.one (Q.of_ints 1 2) 0) Q.one);
  test "qseries::test_rogers_ramanujan_small_q" (fun () -> Qseries.rogers_ramanujan_check (Q.of_ints 1 10) 20);
  let tol = Q.make B.one (B.pow (bi 10) 10) in
  test "true_entropy::test_uniform_entropy" (fun () ->
      let h = True_entropy.shannon_entropy_exact [bi 1; bi 1] 256 in
      Q.lt (Q.abs (Q.sub h Q.one)) tol);
  test "true_entropy::test_certain_entropy" (fun () ->
      let h = True_entropy.shannon_entropy_exact [bi 1; bi 0] 256 in
      Q.lt (Q.abs h) tol);
  test "true_entropy::test_interval_contains_point" (fun () ->
      let counts = List.map bi [3; 1; 2; 4] in
      let h_point = True_entropy.shannon_entropy_exact counts 256 in
      let (h_lo, h_hi) = True_entropy.shannon_entropy_interval counts 256 in
      Q.le h_lo h_point && Q.le h_point h_hi);
  test "true_entropy::test_symbolic_terms_count" (fun () ->
      List.length (True_entropy.shannon_entropy_symbolic (List.map bi [1; 2; 3])) = 4);
  test "factor_synthesis.pl::hecke_synthesis" (fun () ->
      match Factor_synthesis.synthesize_factor (Factor_synthesis.Hecke_corr (11, 2)) with
      | Some f -> f.Factor_synthesis.ast = { Factor_synthesis.kind = "hecke"; a = 11; b = 2 }
      | None -> false);
  test "factor_synthesis.pl::partition_synthesis" (fun () ->
      match Factor_synthesis.synthesize_factor (Factor_synthesis.Partition_vol 20) with
      | Some f -> f.Factor_synthesis.ast = { Factor_synthesis.kind = "partition"; a = 20; b = 0 }
      | None -> false);
  test "Validation.lean::phi_approx_property" (fun () -> Q.gt Validation.phi Q.one);
  Printf.printf "%d passed, %d failed\n" !passed !failures;
  if !failures > 0 then exit 1
