% NEW CODE EXTENSION (not discovered CARTO states): independent
% examination remediation docket lifecycle, authored 2026-12-22,
% requiring human authorization. See state-register.tsv.
% Separate from operational governance (governance.pl).
% Examiner cannot authorize own decision; developer cannot close
% own finding. Original adverse opinion preserved; subsequent
% opinion is a separate attributable superseding examination.
% PRODUCTION_AUTHORIZATION=FALSE.
:- module(carto_examination, [
    lifecycle_transition/3,
    can_close/3,
    opinion/4
]).

% lifecycle_transition(From, To, ActorRole)
lifecycle_transition(issued, acknowledged, developer).
lifecycle_transition(acknowledged, remediation_submitted, developer).
lifecycle_transition(remediation_submitted, independently_examined, examiner).
lifecycle_transition(independently_examined, closed, examiner).
lifecycle_transition(independently_examined, outstanding, examiner).
lifecycle_transition(outstanding, remediation_submitted, developer).

% can_close(FindingAuthor, Closer, Examiner): closer is examiner,
% distinct from finding author/developer.
can_close(Author, Closer, Examiner) :-
    Closer = Examiner, Closer \= Author.

% opinion(Target, Examiner, Opinion, Supersedes)
opinion(pr183, carto, adverse, none).
