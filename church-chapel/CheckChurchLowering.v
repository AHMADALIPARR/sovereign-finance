(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001 *)
(* Assumption audit for ChurchLowering.v: every theorem must read *)
(* "Closed under the global context". *)

Require Import ChurchLowering.

Print Assumptions lower_add.
Print Assumptions lower_mul.
Print Assumptions reduce_pow.
Print Assumptions reduce_pow_fp.
Print Assumptions lower_exp_succ.
Print Assumptions church_lower_add.
Print Assumptions church_lower_mul.
Print Assumptions church_lower_exp_succ.
Print Assumptions field_val_reg32.
Print Assumptions mul_intermediate_64.
Print Assumptions mul_needs_64.
Print Assumptions ntt_index_addr16.
Print Assumptions byte_of_bound.
Print Assumptions le_roundtrip.
Print Assumptions ntt_val_reg32.
Print Assumptions ntt_inv_val_reg32.
Print Assumptions ntt4_fwd_val_reg32.
Print Assumptions ntt4_inv_val_reg32.
Print Assumptions ntt8_fwd_val_reg32.
Print Assumptions ntt8_inv_val_reg32.
