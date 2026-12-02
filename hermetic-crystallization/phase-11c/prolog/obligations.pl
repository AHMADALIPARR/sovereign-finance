% obligations.pl -- Phase 11c: the proof obligations for proof-carrying
% embeddings. Each obligation is a claim that must be discharged by a
% kernel-checked proof, a verified run, or an explicit recorded decision.
% Written, not executed here (no Prolog interpreter on this host).
% AGPL-3.0-only.

:- consult(theorem_graph).

% obligation(Id, Kind, Status, Evidence).
% Kind: gram | boolean | spectral | provenance | certificate | retrieval.
% Status: discharged | open | blocked.
% Evidence: the file or receipt that discharges it, or the reason it is open.

% Gram-matrix contract (Coq GramMatrix.v).
obligation('gram-sym', gram, discharged, 'coq/GramMatrix.v gram_sym').
obligation('gram-diag-nonneg', gram, discharged, 'coq/GramMatrix.v gram_diag_nonneg').
obligation('gram-psd', gram, discharged, 'coq/GramMatrix.v gram_psd').
obligation('gram-quad-eq', gram, discharged, 'coq/GramMatrix.v gram_quad_eq').

% Boolean-product contract (Coq BooleanProduct.v).
obligation('bool-entry', boolean, discharged, 'coq/BooleanProduct.v cooccurrence_entry').
obligation('bool-sym', boolean, discharged, 'coq/BooleanProduct.v cooccurrence_sym').
obligation('bool-diag', boolean, discharged, 'coq/BooleanProduct.v cooccurrence_diag').

% Spectral bounds (Coq SpectralBounds.v).
obligation('spectral-energy-nonneg', spectral, discharged, 'coq/SpectralBounds.v spectral_energy_nonneg').
obligation('spectral-energy-le-1', spectral, discharged, 'coq/SpectralBounds.v spectral_energy_le_1').
obligation('spectral-energy-sum-1', spectral, discharged, 'coq/SpectralBounds.v spectral_energy_sum_1').
obligation('spectral-entropy-nonneg', spectral, discharged, 'coq/SpectralBounds.v spectral_entropy_nonneg').
obligation('spectral-entropy-le-log2', spectral, open, 'needs Jensen inequality; not stated in SpectralBounds.v').

% Provenance chain (Coq Provenance.v).
obligation('prov-chain-valid', provenance, discharged, 'coq/Provenance.v mk_chain_valid').
obligation('prov-chain-admits', provenance, discharged, 'coq/Provenance.v mk_chain_admits').

% Embedding IR (Coq EmbeddingIR.v).
obligation('ir-admitted', certificate, discharged, 'coq/EmbeddingIR.v mk_embedding_admitted').
obligation('ir-unresolved-no-cert', certificate, discharged, 'coq/EmbeddingIR.v unresolved_without_certificate').

% Certificates: all 22 recovered embeddings currently carry no certificate.
% A certificate can only be issued once CLOQ supports matrix-operation
% certificates (see the CLOQ extension obligation below).
obligation('cert-22-embeddings', certificate, open, 'all 22 records have certificate=null; CLOQ matrix-certificate support required').

% CLOQ extension: matrix-operation certificate support beyond the current
% linear-system checker (check_sound). This is the recorded next obligation.
obligation('cloq-matrix-certs', certificate, open, 'CLOQ extension: matrix-operation certificates (Gram, Boolean, spectral) beyond linear-system check_sound').

% Retrieval certificate (Coq RetrievalCertificate.v): deferred to the
% CLOQ extension; not written in this milestone.
obligation('retrieval-cert', retrieval, open, 'coq/RetrievalCertificate.v not written; deferred to CLOQ extension').

% The q port is written but not executed (no q runtime on this host).
obligation('q-gram', gram, open, 'q/gram.q written, not executed; needs a q runtime').
obligation('q-qr', gram, open, 'q/qr.q written, not executed; needs a q runtime').
obligation('q-svd', spectral, open, 'q/svd.q written, not executed; needs a q runtime').
obligation('q-similarity', retrieval, open, 'q/similarity.q written, not executed; needs a q runtime').

% Every embedding must have a verdict; unresolved is the honest verdict
% until a certificate is issued.
obligation(E, certificate, open, 'certificate=null; verdict unresolved') :-
    embedding(E, _, _, _, _, _, none).
