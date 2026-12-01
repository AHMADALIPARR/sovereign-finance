% checks.pl -- verification harness for the preserved Prolog attestation.
% SPDX-License-Identifier: AGPL-3.0-only
% Copyright (C) 2026 AHMADALIPARR
%
% Run by verify.sh: swipl -s prolog/checks.pl -g run_checks -t halt
% (from the prolog/ directory). Exits 0 iff every working check passes.
% The two KNOWN-BROKEN items are documented defects, not failures:
% they are printed as KNOWN-BROKEN lines and never fail the run. They
% are tracked as open items in audit/proof-debt.jsonl (SF-026).
% (A third, prime_seal_32, was fixed 2026-11-30: the fact now states the
% true product and is checked as a PASS below.)
:- use_module(snapkitty_proofs).
:- use_module(deceit_debt).

:- dynamic failures/1.
failures(0).

check(Name, Goal) :-
    (   call(Goal)
    ->  format('PASS: ~w~n', [Name])
    ;   format('FAIL: ~w~n', [Name]),
        retract(failures(N)), N1 is N + 1, assertz(failures(N1))
    ).

% Assert Goal raises exactly Pattern (proves the rule is broken as supplied).
expect_error(Name, Goal, Pattern) :-
    catch((Goal, throw(no_error_raised)), E, true),
    (   E = Pattern
    ->  format('KNOWN-BROKEN: ~w~n', [Name])
    ;   format('FAIL: ~w (expected ~w, got ~w)~n', [Name, Pattern, E]),
        retract(failures(N)), N1 is N + 1, assertz(failures(N1))
    ).

product_list([], 1).
product_list([H|T], P) :- product_list(T, P0), P is H * P0.

run_checks :-
    % I5: QRA deterministic routing (the six facts + uniqueness).
    check('qra_route 0->2', snapkitty_proofs:qra_route(0, 2)),
    check('qra_route 1->3', snapkitty_proofs:qra_route(1, 3)),
    check('qra_route 2->4', snapkitty_proofs:qra_route(2, 4)),
    check('qra_route 3->5', snapkitty_proofs:qra_route(3, 5)),
    check('qra_route 4->1', snapkitty_proofs:qra_route(4, 1)),
    check('qra_route 5->5 absorbing', snapkitty_proofs:qra_route(5, 5)),
    check('qra_deterministic 0', snapkitty_proofs:qra_deterministic(0)),
    check('qra_deterministic 1', snapkitty_proofs:qra_deterministic(1)),
    check('qra_deterministic 2', snapkitty_proofs:qra_deterministic(2)),
    check('qra_deterministic 3', snapkitty_proofs:qra_deterministic(3)),
    check('qra_deterministic 4', snapkitty_proofs:qra_deterministic(4)),
    check('qra_deterministic 5', snapkitty_proofs:qra_deterministic(5)),
    check('valid_gate 0->2', snapkitty_proofs:valid_gate(0, 2)),
    % I1: thermal window membership (the /3 predicate itself works).
    check('thermal_window 0,10,5', snapkitty_proofs:thermal_window(0, 10, 5)),
    check('thermal_window rejects 11', \+ snapkitty_proofs:thermal_window(0, 10, 11)),
    % I6: receipt formation.
    check('worm_receipt valid', snapkitty_proofs:worm_receipt(3, abc)),
    check('worm_receipt rejects height 0', \+ snapkitty_proofs:worm_receipt(0, abc)),
    check('witnesses_agree 5 proven/witnessed',
          snapkitty_proofs:witnesses_agree([proven, witnessed, proven, witnessed, proven])),
    check('witnesses_agree rejects bounded',
          \+ snapkitty_proofs:witnesses_agree([proven, witnessed, bounded, witnessed, proven])),
    check('canonical_receipt',
          snapkitty_proofs:canonical_receipt(inv,
              [proven, witnessed, proven, witnessed, proven],
              _{height:3, hash:abc, ed25519_sig:sig, invariant:inv})),
    % Epistemic roles.
    check('epistemic lean4 proven',
          snapkitty_proofs:epistemic_role(lean4_theorem, proven)),
    check('epistemic ed25519 assumed',
          snapkitty_proofs:epistemic_role(ed25519_security, assumed)),
    check('epistemic sha3 assumed',
          snapkitty_proofs:epistemic_role(sha3_collision_resistance, assumed)),
    check('not_collapsed proven/witnessed',
          snapkitty_proofs:not_collapsed(proven, witnessed)),
    % Sedona spine list (32 primes).
    snapkitty_proofs:sedona_primes(L),
    check('sedona_primes length 32', length(L, 32)),
    check('sedona_primes starts 2', L = [2|_]),
    check('sedona_primes ends 131', append(_, [131], L)),
    check('sedona_primes contains 97', member(97, L)),
    % KNOWN-BROKEN 1: thermal_window_ordered calls thermal_window/2.
    expect_error('thermal_window_ordered calls undefined thermal_window/2',
        snapkitty_proofs:thermal_window_ordered([1, 2], _),
        error(existence_error(procedure, snapkitty_proofs:thermal_window/2), _)),
    % KNOWN-BROKEN 2: five_pass calls undefined artifact/1.
    expect_error('five_pass calls undefined artifact/1',
        snapkitty_proofs:five_pass(_),
        error(existence_error(procedure, snapkitty_proofs:artifact/1), _)),
    % Deceit debt (deceit_debt.pl). DD-002, DD-026, DD-001, DD-003,
    % DD-005, DD-008, DD-012, DD-013, DD-015, DD-016, DD-030.
    check('dd002 verified claim has no deceit debt',
          \+ deceit_debt:deceit_debt(c1)),
    check('dd026 unknown evidence is deceit debt',
          deceit_debt:deceit_debt(c2)),
    check('dd026 unknown is unknown kind not known',
          deceit_debt:deceit_debt_unknown(c2)),
    check('dd026 unknown is not known kind',
          \+ deceit_debt:deceit_debt_known(c2)),
    check('dd026 unsupported is known deceit debt',
          deceit_debt:deceit_debt_known(c3)),
    check('dd002/026 not-claimed unknown has no deceit debt',
          \+ deceit_debt:deceit_debt(c4)),
    check('dd003 proof debt independent: c2 has both deceit and proof',
          deceit_debt:deceit_debt(c2)),
    check('dd003 proof debt independent: c2 has proof debt',
          deceit_debt:proof_debt(c2)),
    check('dd003 proof debt without deceit: c5 has proof debt only',
          deceit_debt:proof_debt(c5)),
    check('dd003 proof debt without deceit: c5 has no deceit debt',
          \+ deceit_debt:deceit_debt(c5)),
    check('dd015 direct dependency exposes',
          deceit_debt:exposed(c4, 2)),
    check('dd015 transitive dependency exposes',
          deceit_debt:exposed(c6, 3)),
    check('dd015 no exposure without deceit dependency',
          \+ deceit_debt:exposed(c1, 2)),
    check('dd016 dedup preserves membership',
          (deceit_debt:dedup([1, 2, 1, 3, 2], D), D = [1, 2, 3])),
    check('dd005 ledger conserves',
          deceit_debt:conserved([
              liability(l1, c2, e1, deceit, pending),
              liability(l2, c2, e1, proof, pending),
              liability(l4, c1, e3, proof, settled)])),
    check('dd008 settle is idempotent',
          (deceit_debt:settle([
              liability(l1, c2, e1, deceit, pending)], l1, Once),
           deceit_debt:settle(Once, l1, Twice), Once = Twice)),
    check('dd012 settle missing id is a no-op',
          (deceit_debt:settle([
              liability(l1, c2, e1, deceit, pending)], missing, Same),
           Same = [liability(l1, c2, e1, deceit, pending)])),
    check('dd013 settle preserves proof liability pending',
          (deceit_debt:settle([
              liability(l1, c2, e1, deceit, pending),
              liability(l2, c2, e1, proof, pending)], l1, Settled),
           member(liability(l2, c2, e1, proof, pending), Settled))),
    % prime_seal_32 fact states the true product (fixed 2026-11-30).
    snapkitty_proofs:prime_seal_32(Fact),
    product_list(L, True),
    check('prime_seal_32 fact equals true product', Fact =:= True),
    failures(N),
    (   N =:= 0
    ->  format('PROLOG: PASS~n'), halt(0)
    ;   format('PROLOG: FAIL (~w failures)~n', [N]), halt(1)
    ).
