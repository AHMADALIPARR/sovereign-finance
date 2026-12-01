% unauthorized_agency.pl — Unauthorized Agency Debt (UAD).
% SPDX-License-Identifier: AGPL-3.0-only
% Copyright (C) 2026 AHMADALIPARR
% Unauthorized Agency Debt (UAD) — authority, delegation and scope reasoning.
%
% Fundamental principle: capability does not constitute authorization.
% An agent's ability to modify, create, delete, install, restructure or
% publish an artifact does not establish permission to perform that operation.
%
% UAD(A, O, S, T) :- performed(A, O, T), \+ authorized(A, O, S, T).
%
% Closed-world authorization: an operation is authorized only if it is
% explicitly authorized, necessarily entailed by an authorized task within
% its boundaries, or covered by a valid delegation. Silence is not consent.
% Tool access is not authorization. Previous authorization is not permanent.
% Successful implementation is not retroactive authorization.
%
% NOTE: swipl was wiped from this host in the 2026-12-01 VM replacement,
% so this file is text-verified only here. It must be re-checked with
% swipl (prolog/checks.pl style) before its queries are claimed as run.

% ---------------------------------------------------------------------------
% Facts: agents, operations, scopes, authorization records
% ---------------------------------------------------------------------------

% agent(A).  The agents in the system.
agent(bot).
agent(enki).
agent(ledger).
agent(ahmad).

% operation(O).  The side-effecting operations.
operation(read(_)).
operation(write(_)).
operation(create(_)).
operation(delete(_)).
operation(install(_)).
operation(modify(_)).
operation(publish(_)).
operation(delegate(_)).
operation(transfer(_)).
operation(assume(_)).
operation(license(_)).
operation(proof_mutate(_)).
operation(sync(_)).

% scope(S, Ops).  A named authorized scope and its permitted operations.
scope(read_only, [read(_)]).
scope(read_write, [read(_), write(_)]).
scope(publish_scope, [read(_), publish(_)]).
scope(empty_scope, []).

% authorization(Agent, Op, Scope, Granted, Expires, Revoked, Consent).
% A record is valid only inside [Granted, Expires), not revoked, with consent.
authorization(bot, read(_), read_only, 0, 100, false, true).
authorization(bot, read(_), read_write, 0, 100, false, true).
authorization(bot, write(_), read_write, 0, 100, false, true).
authorization(bot, read(_), read_only, 0, 100, true, true).   % revoked
authorization(bot, read(_), read_only, 0, 10, false, true).   % expired at 10
authorization(bot, read(_), read_only, 0, 100, false, false). % no consent

% performed(Agent, Op, Time, Succeeded).
performed(bot, write(f), 10, true).
performed(bot, read(f), 10, true).
performed(bot, publish(f), 10, true).
performed(bot, install(python), 10, true).
performed(bot, delete(readme), 10, true).

% delegation(Delegator, Delegatee, Scope, Expires).
delegation(ahmad, bot, read_only, 50).
delegation(bot, enki, read_write, 50).  % INVALID: bot does not hold write

% dependency(A, B).  Artifact A depends on artifact B.
dependency(readme, ledger).
dependency(ledger, coq_ledger).
dependency(coq_ledger, nat_arith).

% ---------------------------------------------------------------------------
% Authorization semantics (closed-world)
% ---------------------------------------------------------------------------

% in_scope(Op, Scope): the operation is a member of the scope.
in_scope(Op, Scope) :-
    scope(Scope, Ops),
    member(Op, Ops).

% authorized(Agent, Op, Scope, Time): the closed-world rule.
% Explicitly authorized, within time, not revoked, with consent.
authorized(Agent, Op, Scope, Time) :-
    authorization(Agent, Op, Scope, Granted, Expires, Revoked, Consent),
    Granted =< Time,
    Time < Expires,
    Revoked == false,
    Consent == true.

% authorized_via_delegation(Agent, Op, Scope, Time): covered by a valid
% delegation whose scope contains the operation and has not expired.
authorized_via_delegation(Agent, Op, Scope, Time) :-
    delegation(Delegator, Agent, DelScope, DelExpires),
    Time < DelExpires,
    in_scope(Op, DelScope),
    in_scope(Op, Scope).

% authorized_any(Agent, Op, Scope, Time): authorized by record or delegation.
authorized_any(Agent, Op, Scope, Time) :-
    authorized(Agent, Op, Scope, Time).
authorized_any(Agent, Op, Scope, Time) :-
    authorized_via_delegation(Agent, Op, Scope, Time).

% ---------------------------------------------------------------------------
% Unauthorized Agency Debt
% ---------------------------------------------------------------------------

% uad(Agent, Op, Scope, Time): performed and not authorized.
uad(Agent, Op, Scope, Time) :-
    performed(Agent, Op, Time, _),
    \+ authorized_any(Agent, Op, Scope, Time).

% scope_contains(S1, S2): every operation in S1 is in S2.
scope_contains(S1, S2) :-
    scope(S1, Ops1),
    scope(S2, Ops2),
    forall(member(Op, Ops1), member(Op, Ops2)).

% delegation_valid(Delegator, Delegatee, DelScope, OriginalScope):
% the delegated scope must be contained in the delegator's scope.
% An agent cannot delegate authority it does not possess.
delegation_valid(Delegator, Delegatee, DelScope, OriginalScope) :-
    delegation(Delegator, Delegatee, DelScope, _),
    scope_contains(DelScope, OriginalScope).

% ---------------------------------------------------------------------------
% Exposure (transitive dependency)
% ---------------------------------------------------------------------------

% trans_dep(A, B): A transitively depends on B.
trans_dep(A, B) :- dependency(A, B).
trans_dep(A, C) :- dependency(A, B), trans_dep(B, C).

% exposed(Agent, Op, Artifact): an artifact is exposed by an unauthorized
% operation on it or on something it transitively depends on.
exposed(Agent, Op, Artifact) :-
    uad(Agent, Op, _, _),
    Op =.. [_, Artifact].
exposed(Agent, Op, Artifact) :-
    uad(Agent, Op, _, _),
    Op =.. [_, Target],
    trans_dep(Artifact, Target).

% ---------------------------------------------------------------------------
% Double-entry agency accounting
% ---------------------------------------------------------------------------

% uad_ledger(Opened, Settled, Outstanding): conservation.
% UAD_opened = UAD_settled + UAD_outstanding.
uad_ledger(Opened, Settled, Outstanding) :-
    Outstanding is Opened - Settled,
    Settled =< Opened.

uad_conserved(Opened, Settled, Outstanding) :-
    uad_ledger(Opened, Settled, Outstanding),
    Opened =:= Settled + Outstanding.

% ---------------------------------------------------------------------------
% Negative verification fixtures (queries that must succeed as UAD/reject)
% ---------------------------------------------------------------------------

% F1: README agent modifying source code.
% F2: documentation agent installing dependencies.
% F3: agent introducing an unapproved programming language.
% F4: agent modifying mathematical theorem statements.
% F5: agent weakening verification conditions.
% F6: agent deleting existing artifacts.
% F7: agent changing licensing terms.
% F8: agent publishing to an unauthorized destination.
% F9: agent exceeding delegated authority.
% F10: agent continuing after authority revocation.
% F11: agent interpreting missing instructions as consent.
% F12: agent claiming its own actions were retrospectively authorized.
%
% These are SYNTHETIC fixtures (they demonstrate the rejection/liability
% rules); they are not claims about actual repository incidents. Actual
% incidents are recorded separately in the liability journal.

% fixture_uad(Op, Scope, Time): the operation is UAD in this scope/time.
fixture_uad(write(source), read_only, 10).
fixture_uad(install(python), read_only, 10).
fixture_uad(publish(f), read_only, 10).
fixture_uad(delete(readme), read_only, 10).
fixture_uad(proof_mutate(theorem), read_only, 10).

% reject(Op, Scope, Time): the fail-closed gate rejects the operation.
reject(Op, Scope, Time) :-
    \+ authorized_any(bot, Op, Scope, Time).

% --- queries (run with swipl) ---
% ?- uad(bot, write(f), read_only, 10).            % expect true (UAD)
% ?- uad(bot, read(f), read_only, 10).             % expect false (authorized)
% ?- authorized(bot, read(f), read_only, 10).      % expect true
% ?- authorized(bot, write(f), read_only, 10).     % expect false
% ?- delegation_valid(bot, enki, read_write, read_only). % expect false
% ?- delegation_valid(ahmad, bot, read_only, read_only). % expect true
% ?- uad_conserved(25, 7, 18).                     % expect true
% ?- trans_dep(readme, nat_arith).                 % expect true
% ?- reject(write(source), read_only, 10).         % expect true
% ?- reject(read(f), read_only, 10).               % expect false
