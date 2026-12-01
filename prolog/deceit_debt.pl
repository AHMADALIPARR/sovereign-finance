% deceit_debt.pl - Deceit Debt relational classification.
% SPDX-License-Identifier: AGPL-3.0-only
% Copyright (C) 2026 AHMADALIPARR
%
% Relational classification, dependency reasoning, and unsupported-status
% detection for deceit debt. Companion: lean/DeceitDebt.lean (constructive
% core), coq/DeceitDebt.v (exact-Q accounting), haskell/DeceitDebt.hs
% (executable model).
%
% A claim carries deceit debt exactly when it is asserted as verified
% and its evidence is NOT verified:
%   deceit_debt(C) :- claimed(C, claimed_verified), evidence(C, E), E \= verified.
%
% Test fixtures below are SYNTHETIC (labeled as such); they exercise the
% rules. Real repository discrepancies are in audit/deceit-fixtures.md
% and are verified against the actual tree before being recorded.
:- module(deceit_debt, [
    claim/3,
    deceit_debt/1,
    deceit_debt_known/1,
    deceit_debt_unknown/1,
    proof_debt/1,
    liability/5,
    depends_on/2,
    exposed/2,
    exposed/3,
    classify/2,
    conserved/1,
    settle/3,
    dedup/2
]).

% claim(Id, ClaimedStatus, EvidenceStatus).
% ClaimedStatus: claimed_verified | not_claimed.
% EvidenceStatus: verified | unknown | unsupported.
% SYNTHETIC fixtures (exercise the rules; not repository claims).
claim(c1, claimed_verified, verified).
claim(c2, claimed_verified, unknown).
claim(c3, claimed_verified, unsupported).
claim(c4, not_claimed, unknown).
claim(c5, not_claimed, unsupported).
claim(c6, claimed_verified, verified).

% The foundational relation: claimed verified AND evidence not verified.
deceit_debt(C) :-
    claim(C, claimed_verified, E),
    E \= verified.

% Verified absence of adequate evidence.
deceit_debt_known(C) :-
    claim(C, claimed_verified, unsupported).

% Evidence status currently unknown.
deceit_debt_unknown(C) :-
    claim(C, claimed_verified, unknown).

% Proof debt: the proposition is unresolved (evidence not verified),
% independent of whether it is claimed verified.
proof_debt(C) :-
    claim(C, _, E),
    E \= verified.

% liability(Id, ClaimId, EvidenceRef, Class, Status).
% Class: one of the ten liability classes. Status: pending | settled.
% SYNTHETIC fixture ledger.
liability(l1, c2, e1, deceit, pending).
liability(l2, c2, e1, proof, pending).
liability(l3, c3, e2, deceit, pending).
liability(l4, c1, e3, proof, settled).

% depends_on(A, B): claim A depends on claim B. SYNTHETIC fixture graph.
depends_on(c4, c2).
depends_on(c5, c3).
depends_on(c6, c4).

% exposed(C, Fuel): C transitively depends (within Fuel steps) on a
% claim carrying deceit debt. Fuel bounds the search so cyclic graphs
% terminate (strongly connected components do not diverge).
exposed(C, Fuel) :-
    exposed(C, Fuel, []).

exposed(C, Fuel, Seen) :-
    Fuel > 0,
    depends_on(C, B),
    (   deceit_debt(B)
    ->  true
    ;   Fuel1 is Fuel - 1,
        \+ member(B, Seen),
        exposed(B, Fuel1, [B|Seen])
    ).

% classify(Claim, Class): the liability class a claim generates.
% A single claim may generate several classes; this gives the primary
% one for each case. Deceit debt is distinct from proof debt.
classify(C, deceit) :- deceit_debt(C).
classify(C, proof) :- proof_debt(C), \+ deceit_debt(C).
classify(C, provenance) :- claim(C, _, unknown).
classify(C, verification) :- claim(C, claimed_verified, unknown).

% conserved(Ledger): opened = settled + outstanding, where the ledger
% is a list of liability/5 terms.
conserved(Ledger) :-
    length(Ledger, N),
    include(is_settled, Ledger, Settled),
    include(is_pending, Ledger, Pending),
    length(Settled, S),
    length(Pending, P),
    N =:= S + P.

is_settled(liability(_, _, _, _, settled)).
is_pending(liability(_, _, _, _, pending)).

% settle(Ledger, Id, SettledLedger): settle the liability with the
% given id; every other entry is unchanged. Settling a missing id
% leaves the ledger unchanged.
settle([], _, []).
settle([liability(Id, C, E, Cl, _) | Rest],
       Id,
       [liability(Id, C, E, Cl, settled) | SettledRest]) :-
    !,
    settle(Rest, Id, SettledRest).
settle([H | Rest], Id, [H | SettledRest]) :-
    settle(Rest, Id, SettledRest).

% dedup(List, Deduped): remove duplicates, keeping the FIRST occurrence
% of each element, preserving membership. Shared dependencies do not
% manufacture duplicate liabilities.
dedup(L, D) :- dedup_acc(L, [], D).

dedup_acc([], _, []).
dedup_acc([X | Xs], Seen, [X | Rest]) :-
    \+ member(X, Seen),
    dedup_acc(Xs, [X | Seen], Rest).
dedup_acc([X | Xs], Seen, Rest) :-
    member(X, Seen),
    dedup_acc(Xs, Seen, Rest).
