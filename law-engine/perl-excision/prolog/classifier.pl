% SPDX-License-Identifier: AGPL-3.0-only
:- dynamic source_hash/2, receipt/2, checker_exit/2, obligation_evidence/2.
% P01 vo-exists alone never credit; P02 receipt must bind source; P03 discharge obligation-bound.
credit(O) :- source_hash(O,H), receipt(O,H), checker_exit(O,0).
discharge(O) :- credit(O), obligation_evidence(O,_).
:- initialization(main).
main :-
  ( credit(vo_only) -> writeln('P01=FAIL') ; writeln('P01=PASS') ),
  ( discharge(file_level) -> writeln('P03=FAIL') ; writeln('P03=PASS') ),
  assertz(source_hash(o1,h1)), assertz(receipt(o1,h2)), assertz(checker_exit(o1,0)),
  ( credit(o1) -> writeln('P02=FAIL') ; writeln('P02=PASS') ),
  assertz(receipt(o1,h1)), assertz(obligation_evidence(o1,e1)),
  ( discharge(o1) -> writeln('POSITIVE=PASS'), halt(0) ; writeln('POSITIVE=FAIL'), halt(1) ).
