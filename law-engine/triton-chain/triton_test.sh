#!/bin/sh
# triton_test.sh -- TRITON_TEST for chain.rexx.
# Runs the cobol-transformer chain test and prints its output.
# Usage: triton_test.sh chain --exact --nocapture
# Exit 0 iff the chain test passes and FAMILIES scalar == vector.
export PATH="$HOME/.cargo/bin:$PATH"
cd "$(dirname "$0")/../idiom-stack/cobol-transformer" || exit 1
cargo test --test triton_chain_test chain -- --exact --nocapture 2>&1
