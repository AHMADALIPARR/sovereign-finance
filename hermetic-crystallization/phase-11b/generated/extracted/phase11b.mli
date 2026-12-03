
type bool =
| True
| False

val negb : bool -> bool

type nat =
| O
| S of nat

type 'a option =
| Some of 'a
| None

type ('a, 'b) prod =
| Pair of 'a * 'b

val fst : ('a1, 'a2) prod -> 'a1

val snd : ('a1, 'a2) prod -> 'a2

type 'a list =
| Nil
| Cons of 'a * 'a list

val length : 'a1 list -> nat

val app : 'a1 list -> 'a1 list -> 'a1 list

type comparison =
| Eq
| Lt
| Gt

val compOpp : comparison -> comparison

type sumbool =
| Left
| Right

type uint =
| Nil0
| D0 of uint
| D1 of uint
| D2 of uint
| D3 of uint
| D4 of uint
| D5 of uint
| D6 of uint
| D7 of uint
| D8 of uint
| D9 of uint

type uint0 =
| Nil1
| D10 of uint0
| D11 of uint0
| D12 of uint0
| D13 of uint0
| D14 of uint0
| D15 of uint0
| D16 of uint0
| D17 of uint0
| D18 of uint0
| D19 of uint0
| Da of uint0
| Db of uint0
| Dc of uint0
| Dd of uint0
| De of uint0
| Df of uint0

type uint1 =
| UIntDecimal of uint
| UIntHexadecimal of uint0

val add : nat -> nat -> nat

val tail_add : nat -> nat -> nat

val tail_addmul : nat -> nat -> nat -> nat

val tail_mul : nat -> nat -> nat

val of_uint_acc : uint -> nat -> nat

val of_uint : uint -> nat

val of_hex_uint_acc : uint0 -> nat -> nat

val of_hex_uint : uint0 -> nat

val of_num_uint : uint1 -> nat

type positive =
| XI of positive
| XO of positive
| XH

type n =
| N0
| Npos of positive

type z =
| Z0
| Zpos of positive
| Zneg of positive

module Nat :
 sig
  val leb : nat -> nat -> bool

  val ltb : nat -> nat -> bool

  val eq_dec : nat -> nat -> sumbool
 end

module Pos :
 sig
  type mask =
  | IsNul
  | IsPos of positive
  | IsNeg
 end

module Coq_Pos :
 sig
  val succ : positive -> positive

  val add : positive -> positive -> positive

  val add_carry : positive -> positive -> positive

  val pred_double : positive -> positive

  val pred_N : positive -> n

  type mask = Pos.mask =
  | IsNul
  | IsPos of positive
  | IsNeg

  val succ_double_mask : mask -> mask

  val double_mask : mask -> mask

  val double_pred_mask : positive -> mask

  val sub_mask : positive -> positive -> mask

  val sub_mask_carry : positive -> positive -> mask

  val mul : positive -> positive -> positive

  val iter : ('a1 -> 'a1) -> 'a1 -> positive -> 'a1

  val div2 : positive -> positive

  val div2_up : positive -> positive

  val compare_cont : comparison -> positive -> positive -> comparison

  val compare : positive -> positive -> comparison

  val eqb : positive -> positive -> bool

  val coq_Nsucc_double : n -> n

  val coq_Ndouble : n -> n

  val coq_lor : positive -> positive -> positive

  val coq_land : positive -> positive -> n

  val ldiff : positive -> positive -> n

  val coq_lxor : positive -> positive -> n

  val iter_op : ('a1 -> 'a1 -> 'a1) -> positive -> 'a1 -> 'a1

  val to_nat : positive -> nat

  val of_succ_nat : nat -> positive

  val eq_dec : positive -> positive -> sumbool
 end

module N :
 sig
  val succ_double : n -> n

  val double : n -> n

  val succ_pos : n -> positive

  val sub : n -> n -> n

  val compare : n -> n -> comparison

  val leb : n -> n -> bool

  val pos_div_eucl : positive -> n -> (n, n) prod

  val coq_lor : n -> n -> n

  val ldiff : n -> n -> n

  val coq_lxor : n -> n -> n
 end

module Z :
 sig
  val double : z -> z

  val succ_double : z -> z

  val pred_double : z -> z

  val pos_sub : positive -> positive -> z

  val add : z -> z -> z

  val opp : z -> z

  val sub : z -> z -> z

  val mul : z -> z -> z

  val pow_pos : z -> positive -> z

  val pow : z -> z -> z

  val compare : z -> z -> comparison

  val leb : z -> z -> bool

  val ltb : z -> z -> bool

  val eqb : z -> z -> bool

  val min : z -> z -> z

  val to_nat : z -> nat

  val of_nat : nat -> z

  val of_N : n -> z

  val quotrem : z -> z -> (z, z) prod

  val quot : z -> z -> z

  val rem : z -> z -> z

  val odd : z -> bool

  val div2 : z -> z

  val shiftl : z -> z -> z

  val shiftr : z -> z -> z

  val coq_land : z -> z -> z

  val coq_lxor : z -> z -> z

  val eq_dec : z -> z -> sumbool
 end

val nth_error : 'a1 list -> nat -> 'a1 option

val list_eq_dec : ('a1 -> 'a1 -> sumbool) -> 'a1 list -> 'a1 list -> sumbool

val fold_left : ('a1 -> 'a2 -> 'a1) -> 'a2 list -> 'a1 -> 'a1

val firstn : nat -> 'a1 list -> 'a1 list

val skipn : nat -> 'a1 list -> 'a1 list

val int64_min : z

val int64_max : z

val in_int64_b : z -> bool

type fail =
| FNone
| FStackUnderflow
| FStackOverflow
| FDivByZero
| FBadAddress
| FBadJump
| FCallUnderflow
| FStepLimit
| FNotHalted
| FArithOverflow

type instr =
| LIT of z
| LOD of z
| STO of z
| ADD
| SUB
| MUL
| DIV
| MOD
| NEG
| EQ
| NE
| LT
| LE
| GT
| GE
| JMP of z
| JZ of z
| CALL of z
| RET
| HALT
| PRINT
| DUP
| DROP
| SWAP
| ALOAD
| ASTORE
| ALEN

val stack_max : nat

val call_max : nat

val default_max_steps : nat

type state = { st_pc : nat; st_stack : z list; st_calls : nat list;
               st_mem : (nat -> z); st_out : z list; st_steps : nat;
               st_fail : fail option }

val init_state : state

val advance : nat -> state -> state

val with_fail : fail -> state -> state

val checked_add : z -> z -> z option

val checked_sub : z -> z -> z option

val checked_mul : z -> z -> z option

val checked_neg : z -> z option

val checked_div : z -> z -> z option

val checked_mod : z -> z -> z option

type binop =
| BAdd
| BSub
| BMul
| BDiv
| BMod
| BEq
| BNe
| BLt
| BLe
| BGt
| BGe

type prog = instr list

val set_pc : nat -> state -> state

val set_stack : z list -> state -> state

val set_calls : nat list -> state -> state

val set_mem : (nat -> z) -> state -> state

val set_out : z list -> state -> state

val tick : state -> state

val pop1 : z list -> (z, z list) prod option

val push1 : z -> z list -> z list option

val mem_update : (nat -> z) -> nat -> z -> nat -> z

val valid_target : prog -> z -> bool

val jump_to : prog -> z -> state -> state

val binop_exec : (z -> z -> z option) -> fail -> state -> state

val divop : (z -> z -> z option) -> state -> state

val cmpop : (z -> z -> bool) -> state -> state

val unop : (z -> z option) -> fail -> state -> state

val exec : prog -> instr -> state -> state

val step : prog -> state -> state

val run : nat -> prog -> state -> state

val run_default : prog -> state -> state

type outcome =
| OHalted
| OFailed of fail
| OStepLimit

val outcome_of : state -> outcome

type aexpr =
| AInt of z
| AVar of nat
| ANeg of aexpr
| ABin of binop * aexpr * aexpr

val binop_instr : binop -> instr

val compile : aexpr -> instr list

val internal_positive_beq : positive -> positive -> bool

val internal_Z_beq : z -> z -> bool

val instr_beq : instr -> instr -> bool

val instr_eq_dec : instr -> instr -> sumbool

val validate : aexpr -> instr list -> bool

val crc_poly : z

val crc_init : z

val crc_step : z -> nat -> z

val crc32 : z -> z list -> z

val crc32_of : z list -> z

val be_to_Z : z list -> z

val ksb_magic : z list

val unwrap : z list -> z list option

type dyadic = (z, z) prod

val fp64_decode : z list -> dyadic option

val residual_num : dyadic -> dyadic -> dyadic -> z

val residual_zero : dyadic -> dyadic -> dyadic -> bool

val decode_two : z list -> (dyadic, dyadic) prod option

val decode_one : z list -> dyadic option

val bridge_check : z list -> z list -> bool
