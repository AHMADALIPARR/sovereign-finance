/* SPDX-License-Identifier: AGPL-3.0-only */
/* Copyright (C) 2026 AHMADALIPARR */
/* ExactSMT relational correspondence (ADR-031).
   SWI-Prolog mirror of Coq ExactSMT.v: bvexpr, bvconstraint,
   width_consistent, blast_constraint, eval, solve_constraint.
   Booleans are true/false atoms; names are atoms; bit_atom x i is
   the atom x#'1'^i, exactly as in Coq (bit_atom = x ++ "#" ++ unary i).
   Run: swipl -g main -t halt exactsmt.pl
   Exit 0 iff every correspondence check passes. */

:- use_module(library(lists)).

/* ---------- booleans ---------- */

bnot(true, false).
bnot(false, true).

band(true, true, true).
band(true, false, false).
band(false, true, false).
band(false, false, false).

bor(true, _, true).
bor(false, true, true).
bor(false, false, false).

bxor(true, true, false).
bxor(true, false, true).
bxor(false, true, true).
bxor(false, false, false).

/* ---------- list helpers ---------- */

zeros(0, []).
zeros(N, [false|T]) :- N > 0, N1 is N - 1, zeros(N1, T).

drop(0, L, L).
drop(N, [_|T], R) :- N > 0, N1 is N - 1, drop(N1, T, R).

firstn(0, _, []).
firstn(N, [X|Xs], [X|Ys]) :- N > 0, N1 is N - 1, firstn(N1, Xs, Ys).
firstn(_, [], []).

seq(_, 0, []).
seq(S, N, [S|R]) :- N > 0, S1 is S + 1, N1 is N - 1, seq(S1, N1, R).

nodup([], []).
nodup([H|T], R) :- member(H, T), !, nodup(T, R).
nodup([H|T], [H|R]) :- nodup(T, R).

/* ---------- bitvector expressions: width, wf, vars ---------- */

bvwidth(bvvar(_, W), W).
bvwidth(bvconst(Bs), N) :- length(Bs, N).
bvwidth(bvadd(E1, _), W) :- bvwidth(E1, W).
bvwidth(bvsub(E1, _), W) :- bvwidth(E1, W).
bvwidth(bvmul(E1, _), W) :- bvwidth(E1, W).
bvwidth(bvand(E1, _), W) :- bvwidth(E1, W).
bvwidth(bvor(E1, _), W) :- bvwidth(E1, W).
bvwidth(bvxor(E1, _), W) :- bvwidth(E1, W).
bvwidth(bvnot(E), W) :- bvwidth(E, W).
bvwidth(bvshl(E, _), W) :- bvwidth(E, W).
bvwidth(bvshr(E, _), W) :- bvwidth(E, W).

bv_wf(bvvar(_, _)).
bv_wf(bvconst(_)).
bv_wf(bvadd(E1, E2)) :- bv_wf(E1), bv_wf(E2), bvwidth(E1, W), bvwidth(E2, W).
bv_wf(bvsub(E1, E2)) :- bv_wf(E1), bv_wf(E2), bvwidth(E1, W), bvwidth(E2, W).
bv_wf(bvmul(E1, E2)) :- bv_wf(E1), bv_wf(E2), bvwidth(E1, W), bvwidth(E2, W).
bv_wf(bvand(E1, E2)) :- bv_wf(E1), bv_wf(E2), bvwidth(E1, W), bvwidth(E2, W).
bv_wf(bvor(E1, E2)) :- bv_wf(E1), bv_wf(E2), bvwidth(E1, W), bvwidth(E2, W).
bv_wf(bvxor(E1, E2)) :- bv_wf(E1), bv_wf(E2), bvwidth(E1, W), bvwidth(E2, W).
bv_wf(bvnot(E)) :- bv_wf(E).
bv_wf(bvshl(E, _)) :- bv_wf(E).
bv_wf(bvshr(E, _)) :- bv_wf(E).

bv_vars(bvvar(X, W), [(X, W)]).
bv_vars(bvconst(_), []).
bv_vars(bvadd(E1, E2), Vs) :- bv_vars(E1, V1), bv_vars(E2, V2), append(V1, V2, Vs).
bv_vars(bvsub(E1, E2), Vs) :- bv_vars(E1, V1), bv_vars(E2, V2), append(V1, V2, Vs).
bv_vars(bvmul(E1, E2), Vs) :- bv_vars(E1, V1), bv_vars(E2, V2), append(V1, V2, Vs).
bv_vars(bvand(E1, E2), Vs) :- bv_vars(E1, V1), bv_vars(E2, V2), append(V1, V2, Vs).
bv_vars(bvor(E1, E2), Vs) :- bv_vars(E1, V1), bv_vars(E2, V2), append(V1, V2, Vs).
bv_vars(bvxor(E1, E2), Vs) :- bv_vars(E1, V1), bv_vars(E2, V2), append(V1, V2, Vs).
bv_vars(bvnot(E), Vs) :- bv_vars(E, Vs).
bv_vars(bvshl(E, _), Vs) :- bv_vars(E, Vs).
bv_vars(bvshr(E, _), Vs) :- bv_vars(E, Vs).

bvc_vars(bveq(E1, E2), Vs) :- bv_vars(E1, V1), bv_vars(E2, V2), append(V1, V2, Vs).
bvc_vars(bvult(E1, E2), Vs) :- bv_vars(E1, V1), bv_vars(E2, V2), append(V1, V2, Vs).
bvc_vars(bvslt(E1, E2), Vs) :- bv_vars(E1, V1), bv_vars(E2, V2), append(V1, V2, Vs).

bvc_wf(bveq(E1, E2)) :- bv_wf(E1), bv_wf(E2), bvwidth(E1, W), bvwidth(E2, W).
bvc_wf(bvult(E1, E2)) :- bv_wf(E1), bv_wf(E2), bvwidth(E1, W), bvwidth(E2, W).
bvc_wf(bvslt(E1, E2)) :- bv_wf(E1), bv_wf(E2), bvwidth(E1, W), bvwidth(E2, W).

/* A name carries no '#' (so bit_atom names cannot collide with it). */
no_hash(X) :- \+ sub_atom(X, _, _, _, '#').

/* ---------- width consistency validator (mirrors width_consistent) ---------- */

agree_with(X, _, (Y, _)) :- X \== Y.
agree_with(X, W, (X, W)).

width_consistent([]).
width_consistent([(X, W)|Rest]) :-
  maplist(agree_with(X, W), Rest),
  width_consistent(Rest).

/* ---------- bit arithmetic (faithful LSB-first ripple carry) ---------- */

xor3(X, Y, C, S) :- bxor(X, Y, T), bxor(T, C, S).
carry(X, Y, C, C1) :-
  band(X, Y, T1), bxor(X, Y, T2), band(C, T2, T3), bor(T1, T3, C1).

add_lsb([], _, _, []).
add_lsb(_, [], _, []).
add_lsb([X|Ar], [Y|Br], C, [S|Sr]) :-
  xor3(X, Y, C, S), carry(X, Y, C, C1), add_lsb(Ar, Br, C1, Sr).

add_bits(A, B, Out) :-
  reverse(A, Ar), reverse(B, Br),
  add_lsb(Ar, Br, false, Cr), reverse(Cr, Out).

sub_carry(X, Y, C, C1) :-
  bnot(Y, NY), band(X, NY, T1), bxor(X, NY, T2),
  band(C, T2, T3), bor(T1, T3, C1).

sub_lsb([], _, _, []).
sub_lsb(_, [], _, []).
sub_lsb([X|Ar], [Y|Br], C, [S|Sr]) :-
  bnot(Y, NY), xor3(X, NY, C, S), sub_carry(X, Y, C, C1),
  sub_lsb(Ar, Br, C1, Sr).

sub_bits(A, B, Out) :-
  reverse(A, Ar), reverse(B, Br),
  sub_lsb(Ar, Br, true, Cr), reverse(Cr, Out).

map_and([], _, []).
map_and([X|Xs], Y, [Z|Zs]) :- band(X, Y, Z), map_and(Xs, Y, Zs).

mul_lsb(_, [], N, Out) :- zeros(N, Out).
mul_lsb(_, _, 0, []).
mul_lsb(A, [Y|Br], N, Out) :-
  N > 0, N1 is N - 1,
  map_and(A, Y, Partial),
  mul_lsb(A, Br, N1, Rest0),
  add_lsb(Partial, [false|Rest0], false, Out).

mul_bits(A, B, Out) :-
  reverse(A, Ar), reverse(B, Br), length(A, N),
  mul_lsb(Ar, Br, N, Cr), reverse(Cr, Out).

shl_bits(Bs, N, Out) :-
  length(Bs, L), drop(N, Bs, D), zeros(N, Z),
  append(D, Z, T), firstn(L, T, Out).

shr_bits(Bs, N, Out) :-
  length(Bs, L), zeros(N, Z),
  append(Z, Bs, T), firstn(L, T, Out).

fit_width(W, Bs, Out) :-
  length(Bs, L),
  ( L >= W -> Drop is L - W, drop(Drop, Bs, Out)
  ; Pad is W - L, zeros(Pad, Z), append(Z, Bs, Out) ).

bits_to_nat([], 0).
bits_to_nat([B|Bs], N) :-
  bits_to_nat(Bs, N1), length(Bs, L),
  ( B == true -> N is 2^L + N1 ; N = N1 ).

signed_value([], 0).
signed_value([B|Bs], S) :-
  bits_to_nat([B|Bs], N), length([B|Bs], L),
  ( B == true -> S is N - 2^L ; S = N ).

/* ---------- bitvector evaluation ---------- */

bvlookup(X, [(X, Bs)|_], Bs).
bvlookup(X, [(Y, _)|Rest], Bs) :- X \== Y, bvlookup(X, Rest, Bs).
bvlookup(_, [], []).

map2(_, [], _, []).
map2(_, _, [], []).
map2(F, [X|Xs], [Y|Ys], [Z|Zs]) :- call(F, X, Y, Z), map2(F, Xs, Ys, Zs).

bveval(Env, bvvar(X, W), Out) :- bvlookup(X, Env, Bs), fit_width(W, Bs, Out).
bveval(_, bvconst(Bs), Bs).
bveval(Env, bvadd(E1, E2), Out) :- bveval(Env, E1, A), bveval(Env, E2, B), add_bits(A, B, Out).
bveval(Env, bvsub(E1, E2), Out) :- bveval(Env, E1, A), bveval(Env, E2, B), sub_bits(A, B, Out).
bveval(Env, bvmul(E1, E2), Out) :- bveval(Env, E1, A), bveval(Env, E2, B), mul_bits(A, B, Out).
bveval(Env, bvand(E1, E2), Out) :- bveval(Env, E1, A), bveval(Env, E2, B), map2(band, A, B, Out).
bveval(Env, bvor(E1, E2), Out) :- bveval(Env, E1, A), bveval(Env, E2, B), map2(bor, A, B, Out).
bveval(Env, bvxor(E1, E2), Out) :- bveval(Env, E1, A), bveval(Env, E2, B), map2(bxor, A, B, Out).
bveval(Env, bvnot(E), Out) :- bveval(Env, E, A), maplist(bnot, A, Out).
bveval(Env, bvshl(E, N), Out) :- bveval(Env, E, A), shl_bits(A, N, Out).
bveval(Env, bvshr(E, N), Out) :- bveval(Env, E, A), shr_bits(A, N, Out).

/* Semantic constraint satisfaction (mirrors bvconstraint_sat). */
bvconstraint_sat(Bv, bveq(E1, E2)) :-
  bveval(Bv, E1, V1), bveval(Bv, E2, V2), V1 == V2.
bvconstraint_sat(Bv, bvult(E1, E2)) :-
  bveval(Bv, E1, V1), bveval(Bv, E2, V2),
  bits_to_nat(V1, N1), bits_to_nat(V2, N2), N1 < N2.
bvconstraint_sat(Bv, bvslt(E1, E2)) :-
  bveval(Bv, E1, V1), bveval(Bv, E2, V2),
  signed_value(V1, S1), signed_value(V2, S2), S1 < S2.

/* ---------- propositional formulas (mirrors ExactPropSat.eval) ---------- */

lookup(X, [(X, B)|_], B).
lookup(X, [(Y, _)|Rest], B) :- X \== Y, lookup(X, Rest, B).
lookup(_, [], false).

feval(Env, atom(A), B) :- lookup(A, Env, B).
feval(Env, not(F), B) :- feval(Env, F, B1), bnot(B1, B).
feval(Env, and(F, G), B) :- feval(Env, F, B1), feval(Env, G, B2), band(B1, B2, B).

/* Formula combinators (mirrors fnot/fand/for_/fxor/fnand/true_f/false_f). */
fnot(P, not(P)).
fand(P, Q, and(P, Q)).
for_(P, Q, not(and(not(P), not(Q)))).
fxor(P, Q, and(For, not(and(P, Q)))) :- for_(P, Q, For).
fnand(P, Q, not(and(P, Q))).
true_f(not(and(atom(ff), not(atom(ff))))).
false_f(and(atom(ff), not(atom(ff)))).

/* ---------- formula circuits (mirror add_f/sub_f/mul_f/eq_f/ult_f/slt_f) ---------- */

add_f([], _, _, []).
add_f(_, [], _, []).
add_f([X|Ar], [Y|Br], C, [S|Sr]) :-
  fxor(X, Y, T1), fxor(T1, C, S),
  fand(X, Y, T2), fxor(X, Y, T3), fand(C, T3, T4), for_(T2, T4, C1),
  add_f(Ar, Br, C1, Sr).

sub_f([], _, _, []).
sub_f(_, [], _, []).
sub_f([X|Ar], [Y|Br], C, [S|Sr]) :-
  fnot(Y, NY), fxor(X, NY, T1), fxor(T1, C, S),
  fand(X, NY, T2), fxor(X, NY, T3), fand(C, T3, T4), for_(T2, T4, C1),
  sub_f(Ar, Br, C1, Sr).

repeat_f(0, []).
repeat_f(N, [FF|R]) :- N > 0, N1 is N - 1, false_f(FF), repeat_f(N1, R).

map_fand([], _, []).
map_fand([X|Xs], Y, [Z|Zs]) :- fand(X, Y, Z), map_fand(Xs, Y, Zs).

mul_f(_, [], N, Out) :- repeat_f(N, Out).
mul_f(_, _, 0, []).
mul_f(A, [Y|Br], N, Out) :-
  N > 0, N1 is N - 1,
  map_fand(A, Y, Partial),
  mul_f(A, Br, N1, Rest0), false_f(FF),
  add_f(Partial, [FF|Rest0], FF, Out).

eq_f([], _, F) :- true_f(F).
eq_f(_, [], F) :- true_f(F).
eq_f([X|Ar], [Y|Br], F) :-
  fxor(X, Y, T), fnot(T, NT), eq_f(Ar, Br, R), fand(NT, R, F).

ult_f([], _, F) :- false_f(F).
ult_f(_, [], F) :- false_f(F).
ult_f([X|Ar], [Y|Br], F) :-
  fnot(X, NX), fand(NX, Y, T1),
  fxor(X, Y, T2), fnot(T2, NT2), ult_f(Ar, Br, R),
  fand(NT2, R, T3), for_(T1, T3, F).

slt_f([], _, F) :- false_f(F).
slt_f(_, [], F) :- false_f(F).
slt_f([X|Ar], [Y|Br], F) :-
  fand(X, NY, T1), fnot(Y, NY),
  fxor(X, Y, T2), fnot(T2, NT2), ult_f([X|Ar], [Y|Br], R),
  fand(NT2, R, T3), for_(T1, T3, F).

/* ---------- bit-blasting (mirrors blast_bits / blast_constraint) ---------- */

unary(0, '').
unary(N, U) :- N > 0, N1 is N - 1, unary(N1, U1), atom_concat('1', U1, U).

bit_atom(X, I, A) :- unary(I, U), atom_concat(X, '#', XH), atom_concat(XH, U, A).

map_bit_atom(_, [], []).
map_bit_atom(X, [I|Is], [atom(A)|As]) :- bit_atom(X, I, A), map_bit_atom(X, Is, As).

map_const_bit([], []).
map_const_bit([true|Bs], [F|Fs]) :- true_f(F), map_const_bit(Bs, Fs).
map_const_bit([false|Bs], [F|Fs]) :- false_f(F), map_const_bit(Bs, Fs).

blast_bits(bvvar(X, W), Fs) :- seq(0, W, Is), map_bit_atom(X, Is, Fs).
blast_bits(bvconst(Bs), Fs) :- map_const_bit(Bs, Fs).
blast_bits(bvadd(E1, E2), Out) :-
  blast_bits(E1, F1), blast_bits(E2, F2),
  reverse(F1, R1), reverse(F2, R2), false_f(FF),
  add_f(R1, R2, FF, S), reverse(S, Out).
blast_bits(bvsub(E1, E2), Out) :-
  blast_bits(E1, F1), blast_bits(E2, F2),
  reverse(F1, R1), reverse(F2, R2), true_f(TF),
  sub_f(R1, R2, TF, S), reverse(S, Out).
blast_bits(bvmul(E1, E2), Out) :-
  blast_bits(E1, F1), blast_bits(E2, F2),
  reverse(F1, R1), reverse(F2, R2), bvwidth(E1, W),
  mul_f(R1, R2, W, S), reverse(S, Out).
blast_bits(bvand(E1, E2), Out) :- blast_bits(E1, F1), blast_bits(E2, F2), map2(fand, F1, F2, Out).
blast_bits(bvor(E1, E2), Out) :- blast_bits(E1, F1), blast_bits(E2, F2), map2(for_, F1, F2, Out).
blast_bits(bvxor(E1, E2), Out) :- blast_bits(E1, F1), blast_bits(E2, F2), map2(fxor, F1, F2, Out).
blast_bits(bvnot(E), Out) :- blast_bits(E, F), maplist(fnot, F, Out).
blast_bits(bvshl(E, N), Out) :-
  blast_bits(E, F), bvwidth(E, W),
  drop(N, F, D), repeat_f(N, Z), append(D, Z, T), firstn(W, T, Out).
blast_bits(bvshr(E, N), Out) :-
  blast_bits(E, F), bvwidth(E, W),
  repeat_f(N, Z), append(Z, F, T), firstn(W, T, Out).

blast_constraint(bveq(E1, E2), F) :- blast_bits(E1, A), blast_bits(E2, B), eq_f(A, B, F).
blast_constraint(bvult(E1, E2), F) :- blast_bits(E1, A), blast_bits(E2, B), ult_f(A, B, F).
blast_constraint(bvslt(E1, E2), F) :- blast_bits(E1, A), blast_bits(E2, B), slt_f(A, B, F).

/* ---------- env encoding (mirrors block_from / to_env) ---------- */

map_block(_, [], [], []).
map_block(X, [B|Bs], [I|Is], [(A, B)|R]) :- bit_atom(X, I, A), map_block(X, Bs, Is, R).

block_from(X, Bs, Start, Env) :-
  length(Bs, L), seq(Start, L, Is), map_block(X, Bs, Is, Env).

to_env([], []).
to_env([(X, Bs)|Rest], Env) :-
  block_from(X, Bs, 0, E1), to_env(Rest, E2), append(E1, E2, Env).

/* ---------- solver (mirrors check_bv / solve_constraint) ---------- */

check_bv(C, Bv, R) :- to_env(Bv, Env), blast_constraint(C, F), feval(Env, F, R).

all_bits(0, [[]]).
all_bits(N, Out) :-
  N > 0, N1 is N - 1, all_bits(N1, R),
  maplist(cons_true, R, T), maplist(cons_false, R, F), append(T, F, Out).
cons_true(L, [true|L]).
cons_false(L, [false|L]).

all_envs([], [[]]).
all_envs([(X, W)|Rest], Out) :-
  all_bits(W, Bss), all_envs(Rest, Envs),
  findall([(X, Bs)|E], (member(Bs, Bss), member(E, Envs)), Out).

solve_constraint(C, invalid) :- \+ bvc_wf(C).
solve_constraint(C, invalid) :-
  bvc_wf(C), bvc_vars(C, Vs), \+ width_consistent(Vs).
solve_constraint(C, sat(Bv)) :-
  bvc_wf(C), bvc_vars(C, Vs), width_consistent(Vs),
  nodup(Vs, Vars), all_envs(Vars, Envs),
  member(Bv, Envs), check_bv(C, Bv, true), !.
solve_constraint(C, unsat) :-
  bvc_wf(C), bvc_vars(C, Vs), width_consistent(Vs),
  nodup(Vs, Vars), all_envs(Vars, Envs),
  \+ (member(Bv, Envs), check_bv(C, Bv, true)).

/* ---------- correspondence checks ---------- */

check_case(Name, C, Expected) :-
  solve_constraint(C, Got),
  ( Got == Expected ->
      format('PASS ~w => ~w~n', [Name, Got])
  ; format('FAIL ~w: expected ~w, got ~w~n', [Name, Expected, Got]),
    fail
  ).

check_validator(Name, Vs, Expected) :-
  ( width_consistent(Vs) -> Got = true ; Got = false ),
  ( Got == Expected ->
      format('PASS ~w => ~w~n', [Name, Got])
  ; format('FAIL ~w: expected ~w, got ~w~n', [Name, Expected, Got]),
    fail
  ).

check_sat_witness(Name, Bv, C) :-
  ( bvconstraint_sat(Bv, C) ->
      format('PASS ~w: witness satisfies semantic constraint~n', [Name])
  ; format('FAIL ~w: witness does NOT satisfy semantic constraint~n', [Name]),
    fail
  ).

check_unsat_exhaustive(Name, C) :-
  bvc_vars(C, Vs), nodup(Vs, Vars), all_envs(Vars, Envs),
  ( \+ (member(Bv, Envs), bvconstraint_sat(Bv, C)) ->
      format('PASS ~w: no enumerated env satisfies~n', [Name])
  ; format('FAIL ~w: some enumerated env satisfies~n', [Name]),
    fail
  ).

run_checks :-
  check_case('x=0b10 (2-bit)',
    bveq(bvvar(x, 2), bvconst([true, false])),
    sat([(x, [true, false])])),
  check_case('x<0 unsigned (1-bit)',
    bvult(bvvar(x, 1), bvconst([false])),
    unsat),
  check_case('x<-1 signed (1-bit)',
    bvslt(bvvar(x, 1), bvconst([true])),
    unsat),
  check_case('x<0 signed (2-bit)',
    bvslt(bvvar(x, 2), bvconst([false, false])),
    sat([(x, [true, true])])),
  check_case('x+1<2 (2-bit)',
    bvult(bvadd(bvvar(x, 2), bvconst([false, true])), bvconst([true, false])),
    sat([(x, [true, true])])),
  check_case('x@2 vs x@3 (mixed width)',
    bveq(bvadd(bvvar(x, 2), bvvar(x, 3)), bvconst([false, false])),
    invalid),
  check_case('add width 2 + width 3 (ill-formed)',
    bveq(bvadd(bvvar(x, 2), bvvar(y, 3)), bvconst([false, false])),
    invalid),
  check_case('x=y (2-bit)',
    bveq(bvvar(x, 2), bvvar(y, 2)),
    sat([(x, [true, true]), (y, [true, true])])),
  check_case('x<x unsigned (2-bit)',
    bvult(bvvar(x, 2), bvvar(x, 2)),
    unsat),
  check_validator('width_consistent [(x,2),(x,3)]', [(x, 2), (x, 3)], false),
  check_validator('width_consistent [(x,2),(y,3)]', [(x, 2), (y, 3)], true),
  check_validator('width_consistent [(x,2),(x,2)]', [(x, 2), (x, 2)], true),
  check_sat_witness('witness x=0b10',
    [(x, [true, false])],
    bveq(bvvar(x, 2), bvconst([true, false]))),
  check_sat_witness('witness x<0 signed',
    [(x, [true, true])],
    bvslt(bvvar(x, 2), bvconst([false, false]))),
  check_unsat_exhaustive('exhaustive x<0 unsigned (1-bit)',
    bvult(bvvar(x, 1), bvconst([false]))),
  check_unsat_exhaustive('exhaustive x<-1 signed (1-bit)',
    bvslt(bvvar(x, 1), bvconst([true]))),
  format('ALL PROLOG CHECKS PASSED~n', []).

main :- ( run_checks -> halt(0) ; halt(1) ).
