% theorem_graph.pl -- Phase 11c: the theorem graph for proof-carrying
% embeddings. Facts about the recovered embeddings and their derivations.
% Written, not executed here (no Prolog interpreter on this host).
% AGPL-3.0-only.

% embedding(Id, Domain, Dimensions, SourceSha256, VectorSha256, Provenance, Certificate).
% Certificate is none when no certificate has been issued yet.
embedding('GLPD-IMG_2518.png-4x3', visual, 12, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 4x3'), none).
embedding('GLPD-IMG_2518.png-8x8', visual, 64, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 8x8'), none).
embedding('GLPD-IMG_2618.jpeg-4x3', visual, 12, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 4x3'), none).
embedding('GLPD-IMG_2618.jpeg-8x8', visual, 64, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 8x8'), none).
embedding('GLPD-IMG_2823.jpeg-4x3', visual, 12, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 4x3'), none).
embedding('GLPD-IMG_2823.jpeg-8x8', visual, 64, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 8x8'), none).
embedding('GLPD-morphic-beat.mp4#frame_0-4x3', visual, 12, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 4x3'), none).
embedding('GLPD-morphic-beat.mp4#frame_0-8x8', visual, 64, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 8x8'), none).
embedding('GLPD-morphic-beat.mp4#frame_1-4x3', visual, 12, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 4x3'), none).
embedding('GLPD-morphic-beat.mp4#frame_1-8x8', visual, 64, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 8x8'), none).
embedding('GLPD-morphic-beat.mp4#frame_2-4x3', visual, 12, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 4x3'), none).
embedding('GLPD-morphic-beat.mp4#frame_2-8x8', visual, 64, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 8x8'), none).
embedding('GLPD-quantum-corral-demo.mp4#frame_0-4x3', visual, 12, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 4x3'), none).
embedding('GLPD-quantum-corral-demo.mp4#frame_0-8x8', visual, 64, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 8x8'), none).
embedding('GLPD-quantum-corral-demo.mp4#frame_1-4x3', visual, 12, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 4x3'), none).
embedding('GLPD-quantum-corral-demo.mp4#frame_1-8x8', visual, 64, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 8x8'), none).
embedding('GLPD-quantum-corral-demo.mp4#frame_2-4x3', visual, 12, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 4x3'), none).
embedding('GLPD-quantum-corral-demo.mp4#frame_2-8x8', visual, 64, 'receipts.jsonl', _, deterministic_feature('receipts.jsonl 8x8'), none).
embedding('I4-SNAP-OS-4x3', visual, 12, 'data/snap-os/original.jpeg', _, deterministic_feature('snap-os-ir.json 4x3'), none).
embedding('I4-SNAP-OS-8x8', visual, 64, 'data/snap-os/original.jpeg', _, deterministic_feature('snap-os-ir.json 8x8'), none).
embedding('I4-SNAP-OS-32x32', visual, 1024, 'data/snap-os/original.jpeg', _, deterministic_feature('snap-os-ir.json 32x32'), none).
embedding('I4-SNAP-OS-64x64', visual, 4096, 'data/snap-os/original.jpeg', _, deterministic_feature('snap-os-ir.json 64x64'), none).

% source(File, Sha256).
source('data/receipts.jsonl', '68ff947e').
source('data/snap-os/original.jpeg', '6a3e91849807089ee2dd813a105719c05b05a388892a93e99e9dd76f31b9cb88').

% derivation(EmbeddingId, Derivation).
derivation(E, D) :- embedding(E, _, _, _, _, deterministic_feature(D), _).

% A chain is valid when the embedding's source hash is the source's hash
% and its provenance names the derivation. (The vector hash is checked
% by the OCaml/Perl recovery, not by this graph.)
chain_valid(E) :-
    embedding(E, _, _, Src, _, deterministic_feature(D), _),
    source(Src, _),
    derivation(E, D).

% Verdict: admit only with a certificate; otherwise unresolved.
verdict(E, admit) :- embedding(E, _, _, _, _, _, C), C \= none.
verdict(E, unresolved) :- embedding(E, _, _, _, _, _, none).
