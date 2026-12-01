// Port of crates/quantabeta-core/src/worm.rs
// SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
// Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
// Layer 6: Bifrost WORM factor registry. SHA-256 chain.
module quantabeta

import crypto.sha256
import time

pub struct FactorArtifact {
pub mut:
	factor_id            string
	arithmetic_invariant string
	proof_hash           string
	code_hash            string
	sharpe_low           string
	sharpe_high          string
	pnl                  string
	entropy_signature    string
	operator             string
	timestamp            u64
	previous_seal        ?string
	seal                 string
}

fn seal_content(a FactorArtifact, prev string) string {
	return [a.factor_id, a.arithmetic_invariant, a.proof_hash, a.code_hash, a.pnl, a.entropy_signature,
		a.operator, a.timestamp.str(), prev].join('|')
}

// FactorArtifact::new - timestamp is SystemTime::now() in UNIX seconds
pub fn new_factor_artifact(factor_id string, arithmetic_invariant string, proof_hash string, code_hash string, sharpe_low string, sharpe_high string, pnl string, entropy_signature string, operator string, previous_seal ?string) FactorArtifact {
	mut a := FactorArtifact{
		factor_id:            factor_id
		arithmetic_invariant: arithmetic_invariant
		proof_hash:           proof_hash
		code_hash:            code_hash
		sharpe_low:           sharpe_low
		sharpe_high:          sharpe_high
		pnl:                  pnl
		entropy_signature:    entropy_signature
		operator:             operator
		timestamp:            u64(time.now().unix())
		previous_seal:        previous_seal
	}
	prev := previous_seal or { 'GENESIS' }
	a.seal = sha256.sum(seal_content(a, prev).bytes()).hex()
	return a
}

// Append-only WORM ledger for alpha factors
pub struct FactorLedger {
mut:
	entries []FactorArtifact
}

pub fn new_factor_ledger() FactorLedger {
	return FactorLedger{}
}

pub fn (mut l FactorLedger) append(artifact FactorArtifact) FactorArtifact {
	mut a := artifact
	if l.entries.len > 0 {
		last := l.entries.last()
		a.previous_seal = last.seal
		a.seal = sha256.sum(seal_content(a, last.seal).bytes()).hex()
	}
	l.entries << a
	return l.entries.last()
}

pub fn (l FactorLedger) verify_chain() bool {
	for i in 1 .. l.entries.len {
		prev := l.entries[i].previous_seal or { return false }
		if prev != l.entries[i - 1].seal {
			return false
		}
	}
	return true
}

pub fn (l FactorLedger) len() int {
	return l.entries.len
}

pub fn (l FactorLedger) entries() []FactorArtifact {
	return l.entries
}
