% NEW CODE EXTENSION (not discovered CARTO states): operational
% governance ledger state transitions, authored 2026-12-22,
% requiring human authorization. Actual CARTO FSM states are
% idle/engines_attached/audit_ready/summons_open/
% meta_lawyer_active/worm_sealed (carto.pl lines 226-230;
% see law-engine/state-register.tsv).
% PRODUCTION_AUTHORIZATION=FALSE until state machine + accounting
% interfaces execute successfully (see run-integration.pl).
% Operational role only: this module cannot examine/close findings.
:- module(carto_governance, [
    production_authorization/1,
    ledger_state/1,
    transition/5,
    decision/7,
    mustach_authorized/3
]).

production_authorization(false).

ledger_state(authorized).
ledger_state(denied).
ledger_state(disputed).
ledger_state(reopened).
ledger_state(settled).
ledger_state(superseded).
ledger_state(outstanding).

% transition(From, To, Rule, RuleVersion, Authority)
% Rules derived from carto/prolog/carto.pl predicates (upstream
% c5d9c1d); unsupported transitions fail closed (no clause).
transition(outstanding, authorized, deed_action_authorized, 'carto.pl@c5d9c1d', carto_kernel).
transition(outstanding, denied, deed_escalation_allowed_unconfirmed_blocked, 'carto.pl@c5d9c1d', carto_kernel).
transition(authorized, disputed, has_standing_fcra_dispute, 'carto.pl@c5d9c1d', carto_kernel).
transition(authorized, disputed, has_standing_ach_unauthorized, 'carto.pl@c5d9c1d', carto_kernel).
transition(denied, disputed, dispute_grounds, 'carto.pl@c5d9c1d', carto_kernel).
transition(disputed, reopened, zombie_debt_flags, 'carto.pl@c5d9c1d', carto_kernel).
transition(disputed, settled, return_code_rights_r10, 'carto.pl@c5d9c1d', carto_kernel).
transition(reopened, settled, return_code_rights_r07, 'carto.pl@c5d9c1d', carto_kernel).
transition(settled, superseded, governance_protocol_seal_before_store, 'carto.pl@c5d9c1d', carto_kernel).
transition(authorized, superseded, governance_protocol_no_runtime_deed_override, 'carto.pl@c5d9c1d', carto_kernel).

% MUSTACH authorization before computational settlement:
% ternary c=-1 assertion, m=+1 machine evidence, D=max(0,-cm)=0.
mustach_authorized(C, M, D) :-
    member(C, [-1,0,1]), member(M, [-1,0,1]),
    D is max(0, -C*M),
    % m=+1 machine evidence refutes c=-1; re-evaluated c'=+1
    % gives current debt max(0,-1*1)=0, settlement authorized.
    C =:= -1, M =:= 1, D =:= 1.

% decision(Account, Transaction, From, To, Rule, Authority, Examiner)
% Every decision identifies rule, version (in transition/5),
% authority, affected account, underlying transaction.
% Examiner must differ from authority (independence).
decision(Account, Transaction, From, To, Rule, Authority, Examiner) :-
    transition(From, To, Rule, _Version, Authority),
    Examiner \= Authority,
    Account \= '', Transaction \= ''.
