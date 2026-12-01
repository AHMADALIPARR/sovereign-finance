(* Port of crates/quantabeta-core/src/worm.rs
   Layer 6: Bifrost WORM factor registry. SHA-256 chain. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

type factor_artifact = {
  factor_id : string;
  arithmetic_invariant : string;
  proof_hash : string;
  code_hash : string;
  sharpe_low : string;
  sharpe_high : string;
  pnl : string;
  entropy_signature : string;
  operator : string;
  timestamp : int;
  previous_seal : string option;
  seal : string;
}

let content a prev =
  String.concat "|" [ a.factor_id; a.arithmetic_invariant; a.proof_hash; a.code_hash; a.pnl;
                      a.entropy_signature; a.operator; string_of_int a.timestamp; prev ]

(* FactorArtifact::new - timestamp is SystemTime::now() in UNIX seconds *)
let create ~factor_id ~arithmetic_invariant ~proof_hash ~code_hash ~sharpe_low ~sharpe_high
    ~pnl ~entropy_signature ~operator ~previous_seal =
  let timestamp = int_of_float (Unix.time ()) in
  let a0 = { factor_id; arithmetic_invariant; proof_hash; code_hash; sharpe_low; sharpe_high;
             pnl; entropy_signature; operator; timestamp; previous_seal; seal = "" } in
  let prev = match previous_seal with Some s -> s | None -> "GENESIS" in
  { a0 with seal = Sha256.hex (content a0 prev) }

(* Append-only WORM ledger for alpha factors *)
type factor_ledger = { mutable entries_rev : factor_artifact list }

let new_ledger () = { entries_rev = [] }

let append l artifact =
  let a = match l.entries_rev with
    | [] -> artifact
    | last :: _ ->
      let linked = { artifact with previous_seal = Some last.seal } in
      { linked with seal = Sha256.hex (content linked last.seal) } in
  l.entries_rev <- a :: l.entries_rev;
  a

let entries l = List.rev l.entries_rev
let len l = List.length l.entries_rev

let verify_chain l =
  let rec go = function
    | prev :: (cur :: _ as rest) -> cur.previous_seal = Some prev.seal && go rest
    | _ -> true in
  go (entries l)
