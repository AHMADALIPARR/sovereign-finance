
type bool =
| True
| False

type nat =
| O
| S of nat

type 'a option =
| Some of 'a
| None

type ('a, 'b) prod =
| Pair of 'a * 'b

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

module Pos :
 sig
  val succ : positive -> positive

  val add : positive -> positive -> positive

  val add_carry : positive -> positive -> positive

  val pred_double : positive -> positive

  val pred_N : positive -> n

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

  val of_succ_nat : nat -> positive

  val eq_dec : positive -> positive -> sumbool
 end

module N :
 sig
  val succ_pos : n -> positive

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

  val eqb : z -> z -> bool

  val min : z -> z -> z

  val of_nat : nat -> z

  val of_N : n -> z

  val odd : z -> bool

  val div2 : z -> z

  val shiftl : z -> z -> z

  val shiftr : z -> z -> z

  val coq_land : z -> z -> z

  val coq_lxor : z -> z -> z

  val eq_dec : z -> z -> sumbool
 end

val list_eq_dec : ('a1 -> 'a1 -> sumbool) -> 'a1 list -> 'a1 list -> sumbool

val fold_left : ('a1 -> 'a2 -> 'a1) -> 'a2 list -> 'a1 -> 'a1

val firstn : nat -> 'a1 list -> 'a1 list

val skipn : nat -> 'a1 list -> 'a1 list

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

type aexpr =
| AInt of z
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
