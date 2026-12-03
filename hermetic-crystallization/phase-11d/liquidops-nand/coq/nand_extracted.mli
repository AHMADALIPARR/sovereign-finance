
type bool =
| True
| False

val negb : bool -> bool

type nat =
| O
| S of nat

type ('a, 'b) prod =
| Pair of 'a * 'b

val fst : ('a1, 'a2) prod -> 'a1

val snd : ('a1, 'a2) prod -> 'a2

type sumbool =
| Left
| Right

type uint =
| Nil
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
| Nil0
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

val mul : nat -> nat -> nat

val tail_add : nat -> nat -> nat

val tail_addmul : nat -> nat -> nat -> nat

val tail_mul : nat -> nat -> nat

val of_uint_acc : uint -> nat -> nat

val of_uint : uint -> nat

val of_hex_uint_acc : uint0 -> nat -> nat

val of_hex_uint : uint0 -> nat

val of_num_uint : uint1 -> nat

module Nat :
 sig
  val add : nat -> nat -> nat

  val mul : nat -> nat -> nat

  val sub : nat -> nat -> nat

  val eqb : nat -> nat -> bool

  val leb : nat -> nat -> bool

  val even : nat -> bool

  val odd : nat -> bool

  val pow : nat -> nat -> nat

  val divmod : nat -> nat -> nat -> nat -> (nat, nat) prod

  val div : nat -> nat -> nat

  val modulo : nat -> nat -> nat

  val eq_dec : nat -> nat -> sumbool
 end

val nandb : bool -> bool -> bool

type bits = nat -> bool

val bitOf : nat -> nat -> bool

val nandB : bits -> bits -> bits

val zeroB : bits

val ldiB : nat -> bits

val bits_to_nat_aux : bits -> nat -> nat

val bits_to_nat : bits -> nat

type regFile = nat -> bits

val reg_read : regFile -> nat -> bits

val reg_write : regFile -> nat -> bits -> regFile

type mem = nat -> nat

val mem_read : mem -> nat -> nat

val mem_write : mem -> nat -> nat -> mem

type instr =
| INand of nat * nat * nat
| IHalt
| ILoad of nat * nat * nat
| IStore of nat * nat * nat
| ILdi of nat * nat
| IJmp of nat
| IJz of nat * nat
| IInvalid of nat * nat * nat * nat

val field_op : nat -> nat

val field_dst : nat -> nat

val field_a : nat -> nat

val field_b : nat -> nat

val encode : instr -> nat

val decode : nat -> instr

type machine = { regs : regFile; mem0 : mem; pc : nat; halted : bool;
                 trap : bool }

val inc_pc : machine -> machine

val exec_instr : instr -> machine -> machine

val step : machine -> machine

val run : nat -> machine -> machine
