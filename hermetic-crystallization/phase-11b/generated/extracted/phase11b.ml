
type bool =
| True
| False

(** val negb : bool -> bool **)

let negb = function
| True -> False
| False -> True

type nat =
| O
| S of nat

type 'a option =
| Some of 'a
| None

type ('a, 'b) prod =
| Pair of 'a * 'b

(** val fst : ('a1, 'a2) prod -> 'a1 **)

let fst = function
| Pair (x, _) -> x

(** val snd : ('a1, 'a2) prod -> 'a2 **)

let snd = function
| Pair (_, y) -> y

type 'a list =
| Nil
| Cons of 'a * 'a list

(** val length : 'a1 list -> nat **)

let rec length = function
| Nil -> O
| Cons (_, l') -> S (length l')

(** val app : 'a1 list -> 'a1 list -> 'a1 list **)

let rec app l m =
  match l with
  | Nil -> m
  | Cons (a, l1) -> Cons (a, (app l1 m))

type comparison =
| Eq
| Lt
| Gt

(** val compOpp : comparison -> comparison **)

let compOpp = function
| Eq -> Eq
| Lt -> Gt
| Gt -> Lt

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

module Coq__1 = struct
 (** val add : nat -> nat -> nat **)

 let rec add n0 m =
   match n0 with
   | O -> m
   | S p -> S (add p m)
end
include Coq__1

(** val tail_add : nat -> nat -> nat **)

let rec tail_add n0 m =
  match n0 with
  | O -> m
  | S n1 -> tail_add n1 (S m)

(** val tail_addmul : nat -> nat -> nat -> nat **)

let rec tail_addmul r n0 m =
  match n0 with
  | O -> r
  | S n1 -> tail_addmul (tail_add m r) n1 m

(** val tail_mul : nat -> nat -> nat **)

let tail_mul n0 m =
  tail_addmul O n0 m

(** val of_uint_acc : uint -> nat -> nat **)

let rec of_uint_acc d acc =
  match d with
  | Nil0 -> acc
  | D0 d0 ->
    of_uint_acc d0 (tail_mul (S (S (S (S (S (S (S (S (S (S O)))))))))) acc)
  | D1 d0 ->
    of_uint_acc d0 (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S O)))))))))) acc))
  | D2 d0 ->
    of_uint_acc d0 (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S O)))))))))) acc)))
  | D3 d0 ->
    of_uint_acc d0 (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S O)))))))))) acc))))
  | D4 d0 ->
    of_uint_acc d0 (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S O)))))))))) acc)))))
  | D5 d0 ->
    of_uint_acc d0 (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S O)))))))))) acc))))))
  | D6 d0 ->
    of_uint_acc d0 (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S O)))))))))) acc)))))))
  | D7 d0 ->
    of_uint_acc d0 (S (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S O)))))))))) acc))))))))
  | D8 d0 ->
    of_uint_acc d0 (S (S (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S O)))))))))) acc)))))))))
  | D9 d0 ->
    of_uint_acc d0 (S (S (S (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S O)))))))))) acc))))))))))

(** val of_uint : uint -> nat **)

let of_uint d =
  of_uint_acc d O

(** val of_hex_uint_acc : uint0 -> nat -> nat **)

let rec of_hex_uint_acc d acc =
  match d with
  | Nil1 -> acc
  | D10 d0 ->
    of_hex_uint_acc d0
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc)
  | D11 d0 ->
    of_hex_uint_acc d0 (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc))
  | D12 d0 ->
    of_hex_uint_acc d0 (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc)))
  | D13 d0 ->
    of_hex_uint_acc d0 (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc))))
  | D14 d0 ->
    of_hex_uint_acc d0 (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc)))))
  | D15 d0 ->
    of_hex_uint_acc d0 (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc))))))
  | D16 d0 ->
    of_hex_uint_acc d0 (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc)))))))
  | D17 d0 ->
    of_hex_uint_acc d0 (S (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc))))))))
  | D18 d0 ->
    of_hex_uint_acc d0 (S (S (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc)))))))))
  | D19 d0 ->
    of_hex_uint_acc d0 (S (S (S (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc))))))))))
  | Da d0 ->
    of_hex_uint_acc d0 (S (S (S (S (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc)))))))))))
  | Db d0 ->
    of_hex_uint_acc d0 (S (S (S (S (S (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc))))))))))))
  | Dc d0 ->
    of_hex_uint_acc d0 (S (S (S (S (S (S (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc)))))))))))))
  | Dd d0 ->
    of_hex_uint_acc d0 (S (S (S (S (S (S (S (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc))))))))))))))
  | De d0 ->
    of_hex_uint_acc d0 (S (S (S (S (S (S (S (S (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc)))))))))))))))
  | Df d0 ->
    of_hex_uint_acc d0 (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
      (tail_mul (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) acc))))))))))))))))

(** val of_hex_uint : uint0 -> nat **)

let of_hex_uint d =
  of_hex_uint_acc d O

(** val of_num_uint : uint1 -> nat **)

let of_num_uint = function
| UIntDecimal d0 -> of_uint d0
| UIntHexadecimal d0 -> of_hex_uint d0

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

module Nat =
 struct
  (** val leb : nat -> nat -> bool **)

  let rec leb n0 m =
    match n0 with
    | O -> True
    | S n' -> (match m with
               | O -> False
               | S m' -> leb n' m')

  (** val ltb : nat -> nat -> bool **)

  let ltb n0 m =
    leb (S n0) m

  (** val eq_dec : nat -> nat -> sumbool **)

  let rec eq_dec n0 m =
    match n0 with
    | O -> (match m with
            | O -> Left
            | S _ -> Right)
    | S n1 -> (match m with
               | O -> Right
               | S n2 -> eq_dec n1 n2)
 end

module Pos =
 struct
  type mask =
  | IsNul
  | IsPos of positive
  | IsNeg
 end

module Coq_Pos =
 struct
  (** val succ : positive -> positive **)

  let rec succ = function
  | XI p -> XO (succ p)
  | XO p -> XI p
  | XH -> XO XH

  (** val add : positive -> positive -> positive **)

  let rec add x y =
    match x with
    | XI p ->
      (match y with
       | XI q -> XO (add_carry p q)
       | XO q -> XI (add p q)
       | XH -> XO (succ p))
    | XO p ->
      (match y with
       | XI q -> XI (add p q)
       | XO q -> XO (add p q)
       | XH -> XI p)
    | XH -> (match y with
             | XI q -> XO (succ q)
             | XO q -> XI q
             | XH -> XO XH)

  (** val add_carry : positive -> positive -> positive **)

  and add_carry x y =
    match x with
    | XI p ->
      (match y with
       | XI q -> XI (add_carry p q)
       | XO q -> XO (add_carry p q)
       | XH -> XI (succ p))
    | XO p ->
      (match y with
       | XI q -> XO (add_carry p q)
       | XO q -> XI (add p q)
       | XH -> XO (succ p))
    | XH ->
      (match y with
       | XI q -> XI (succ q)
       | XO q -> XO (succ q)
       | XH -> XI XH)

  (** val pred_double : positive -> positive **)

  let rec pred_double = function
  | XI p -> XI (XO p)
  | XO p -> XI (pred_double p)
  | XH -> XH

  (** val pred_N : positive -> n **)

  let pred_N = function
  | XI p -> Npos (XO p)
  | XO p -> Npos (pred_double p)
  | XH -> N0

  type mask = Pos.mask =
  | IsNul
  | IsPos of positive
  | IsNeg

  (** val succ_double_mask : mask -> mask **)

  let succ_double_mask = function
  | IsNul -> IsPos XH
  | IsPos p -> IsPos (XI p)
  | IsNeg -> IsNeg

  (** val double_mask : mask -> mask **)

  let double_mask = function
  | IsPos p -> IsPos (XO p)
  | x0 -> x0

  (** val double_pred_mask : positive -> mask **)

  let double_pred_mask = function
  | XI p -> IsPos (XO (XO p))
  | XO p -> IsPos (XO (pred_double p))
  | XH -> IsNul

  (** val sub_mask : positive -> positive -> mask **)

  let rec sub_mask x y =
    match x with
    | XI p ->
      (match y with
       | XI q -> double_mask (sub_mask p q)
       | XO q -> succ_double_mask (sub_mask p q)
       | XH -> IsPos (XO p))
    | XO p ->
      (match y with
       | XI q -> succ_double_mask (sub_mask_carry p q)
       | XO q -> double_mask (sub_mask p q)
       | XH -> IsPos (pred_double p))
    | XH -> (match y with
             | XH -> IsNul
             | _ -> IsNeg)

  (** val sub_mask_carry : positive -> positive -> mask **)

  and sub_mask_carry x y =
    match x with
    | XI p ->
      (match y with
       | XI q -> succ_double_mask (sub_mask_carry p q)
       | XO q -> double_mask (sub_mask p q)
       | XH -> IsPos (pred_double p))
    | XO p ->
      (match y with
       | XI q -> double_mask (sub_mask_carry p q)
       | XO q -> succ_double_mask (sub_mask_carry p q)
       | XH -> double_pred_mask p)
    | XH -> IsNeg

  (** val mul : positive -> positive -> positive **)

  let rec mul x y =
    match x with
    | XI p -> add y (XO (mul p y))
    | XO p -> XO (mul p y)
    | XH -> y

  (** val iter : ('a1 -> 'a1) -> 'a1 -> positive -> 'a1 **)

  let rec iter f x = function
  | XI n' -> f (iter f (iter f x n') n')
  | XO n' -> iter f (iter f x n') n'
  | XH -> f x

  (** val div2 : positive -> positive **)

  let div2 = function
  | XI p0 -> p0
  | XO p0 -> p0
  | XH -> XH

  (** val div2_up : positive -> positive **)

  let div2_up = function
  | XI p0 -> succ p0
  | XO p0 -> p0
  | XH -> XH

  (** val compare_cont : comparison -> positive -> positive -> comparison **)

  let rec compare_cont r x y =
    match x with
    | XI p ->
      (match y with
       | XI q -> compare_cont r p q
       | XO q -> compare_cont Gt p q
       | XH -> Gt)
    | XO p ->
      (match y with
       | XI q -> compare_cont Lt p q
       | XO q -> compare_cont r p q
       | XH -> Gt)
    | XH -> (match y with
             | XH -> r
             | _ -> Lt)

  (** val compare : positive -> positive -> comparison **)

  let compare =
    compare_cont Eq

  (** val eqb : positive -> positive -> bool **)

  let rec eqb p q =
    match p with
    | XI p0 -> (match q with
                | XI q0 -> eqb p0 q0
                | _ -> False)
    | XO p0 -> (match q with
                | XO q0 -> eqb p0 q0
                | _ -> False)
    | XH -> (match q with
             | XH -> True
             | _ -> False)

  (** val coq_Nsucc_double : n -> n **)

  let coq_Nsucc_double = function
  | N0 -> Npos XH
  | Npos p -> Npos (XI p)

  (** val coq_Ndouble : n -> n **)

  let coq_Ndouble = function
  | N0 -> N0
  | Npos p -> Npos (XO p)

  (** val coq_lor : positive -> positive -> positive **)

  let rec coq_lor p q =
    match p with
    | XI p0 ->
      (match q with
       | XI q0 -> XI (coq_lor p0 q0)
       | XO q0 -> XI (coq_lor p0 q0)
       | XH -> p)
    | XO p0 ->
      (match q with
       | XI q0 -> XI (coq_lor p0 q0)
       | XO q0 -> XO (coq_lor p0 q0)
       | XH -> XI p0)
    | XH -> (match q with
             | XO q0 -> XI q0
             | _ -> q)

  (** val coq_land : positive -> positive -> n **)

  let rec coq_land p q =
    match p with
    | XI p0 ->
      (match q with
       | XI q0 -> coq_Nsucc_double (coq_land p0 q0)
       | XO q0 -> coq_Ndouble (coq_land p0 q0)
       | XH -> Npos XH)
    | XO p0 ->
      (match q with
       | XI q0 -> coq_Ndouble (coq_land p0 q0)
       | XO q0 -> coq_Ndouble (coq_land p0 q0)
       | XH -> N0)
    | XH -> (match q with
             | XO _ -> N0
             | _ -> Npos XH)

  (** val ldiff : positive -> positive -> n **)

  let rec ldiff p q =
    match p with
    | XI p0 ->
      (match q with
       | XI q0 -> coq_Ndouble (ldiff p0 q0)
       | XO q0 -> coq_Nsucc_double (ldiff p0 q0)
       | XH -> Npos (XO p0))
    | XO p0 ->
      (match q with
       | XI q0 -> coq_Ndouble (ldiff p0 q0)
       | XO q0 -> coq_Ndouble (ldiff p0 q0)
       | XH -> Npos p)
    | XH -> (match q with
             | XO _ -> Npos XH
             | _ -> N0)

  (** val coq_lxor : positive -> positive -> n **)

  let rec coq_lxor p q =
    match p with
    | XI p0 ->
      (match q with
       | XI q0 -> coq_Ndouble (coq_lxor p0 q0)
       | XO q0 -> coq_Nsucc_double (coq_lxor p0 q0)
       | XH -> Npos (XO p0))
    | XO p0 ->
      (match q with
       | XI q0 -> coq_Nsucc_double (coq_lxor p0 q0)
       | XO q0 -> coq_Ndouble (coq_lxor p0 q0)
       | XH -> Npos (XI p0))
    | XH ->
      (match q with
       | XI q0 -> Npos (XO q0)
       | XO q0 -> Npos (XI q0)
       | XH -> N0)

  (** val iter_op : ('a1 -> 'a1 -> 'a1) -> positive -> 'a1 -> 'a1 **)

  let rec iter_op op p a =
    match p with
    | XI p0 -> op a (iter_op op p0 (op a a))
    | XO p0 -> iter_op op p0 (op a a)
    | XH -> a

  (** val to_nat : positive -> nat **)

  let to_nat x =
    iter_op Coq__1.add x (S O)

  (** val of_succ_nat : nat -> positive **)

  let rec of_succ_nat = function
  | O -> XH
  | S x -> succ (of_succ_nat x)

  (** val eq_dec : positive -> positive -> sumbool **)

  let rec eq_dec p x0 =
    match p with
    | XI p0 -> (match x0 with
                | XI p1 -> eq_dec p0 p1
                | _ -> Right)
    | XO p0 -> (match x0 with
                | XO p1 -> eq_dec p0 p1
                | _ -> Right)
    | XH -> (match x0 with
             | XH -> Left
             | _ -> Right)
 end

module N =
 struct
  (** val succ_double : n -> n **)

  let succ_double = function
  | N0 -> Npos XH
  | Npos p -> Npos (XI p)

  (** val double : n -> n **)

  let double = function
  | N0 -> N0
  | Npos p -> Npos (XO p)

  (** val succ_pos : n -> positive **)

  let succ_pos = function
  | N0 -> XH
  | Npos p -> Coq_Pos.succ p

  (** val sub : n -> n -> n **)

  let sub n0 m =
    match n0 with
    | N0 -> N0
    | Npos n' ->
      (match m with
       | N0 -> n0
       | Npos m' ->
         (match Coq_Pos.sub_mask n' m' with
          | Coq_Pos.IsPos p -> Npos p
          | _ -> N0))

  (** val compare : n -> n -> comparison **)

  let compare n0 m =
    match n0 with
    | N0 -> (match m with
             | N0 -> Eq
             | Npos _ -> Lt)
    | Npos n' -> (match m with
                  | N0 -> Gt
                  | Npos m' -> Coq_Pos.compare n' m')

  (** val leb : n -> n -> bool **)

  let leb x y =
    match compare x y with
    | Gt -> False
    | _ -> True

  (** val pos_div_eucl : positive -> n -> (n, n) prod **)

  let rec pos_div_eucl a b =
    match a with
    | XI a' ->
      let Pair (q, r) = pos_div_eucl a' b in
      let r' = succ_double r in
      (match leb b r' with
       | True -> Pair ((succ_double q), (sub r' b))
       | False -> Pair ((double q), r'))
    | XO a' ->
      let Pair (q, r) = pos_div_eucl a' b in
      let r' = double r in
      (match leb b r' with
       | True -> Pair ((succ_double q), (sub r' b))
       | False -> Pair ((double q), r'))
    | XH ->
      (match b with
       | N0 -> Pair (N0, (Npos XH))
       | Npos p ->
         (match p with
          | XH -> Pair ((Npos XH), N0)
          | _ -> Pair (N0, (Npos XH))))

  (** val coq_lor : n -> n -> n **)

  let coq_lor n0 m =
    match n0 with
    | N0 -> m
    | Npos p -> (match m with
                 | N0 -> n0
                 | Npos q -> Npos (Coq_Pos.coq_lor p q))

  (** val ldiff : n -> n -> n **)

  let ldiff n0 m =
    match n0 with
    | N0 -> N0
    | Npos p -> (match m with
                 | N0 -> n0
                 | Npos q -> Coq_Pos.ldiff p q)

  (** val coq_lxor : n -> n -> n **)

  let coq_lxor n0 m =
    match n0 with
    | N0 -> m
    | Npos p -> (match m with
                 | N0 -> n0
                 | Npos q -> Coq_Pos.coq_lxor p q)
 end

module Z =
 struct
  (** val double : z -> z **)

  let double = function
  | Z0 -> Z0
  | Zpos p -> Zpos (XO p)
  | Zneg p -> Zneg (XO p)

  (** val succ_double : z -> z **)

  let succ_double = function
  | Z0 -> Zpos XH
  | Zpos p -> Zpos (XI p)
  | Zneg p -> Zneg (Coq_Pos.pred_double p)

  (** val pred_double : z -> z **)

  let pred_double = function
  | Z0 -> Zneg XH
  | Zpos p -> Zpos (Coq_Pos.pred_double p)
  | Zneg p -> Zneg (XI p)

  (** val pos_sub : positive -> positive -> z **)

  let rec pos_sub x y =
    match x with
    | XI p ->
      (match y with
       | XI q -> double (pos_sub p q)
       | XO q -> succ_double (pos_sub p q)
       | XH -> Zpos (XO p))
    | XO p ->
      (match y with
       | XI q -> pred_double (pos_sub p q)
       | XO q -> double (pos_sub p q)
       | XH -> Zpos (Coq_Pos.pred_double p))
    | XH ->
      (match y with
       | XI q -> Zneg (XO q)
       | XO q -> Zneg (Coq_Pos.pred_double q)
       | XH -> Z0)

  (** val add : z -> z -> z **)

  let add x y =
    match x with
    | Z0 -> y
    | Zpos x' ->
      (match y with
       | Z0 -> x
       | Zpos y' -> Zpos (Coq_Pos.add x' y')
       | Zneg y' -> pos_sub x' y')
    | Zneg x' ->
      (match y with
       | Z0 -> x
       | Zpos y' -> pos_sub y' x'
       | Zneg y' -> Zneg (Coq_Pos.add x' y'))

  (** val opp : z -> z **)

  let opp = function
  | Z0 -> Z0
  | Zpos x0 -> Zneg x0
  | Zneg x0 -> Zpos x0

  (** val sub : z -> z -> z **)

  let sub m n0 =
    add m (opp n0)

  (** val mul : z -> z -> z **)

  let mul x y =
    match x with
    | Z0 -> Z0
    | Zpos x' ->
      (match y with
       | Z0 -> Z0
       | Zpos y' -> Zpos (Coq_Pos.mul x' y')
       | Zneg y' -> Zneg (Coq_Pos.mul x' y'))
    | Zneg x' ->
      (match y with
       | Z0 -> Z0
       | Zpos y' -> Zneg (Coq_Pos.mul x' y')
       | Zneg y' -> Zpos (Coq_Pos.mul x' y'))

  (** val pow_pos : z -> positive -> z **)

  let pow_pos z0 =
    Coq_Pos.iter (mul z0) (Zpos XH)

  (** val pow : z -> z -> z **)

  let pow x = function
  | Z0 -> Zpos XH
  | Zpos p -> pow_pos x p
  | Zneg _ -> Z0

  (** val compare : z -> z -> comparison **)

  let compare x y =
    match x with
    | Z0 -> (match y with
             | Z0 -> Eq
             | Zpos _ -> Lt
             | Zneg _ -> Gt)
    | Zpos x' -> (match y with
                  | Zpos y' -> Coq_Pos.compare x' y'
                  | _ -> Gt)
    | Zneg x' ->
      (match y with
       | Zneg y' -> compOpp (Coq_Pos.compare x' y')
       | _ -> Lt)

  (** val leb : z -> z -> bool **)

  let leb x y =
    match compare x y with
    | Gt -> False
    | _ -> True

  (** val ltb : z -> z -> bool **)

  let ltb x y =
    match compare x y with
    | Lt -> True
    | _ -> False

  (** val eqb : z -> z -> bool **)

  let eqb x y =
    match x with
    | Z0 -> (match y with
             | Z0 -> True
             | _ -> False)
    | Zpos p -> (match y with
                 | Zpos q -> Coq_Pos.eqb p q
                 | _ -> False)
    | Zneg p -> (match y with
                 | Zneg q -> Coq_Pos.eqb p q
                 | _ -> False)

  (** val min : z -> z -> z **)

  let min n0 m =
    match compare n0 m with
    | Gt -> m
    | _ -> n0

  (** val to_nat : z -> nat **)

  let to_nat = function
  | Zpos p -> Coq_Pos.to_nat p
  | _ -> O

  (** val of_nat : nat -> z **)

  let of_nat = function
  | O -> Z0
  | S n1 -> Zpos (Coq_Pos.of_succ_nat n1)

  (** val of_N : n -> z **)

  let of_N = function
  | N0 -> Z0
  | Npos p -> Zpos p

  (** val quotrem : z -> z -> (z, z) prod **)

  let quotrem a b =
    match a with
    | Z0 -> Pair (Z0, Z0)
    | Zpos a0 ->
      (match b with
       | Z0 -> Pair (Z0, a)
       | Zpos b0 ->
         let Pair (q, r) = N.pos_div_eucl a0 (Npos b0) in
         Pair ((of_N q), (of_N r))
       | Zneg b0 ->
         let Pair (q, r) = N.pos_div_eucl a0 (Npos b0) in
         Pair ((opp (of_N q)), (of_N r)))
    | Zneg a0 ->
      (match b with
       | Z0 -> Pair (Z0, a)
       | Zpos b0 ->
         let Pair (q, r) = N.pos_div_eucl a0 (Npos b0) in
         Pair ((opp (of_N q)), (opp (of_N r)))
       | Zneg b0 ->
         let Pair (q, r) = N.pos_div_eucl a0 (Npos b0) in
         Pair ((of_N q), (opp (of_N r))))

  (** val quot : z -> z -> z **)

  let quot a b =
    fst (quotrem a b)

  (** val rem : z -> z -> z **)

  let rem a b =
    snd (quotrem a b)

  (** val odd : z -> bool **)

  let odd = function
  | Z0 -> False
  | Zpos p -> (match p with
               | XO _ -> False
               | _ -> True)
  | Zneg p -> (match p with
               | XO _ -> False
               | _ -> True)

  (** val div2 : z -> z **)

  let div2 = function
  | Z0 -> Z0
  | Zpos p -> (match p with
               | XH -> Z0
               | _ -> Zpos (Coq_Pos.div2 p))
  | Zneg p -> Zneg (Coq_Pos.div2_up p)

  (** val shiftl : z -> z -> z **)

  let shiftl a = function
  | Z0 -> a
  | Zpos p -> Coq_Pos.iter (mul (Zpos (XO XH))) a p
  | Zneg p -> Coq_Pos.iter div2 a p

  (** val shiftr : z -> z -> z **)

  let shiftr a n0 =
    shiftl a (opp n0)

  (** val coq_land : z -> z -> z **)

  let coq_land a b =
    match a with
    | Z0 -> Z0
    | Zpos a0 ->
      (match b with
       | Z0 -> Z0
       | Zpos b0 -> of_N (Coq_Pos.coq_land a0 b0)
       | Zneg b0 -> of_N (N.ldiff (Npos a0) (Coq_Pos.pred_N b0)))
    | Zneg a0 ->
      (match b with
       | Z0 -> Z0
       | Zpos b0 -> of_N (N.ldiff (Npos b0) (Coq_Pos.pred_N a0))
       | Zneg b0 ->
         Zneg (N.succ_pos (N.coq_lor (Coq_Pos.pred_N a0) (Coq_Pos.pred_N b0))))

  (** val coq_lxor : z -> z -> z **)

  let coq_lxor a b =
    match a with
    | Z0 -> b
    | Zpos a0 ->
      (match b with
       | Z0 -> a
       | Zpos b0 -> of_N (Coq_Pos.coq_lxor a0 b0)
       | Zneg b0 ->
         Zneg (N.succ_pos (N.coq_lxor (Npos a0) (Coq_Pos.pred_N b0))))
    | Zneg a0 ->
      (match b with
       | Z0 -> a
       | Zpos b0 ->
         Zneg (N.succ_pos (N.coq_lxor (Coq_Pos.pred_N a0) (Npos b0)))
       | Zneg b0 -> of_N (N.coq_lxor (Coq_Pos.pred_N a0) (Coq_Pos.pred_N b0)))

  (** val eq_dec : z -> z -> sumbool **)

  let eq_dec x y =
    match x with
    | Z0 -> (match y with
             | Z0 -> Left
             | _ -> Right)
    | Zpos p -> (match y with
                 | Zpos p0 -> Coq_Pos.eq_dec p p0
                 | _ -> Right)
    | Zneg p -> (match y with
                 | Zneg p0 -> Coq_Pos.eq_dec p p0
                 | _ -> Right)
 end

(** val nth_error : 'a1 list -> nat -> 'a1 option **)

let rec nth_error l = function
| O -> (match l with
        | Nil -> None
        | Cons (x, _) -> Some x)
| S n1 -> (match l with
           | Nil -> None
           | Cons (_, l0) -> nth_error l0 n1)

(** val list_eq_dec :
    ('a1 -> 'a1 -> sumbool) -> 'a1 list -> 'a1 list -> sumbool **)

let rec list_eq_dec eq_dec0 l l' =
  match l with
  | Nil -> (match l' with
            | Nil -> Left
            | Cons (_, _) -> Right)
  | Cons (y, l0) ->
    (match l' with
     | Nil -> Right
     | Cons (a, l1) ->
       (match eq_dec0 y a with
        | Left -> list_eq_dec eq_dec0 l0 l1
        | Right -> Right))

(** val fold_left : ('a1 -> 'a2 -> 'a1) -> 'a2 list -> 'a1 -> 'a1 **)

let rec fold_left f l a0 =
  match l with
  | Nil -> a0
  | Cons (b, t) -> fold_left f t (f a0 b)

(** val firstn : nat -> 'a1 list -> 'a1 list **)

let rec firstn n0 l =
  match n0 with
  | O -> Nil
  | S n1 ->
    (match l with
     | Nil -> Nil
     | Cons (a, l0) -> Cons (a, (firstn n1 l0)))

(** val skipn : nat -> 'a1 list -> 'a1 list **)

let rec skipn n0 l =
  match n0 with
  | O -> l
  | S n1 -> (match l with
             | Nil -> Nil
             | Cons (_, l0) -> skipn n1 l0)

(** val int64_min : z **)

let int64_min =
  Zneg (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO
    (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO
    (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO
    (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO
    XH)))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))

(** val int64_max : z **)

let int64_max =
  Zpos (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI
    (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI
    (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI
    (XI (XI (XI (XI (XI (XI (XI (XI (XI
    XH))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))

(** val in_int64_b : z -> bool **)

let in_int64_b z0 =
  match Z.leb int64_min z0 with
  | True -> Z.leb z0 int64_max
  | False -> False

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

(** val stack_max : nat **)

let stack_max =
  S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    O)))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))

(** val call_max : nat **)

let call_max =
  S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
    O)))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))

(** val default_max_steps : nat **)

let default_max_steps =
  of_num_uint (UIntDecimal (D1 (D0 (D0 (D0 (D0 (D0 Nil0)))))))

type state = { st_pc : nat; st_stack : z list; st_calls : nat list;
               st_mem : (nat -> z); st_out : z list; st_steps : nat;
               st_fail : fail option }

(** val init_state : state **)

let init_state =
  { st_pc = O; st_stack = Nil; st_calls = Nil; st_mem = (fun _ -> Z0);
    st_out = Nil; st_steps = O; st_fail = None }

(** val advance : nat -> state -> state **)

let advance n0 st =
  { st_pc = (add st.st_pc n0); st_stack = st.st_stack; st_calls =
    st.st_calls; st_mem = st.st_mem; st_out = st.st_out; st_steps =
    st.st_steps; st_fail = st.st_fail }

(** val with_fail : fail -> state -> state **)

let with_fail f st =
  { st_pc = st.st_pc; st_stack = st.st_stack; st_calls = st.st_calls;
    st_mem = st.st_mem; st_out = st.st_out; st_steps = st.st_steps; st_fail =
    (Some f) }

(** val checked_add : z -> z -> z option **)

let checked_add a b =
  match in_int64_b (Z.add a b) with
  | True -> Some (Z.add a b)
  | False -> None

(** val checked_sub : z -> z -> z option **)

let checked_sub a b =
  match in_int64_b (Z.sub a b) with
  | True -> Some (Z.sub a b)
  | False -> None

(** val checked_mul : z -> z -> z option **)

let checked_mul a b =
  match in_int64_b (Z.mul a b) with
  | True -> Some (Z.mul a b)
  | False -> None

(** val checked_neg : z -> z option **)

let checked_neg a =
  match in_int64_b (Z.opp a) with
  | True -> Some (Z.opp a)
  | False -> None

(** val checked_div : z -> z -> z option **)

let checked_div a b =
  match Z.eqb b Z0 with
  | True -> None
  | False ->
    (match match Z.eqb a int64_min with
           | True -> Z.eqb b (Zneg XH)
           | False -> False with
     | True -> None
     | False -> Some (Z.quot a b))

(** val checked_mod : z -> z -> z option **)

let checked_mod a b =
  match Z.eqb b Z0 with
  | True -> None
  | False ->
    (match match Z.eqb a int64_min with
           | True -> Z.eqb b (Zneg XH)
           | False -> False with
     | True -> None
     | False -> Some (Z.rem a b))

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

(** val set_pc : nat -> state -> state **)

let set_pc pc st =
  { st_pc = pc; st_stack = st.st_stack; st_calls = st.st_calls; st_mem =
    st.st_mem; st_out = st.st_out; st_steps = st.st_steps; st_fail =
    st.st_fail }

(** val set_stack : z list -> state -> state **)

let set_stack stk st =
  { st_pc = st.st_pc; st_stack = stk; st_calls = st.st_calls; st_mem =
    st.st_mem; st_out = st.st_out; st_steps = st.st_steps; st_fail =
    st.st_fail }

(** val set_calls : nat list -> state -> state **)

let set_calls cs st =
  { st_pc = st.st_pc; st_stack = st.st_stack; st_calls = cs; st_mem =
    st.st_mem; st_out = st.st_out; st_steps = st.st_steps; st_fail =
    st.st_fail }

(** val set_mem : (nat -> z) -> state -> state **)

let set_mem mem st =
  { st_pc = st.st_pc; st_stack = st.st_stack; st_calls = st.st_calls;
    st_mem = mem; st_out = st.st_out; st_steps = st.st_steps; st_fail =
    st.st_fail }

(** val set_out : z list -> state -> state **)

let set_out out st =
  { st_pc = st.st_pc; st_stack = st.st_stack; st_calls = st.st_calls;
    st_mem = st.st_mem; st_out = out; st_steps = st.st_steps; st_fail =
    st.st_fail }

(** val tick : state -> state **)

let tick st =
  { st_pc = st.st_pc; st_stack = st.st_stack; st_calls = st.st_calls;
    st_mem = st.st_mem; st_out = st.st_out; st_steps =
    (add st.st_steps (S O)); st_fail = st.st_fail }

(** val pop1 : z list -> (z, z list) prod option **)

let pop1 = function
| Nil -> None
| Cons (v, rest) -> Some (Pair (v, rest))

(** val push1 : z -> z list -> z list option **)

let push1 v stk =
  match Nat.ltb (length stk) stack_max with
  | True -> Some (Cons (v, stk))
  | False -> None

(** val mem_update : (nat -> z) -> nat -> z -> nat -> z **)

let mem_update mem a v n0 =
  match Nat.eq_dec n0 a with
  | Left -> v
  | Right -> mem n0

(** val valid_target : prog -> z -> bool **)

let valid_target p t =
  match Z.leb Z0 t with
  | True -> Z.ltb t (Z.of_nat (length p))
  | False -> False

(** val jump_to : prog -> z -> state -> state **)

let jump_to p t st =
  match valid_target p t with
  | True -> set_pc (Z.to_nat t) st
  | False -> with_fail FBadJump st

(** val binop_exec : (z -> z -> z option) -> fail -> state -> state **)

let binop_exec f fl st =
  match pop1 st.st_stack with
  | Some p ->
    let Pair (b, stk1) = p in
    (match pop1 stk1 with
     | Some p0 ->
       let Pair (a, stk2) = p0 in
       (match f a b with
        | Some v ->
          (match push1 v stk2 with
           | Some stk3 -> set_stack stk3 st
           | None -> with_fail FStackOverflow (set_stack stk2 st))
        | None -> with_fail fl (set_stack stk2 st))
     | None -> with_fail FStackUnderflow (set_stack stk1 st))
  | None -> with_fail FStackUnderflow st

(** val divop : (z -> z -> z option) -> state -> state **)

let divop f st =
  match pop1 st.st_stack with
  | Some p ->
    let Pair (b, stk1) = p in
    (match pop1 stk1 with
     | Some p0 ->
       let Pair (a, stk2) = p0 in
       (match f a b with
        | Some v ->
          (match push1 v stk2 with
           | Some stk3 -> set_stack stk3 st
           | None -> with_fail FStackOverflow (set_stack stk2 st))
        | None ->
          (match Z.eqb b Z0 with
           | True -> with_fail FDivByZero (set_stack stk2 st)
           | False -> with_fail FArithOverflow (set_stack stk2 st)))
     | None -> with_fail FStackUnderflow (set_stack stk1 st))
  | None -> with_fail FStackUnderflow st

(** val cmpop : (z -> z -> bool) -> state -> state **)

let cmpop c st =
  match pop1 st.st_stack with
  | Some p ->
    let Pair (b, stk1) = p in
    (match pop1 stk1 with
     | Some p0 ->
       let Pair (a, stk2) = p0 in
       (match push1 (match c a b with
                     | True -> Zpos XH
                     | False -> Z0) stk2 with
        | Some stk3 -> set_stack stk3 st
        | None -> with_fail FStackOverflow (set_stack stk2 st))
     | None -> with_fail FStackUnderflow (set_stack stk1 st))
  | None -> with_fail FStackUnderflow st

(** val unop : (z -> z option) -> fail -> state -> state **)

let unop f fl st =
  match pop1 st.st_stack with
  | Some p ->
    let Pair (a, stk1) = p in
    (match f a with
     | Some v ->
       (match push1 v stk1 with
        | Some stk2 -> set_stack stk2 st
        | None -> with_fail FStackOverflow (set_stack stk1 st))
     | None -> with_fail fl (set_stack stk1 st))
  | None -> with_fail FStackUnderflow st

(** val exec : prog -> instr -> state -> state **)

let exec p i st =
  match i with
  | LIT n0 ->
    (match push1 n0 st.st_stack with
     | Some stk' -> set_stack stk' st
     | None -> with_fail FStackOverflow st)
  | LOD a ->
    (match match Z.leb Z0 a with
           | True ->
             Z.ltb a (Zpos (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO
               XH)))))))))))))
           | False -> False with
     | True ->
       (match push1 (st.st_mem (Z.to_nat a)) st.st_stack with
        | Some stk' -> set_stack stk' st
        | None -> with_fail FStackOverflow st)
     | False -> with_fail FBadAddress st)
  | STO a ->
    (match match Z.leb Z0 a with
           | True ->
             Z.ltb a (Zpos (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO
               XH)))))))))))))
           | False -> False with
     | True ->
       (match pop1 st.st_stack with
        | Some p0 ->
          let Pair (v, stk') = p0 in
          set_mem (mem_update st.st_mem (Z.to_nat a) v) (set_stack stk' st)
        | None -> with_fail FStackUnderflow st)
     | False -> with_fail FBadAddress st)
  | ADD -> binop_exec checked_add FArithOverflow st
  | SUB -> binop_exec checked_sub FArithOverflow st
  | MUL -> binop_exec checked_mul FArithOverflow st
  | DIV -> divop checked_div st
  | MOD -> divop checked_mod st
  | NEG -> unop checked_neg FArithOverflow st
  | EQ -> cmpop Z.eqb st
  | NE -> cmpop (fun a b -> negb (Z.eqb a b)) st
  | LT -> cmpop Z.ltb st
  | LE -> cmpop Z.leb st
  | GT -> cmpop (fun a b -> Z.ltb b a) st
  | GE -> cmpop (fun a b -> Z.leb b a) st
  | JMP t -> jump_to p t st
  | JZ t ->
    (match pop1 st.st_stack with
     | Some p0 ->
       let Pair (v, stk') = p0 in
       (match Z.eqb v Z0 with
        | True -> jump_to p t (set_stack stk' st)
        | False -> set_stack stk' st)
     | None -> with_fail FStackUnderflow st)
  | CALL t ->
    (match valid_target p t with
     | True ->
       (match Nat.ltb (length st.st_calls) call_max with
        | True ->
          set_pc (Z.to_nat t) (set_calls (Cons (st.st_pc, st.st_calls)) st)
        | False -> with_fail FCallUnderflow st)
     | False -> with_fail FBadJump st)
  | RET ->
    (match st.st_calls with
     | Nil -> with_fail FCallUnderflow st
     | Cons (ret, cs') -> set_pc ret (set_calls cs' st))
  | HALT -> with_fail FNone st
  | PRINT ->
    (match pop1 st.st_stack with
     | Some p0 ->
       let Pair (v, stk') = p0 in
       set_out (app st.st_out (Cons (v, Nil))) (set_stack stk' st)
     | None -> with_fail FStackUnderflow st)
  | DUP ->
    (match st.st_stack with
     | Nil -> with_fail FStackUnderflow st
     | Cons (v, _) ->
       (match push1 v st.st_stack with
        | Some stk' -> set_stack stk' st
        | None -> with_fail FStackOverflow st))
  | DROP ->
    (match pop1 st.st_stack with
     | Some p0 -> let Pair (_, stk') = p0 in set_stack stk' st
     | None -> with_fail FStackUnderflow st)
  | SWAP ->
    (match pop1 st.st_stack with
     | Some p0 ->
       let Pair (b, stk1) = p0 in
       (match pop1 stk1 with
        | Some p1 ->
          let Pair (a, stk2) = p1 in set_stack (Cons (a, (Cons (b, stk2)))) st
        | None -> with_fail FStackUnderflow (set_stack stk1 st))
     | None -> with_fail FStackUnderflow st)
  | ALOAD ->
    (match pop1 st.st_stack with
     | Some p0 ->
       let Pair (idx, stk1) = p0 in
       (match pop1 stk1 with
        | Some p1 ->
          let Pair (base, stk2) = p1 in
          (match match Z.leb Z0 base with
                 | True ->
                   Z.ltb base (Zpos (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO
                     (XO (XO XH)))))))))))))
                 | False -> False with
           | True ->
             let len = st.st_mem (Z.to_nat base) in
             (match match match Z.leb Z0 idx with
                          | True -> Z.ltb idx len
                          | False -> False with
                    | True ->
                      Z.ltb idx
                        (Z.sub
                          (Z.sub (Zpos (XO (XO (XO (XO (XO (XO (XO (XO (XO
                            (XO (XO (XO XH))))))))))))) base) (Zpos XH))
                    | False -> False with
              | True ->
                (match push1
                         (st.st_mem
                           (Z.to_nat (Z.add (Z.add base (Zpos XH)) idx))) stk2 with
                 | Some stk3 -> set_stack stk3 st
                 | None -> with_fail FStackOverflow (set_stack stk2 st))
              | False -> with_fail FBadAddress (set_stack stk2 st))
           | False -> with_fail FBadAddress (set_stack stk2 st))
        | None -> with_fail FStackUnderflow (set_stack stk1 st))
     | None -> with_fail FStackUnderflow st)
  | ASTORE ->
    (match pop1 st.st_stack with
     | Some p0 ->
       let Pair (v, stk1) = p0 in
       (match pop1 stk1 with
        | Some p1 ->
          let Pair (idx, stk2) = p1 in
          (match pop1 stk2 with
           | Some p2 ->
             let Pair (base, stk3) = p2 in
             (match match Z.leb Z0 base with
                    | True ->
                      Z.ltb base (Zpos (XO (XO (XO (XO (XO (XO (XO (XO (XO
                        (XO (XO (XO XH)))))))))))))
                    | False -> False with
              | True ->
                let len = st.st_mem (Z.to_nat base) in
                (match match match Z.leb Z0 idx with
                             | True -> Z.ltb idx len
                             | False -> False with
                       | True ->
                         Z.ltb idx
                           (Z.sub
                             (Z.sub (Zpos (XO (XO (XO (XO (XO (XO (XO (XO (XO
                               (XO (XO (XO XH))))))))))))) base) (Zpos XH))
                       | False -> False with
                 | True ->
                   set_mem
                     (mem_update st.st_mem
                       (Z.to_nat (Z.add (Z.add base (Zpos XH)) idx)) v)
                     (set_stack stk3 st)
                 | False -> with_fail FBadAddress (set_stack stk3 st))
              | False -> with_fail FBadAddress (set_stack stk3 st))
           | None -> with_fail FStackUnderflow (set_stack stk2 st))
        | None -> with_fail FStackUnderflow (set_stack stk1 st))
     | None -> with_fail FStackUnderflow st)
  | ALEN ->
    (match pop1 st.st_stack with
     | Some p0 ->
       let Pair (base, stk') = p0 in
       (match match Z.leb Z0 base with
              | True ->
                Z.ltb base (Zpos (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO (XO
                  (XO XH)))))))))))))
              | False -> False with
        | True ->
          (match push1 (st.st_mem (Z.to_nat base)) stk' with
           | Some stk'' -> set_stack stk'' st
           | None -> with_fail FStackOverflow (set_stack stk' st))
        | False -> with_fail FBadAddress (set_stack stk' st))
     | None -> with_fail FStackUnderflow st)

(** val step : prog -> state -> state **)

let step p st =
  match st.st_fail with
  | Some _ -> st
  | None ->
    (match nth_error p st.st_pc with
     | Some i -> exec p i (tick (advance (S O) st))
     | None -> with_fail FBadJump st)

(** val run : nat -> prog -> state -> state **)

let rec run fuel p st =
  match fuel with
  | O -> st
  | S fuel' ->
    (match st.st_fail with
     | Some _ -> st
     | None -> run fuel' p (step p st))

(** val run_default : prog -> state -> state **)

let run_default p st =
  run default_max_steps p st

type outcome =
| OHalted
| OFailed of fail
| OStepLimit

(** val outcome_of : state -> outcome **)

let outcome_of st =
  match st.st_fail with
  | Some f -> (match f with
               | FNone -> OHalted
               | _ -> OFailed f)
  | None -> OStepLimit

type aexpr =
| AInt of z
| AVar of nat
| ANeg of aexpr
| ABin of binop * aexpr * aexpr

(** val binop_instr : binop -> instr **)

let binop_instr = function
| BAdd -> ADD
| BSub -> SUB
| BMul -> MUL
| BDiv -> DIV
| BMod -> MOD
| BEq -> EQ
| BNe -> NE
| BLt -> LT
| BLe -> LE
| BGt -> GT
| BGe -> GE

(** val compile : aexpr -> instr list **)

let rec compile = function
| AInt n0 -> Cons ((LIT n0), Nil)
| AVar s -> Cons ((LOD (Z.of_nat s)), Nil)
| ANeg a' -> app (compile a') (Cons (NEG, Nil))
| ABin (op, a', b') ->
  app (compile a') (app (compile b') (Cons ((binop_instr op), Nil)))

(** val internal_positive_beq : positive -> positive -> bool **)

let rec internal_positive_beq x y =
  match x with
  | XI x0 -> (match y with
              | XI x1 -> internal_positive_beq x0 x1
              | _ -> False)
  | XO x0 -> (match y with
              | XO x1 -> internal_positive_beq x0 x1
              | _ -> False)
  | XH -> (match y with
           | XH -> True
           | _ -> False)

(** val internal_Z_beq : z -> z -> bool **)

let internal_Z_beq x y =
  match x with
  | Z0 -> (match y with
           | Z0 -> True
           | _ -> False)
  | Zpos x0 ->
    (match y with
     | Zpos x1 -> internal_positive_beq x0 x1
     | _ -> False)
  | Zneg x0 ->
    (match y with
     | Zneg x1 -> internal_positive_beq x0 x1
     | _ -> False)

(** val instr_beq : instr -> instr -> bool **)

let instr_beq x y =
  match x with
  | LIT x0 -> (match y with
               | LIT x1 -> internal_Z_beq x0 x1
               | _ -> False)
  | LOD x0 -> (match y with
               | LOD x1 -> internal_Z_beq x0 x1
               | _ -> False)
  | STO x0 -> (match y with
               | STO x1 -> internal_Z_beq x0 x1
               | _ -> False)
  | ADD -> (match y with
            | ADD -> True
            | _ -> False)
  | SUB -> (match y with
            | SUB -> True
            | _ -> False)
  | MUL -> (match y with
            | MUL -> True
            | _ -> False)
  | DIV -> (match y with
            | DIV -> True
            | _ -> False)
  | MOD -> (match y with
            | MOD -> True
            | _ -> False)
  | NEG -> (match y with
            | NEG -> True
            | _ -> False)
  | EQ -> (match y with
           | EQ -> True
           | _ -> False)
  | NE -> (match y with
           | NE -> True
           | _ -> False)
  | LT -> (match y with
           | LT -> True
           | _ -> False)
  | LE -> (match y with
           | LE -> True
           | _ -> False)
  | GT -> (match y with
           | GT -> True
           | _ -> False)
  | GE -> (match y with
           | GE -> True
           | _ -> False)
  | JMP x0 -> (match y with
               | JMP x1 -> internal_Z_beq x0 x1
               | _ -> False)
  | JZ x0 -> (match y with
              | JZ x1 -> internal_Z_beq x0 x1
              | _ -> False)
  | CALL x0 -> (match y with
                | CALL x1 -> internal_Z_beq x0 x1
                | _ -> False)
  | RET -> (match y with
            | RET -> True
            | _ -> False)
  | HALT -> (match y with
             | HALT -> True
             | _ -> False)
  | PRINT -> (match y with
              | PRINT -> True
              | _ -> False)
  | DUP -> (match y with
            | DUP -> True
            | _ -> False)
  | DROP -> (match y with
             | DROP -> True
             | _ -> False)
  | SWAP -> (match y with
             | SWAP -> True
             | _ -> False)
  | ALOAD -> (match y with
              | ALOAD -> True
              | _ -> False)
  | ASTORE -> (match y with
               | ASTORE -> True
               | _ -> False)
  | ALEN -> (match y with
             | ALEN -> True
             | _ -> False)

(** val instr_eq_dec : instr -> instr -> sumbool **)

let instr_eq_dec x y =
  let b = instr_beq x y in (match b with
                            | True -> Left
                            | False -> Right)

(** val validate : aexpr -> instr list -> bool **)

let validate a code =
  match list_eq_dec instr_eq_dec (compile a) code with
  | Left -> True
  | Right -> False

(** val crc_poly : z **)

let crc_poly =
  Zpos (XO (XO (XO (XO (XO (XI (XO (XO (XI (XI (XO (XO (XO (XO (XO (XI (XO
    (XO (XO (XI (XI (XI (XO (XI (XI (XO (XI (XI (XO (XI (XI
    XH)))))))))))))))))))))))))))))))

(** val crc_init : z **)

let crc_init =
  Zpos (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI
    (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI
    XH)))))))))))))))))))))))))))))))

(** val crc_step : z -> nat -> z **)

let rec crc_step crc = function
| O -> crc
| S n' ->
  let crc' =
    match Z.odd crc with
    | True -> Z.coq_lxor (Z.shiftr crc (Zpos XH)) crc_poly
    | False -> Z.shiftr crc (Zpos XH)
  in
  crc_step crc' n'

(** val crc32 : z -> z list -> z **)

let rec crc32 crc = function
| Nil -> Z.coq_lxor crc crc_init
| Cons (b, rest) ->
  crc32 (crc_step (Z.coq_lxor crc b) (S (S (S (S (S (S (S (S O))))))))) rest

(** val crc32_of : z list -> z **)

let crc32_of bs =
  crc32 crc_init bs

(** val be_to_Z : z list -> z **)

let be_to_Z bs =
  fold_left (fun acc b ->
    Z.add (Z.mul acc (Zpos (XO (XO (XO (XO (XO (XO (XO (XO XH)))))))))) b) bs
    Z0

(** val ksb_magic : z list **)

let ksb_magic =
  Cons ((Zpos (XI (XI (XO (XI (XO (XO XH))))))), (Cons ((Zpos (XI (XI (XO (XO
    (XI (XO XH))))))), (Cons ((Zpos (XO (XI (XO (XO (XO (XO XH))))))), (Cons
    ((Zpos (XI (XI (XO (XI (XO XH)))))), (Cons (Z0, (Cons ((Zpos XH), (Cons
    (Z0, (Cons ((Zpos (XO (XO (XI (XO XH))))), (Cons (Z0, (Cons (Z0, (Cons
    (Z0, (Cons (Z0, Nil)))))))))))))))))))))))

(** val unwrap : z list -> z list option **)

let unwrap bs =
  let magic = firstn (S (S (S (S (S (S (S (S (S (S (S (S O)))))))))))) bs in
  let len_bs =
    firstn (S (S (S (S O))))
      (skipn (S (S (S (S (S (S (S (S (S (S (S (S O)))))))))))) bs)
  in
  let crc_bs =
    firstn (S (S (S (S O))))
      (skipn (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
        O)))))))))))))))) bs)
  in
  let payload =
    skipn (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S (S
      O)))))))))))))))))))) bs
  in
  (match list_eq_dec Z.eq_dec magic ksb_magic with
   | Left ->
     (match Z.eq_dec (be_to_Z len_bs) (Z.of_nat (length payload)) with
      | Left ->
        (match Z.eq_dec (be_to_Z crc_bs) (crc32_of payload) with
         | Left -> Some payload
         | Right -> None)
      | Right -> None)
   | Right -> None)

type dyadic = (z, z) prod

(** val fp64_decode : z list -> dyadic option **)

let fp64_decode bs = match bs with
| Nil -> None
| Cons (_, l) ->
  (match l with
   | Nil -> None
   | Cons (_, l0) ->
     (match l0 with
      | Nil -> None
      | Cons (_, l1) ->
        (match l1 with
         | Nil -> None
         | Cons (_, l2) ->
           (match l2 with
            | Nil -> None
            | Cons (_, l3) ->
              (match l3 with
               | Nil -> None
               | Cons (_, l4) ->
                 (match l4 with
                  | Nil -> None
                  | Cons (_, l5) ->
                    (match l5 with
                     | Nil -> None
                     | Cons (_, l6) ->
                       (match l6 with
                        | Nil ->
                          let w = be_to_Z bs in
                          let sign =
                            Z.shiftr w (Zpos (XI (XI (XI (XI (XI XH))))))
                          in
                          let exp =
                            Z.coq_land
                              (Z.shiftr w (Zpos (XO (XO (XI (XO (XI XH)))))))
                              (Zpos (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI
                              XH)))))))))))
                          in
                          let frac =
                            Z.coq_land w (Zpos (XI (XI (XI (XI (XI (XI (XI
                              (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI
                              (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI
                              (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI (XI
                              (XI (XI (XI (XI (XI (XI (XI (XI
                              XH))))))))))))))))))))))))))))))))))))))))))))))))))))
                          in
                          (match Z.eqb exp (Zpos (XI (XI (XI (XI (XI (XI (XI
                                   (XI (XI (XI XH))))))))))) with
                           | True -> None
                           | False ->
                             (match Z.eqb exp Z0 with
                              | True ->
                                Some (Pair
                                  ((Z.mul (Z.pow (Zneg XH) sign) frac), (Zneg
                                  (XO (XI (XO (XO (XI (XI (XO (XO (XO (XO
                                  XH)))))))))))))
                              | False ->
                                Some (Pair
                                  ((Z.mul (Z.pow (Zneg XH) sign)
                                     (Z.add (Zpos (XO (XO (XO (XO (XO (XO (XO
                                       (XO (XO (XO (XO (XO (XO (XO (XO (XO
                                       (XO (XO (XO (XO (XO (XO (XO (XO (XO
                                       (XO (XO (XO (XO (XO (XO (XO (XO (XO
                                       (XO (XO (XO (XO (XO (XO (XO (XO (XO
                                       (XO (XO (XO (XO (XO (XO (XO (XO (XO
                                       XH)))))))))))))))))))))))))))))))))))))))))))))))))))))
                                       frac)),
                                  (Z.sub exp (Zpos (XI (XI (XO (XO (XI (XI
                                    (XO (XO (XO (XO XH))))))))))))))))
                        | Cons (_, _) -> None))))))))

(** val residual_num : dyadic -> dyadic -> dyadic -> z **)

let residual_num a x b =
  let Pair (ma, ea) = a in
  let Pair (mx, ex) = x in
  let Pair (mb, eb) = b in
  let eprod = Z.add ea ex in
  let emin = Z.min eprod eb in
  Z.sub (Z.mul (Z.mul ma mx) (Z.pow (Zpos (XO XH)) (Z.sub eprod emin)))
    (Z.mul mb (Z.pow (Zpos (XO XH)) (Z.sub eb emin)))

(** val residual_zero : dyadic -> dyadic -> dyadic -> bool **)

let residual_zero a x b =
  Z.eqb (residual_num a x b) Z0

(** val decode_two : z list -> (dyadic, dyadic) prod option **)

let decode_two = function
| Nil -> None
| Cons (b0, l) ->
  (match l with
   | Nil -> None
   | Cons (b1, l0) ->
     (match l0 with
      | Nil -> None
      | Cons (b2, l1) ->
        (match l1 with
         | Nil -> None
         | Cons (b3, l2) ->
           (match l2 with
            | Nil -> None
            | Cons (b4, l3) ->
              (match l3 with
               | Nil -> None
               | Cons (b5, l4) ->
                 (match l4 with
                  | Nil -> None
                  | Cons (b6, l5) ->
                    (match l5 with
                     | Nil -> None
                     | Cons (b7, l6) ->
                       (match l6 with
                        | Nil -> None
                        | Cons (c0, l7) ->
                          (match l7 with
                           | Nil -> None
                           | Cons (c1, l8) ->
                             (match l8 with
                              | Nil -> None
                              | Cons (c2, l9) ->
                                (match l9 with
                                 | Nil -> None
                                 | Cons (c3, l10) ->
                                   (match l10 with
                                    | Nil -> None
                                    | Cons (c4, l11) ->
                                      (match l11 with
                                       | Nil -> None
                                       | Cons (c5, l12) ->
                                         (match l12 with
                                          | Nil -> None
                                          | Cons (c6, l13) ->
                                            (match l13 with
                                             | Nil -> None
                                             | Cons (c7, l14) ->
                                               (match l14 with
                                                | Nil ->
                                                  (match fp64_decode (Cons
                                                           (b0, (Cons (b1,
                                                           (Cons (b2, (Cons
                                                           (b3, (Cons (b4,
                                                           (Cons (b5, (Cons
                                                           (b6, (Cons (b7,
                                                           Nil)))))))))))))))) with
                                                   | Some a ->
                                                     (match fp64_decode (Cons
                                                              (c0, (Cons (c1,
                                                              (Cons (c2,
                                                              (Cons (c3,
                                                              (Cons (c4,
                                                              (Cons (c5,
                                                              (Cons (c6,
                                                              (Cons (c7,
                                                              Nil)))))))))))))))) with
                                                      | Some b ->
                                                        Some (Pair (a, b))
                                                      | None -> None)
                                                   | None -> None)
                                                | Cons (_, _) -> None))))))))))))))))

(** val decode_one : z list -> dyadic option **)

let decode_one = function
| Nil -> None
| Cons (b0, l) ->
  (match l with
   | Nil -> None
   | Cons (b1, l0) ->
     (match l0 with
      | Nil -> None
      | Cons (b2, l1) ->
        (match l1 with
         | Nil -> None
         | Cons (b3, l2) ->
           (match l2 with
            | Nil -> None
            | Cons (b4, l3) ->
              (match l3 with
               | Nil -> None
               | Cons (b5, l4) ->
                 (match l4 with
                  | Nil -> None
                  | Cons (b6, l5) ->
                    (match l5 with
                     | Nil -> None
                     | Cons (b7, l6) ->
                       (match l6 with
                        | Nil ->
                          fp64_decode (Cons (b0, (Cons (b1, (Cons (b2, (Cons
                            (b3, (Cons (b4, (Cons (b5, (Cons (b6, (Cons (b7,
                            Nil))))))))))))))))
                        | Cons (_, _) -> None))))))))

(** val bridge_check : z list -> z list -> bool **)

let bridge_check req res =
  match unwrap req with
  | Some req_payload ->
    (match unwrap res with
     | Some res_payload ->
       (match decode_two req_payload with
        | Some p ->
          let Pair (a, b) = p in
          (match decode_one res_payload with
           | Some x -> residual_zero a x b
           | None -> False)
        | None -> False)
     | None -> False)
  | None -> False
