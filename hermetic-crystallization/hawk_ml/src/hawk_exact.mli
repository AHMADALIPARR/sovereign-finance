(** Independent exact arithmetic model; not extracted Coq or HAWK signing code. *)
exception Domain of string
val nat_q : int -> Q.t
val qpow : Q.t -> Z.t -> Q.t
val geosum : Q.t -> int -> Q.t
module Probability : sig
  type 'a t
  val make : ('a * Q.t) list -> 'a t
  val total : 'a t -> Q.t
  val mass : 'a t -> ('a -> bool) -> Q.t
  val prob : 'a t -> ('a -> bool) -> Q.t
  val partition : 'a t -> ('a -> bool) -> Q.t * Q.t
  val union : 'a t -> ('a -> bool) -> ('a -> bool) -> Q.t
  val intersection : 'a t -> ('a -> bool) -> ('a -> bool) -> Q.t
  val difference : 'a t -> ('a -> bool) -> ('a -> bool) -> Q.t
  val pushforward : ('a -> 'b) -> 'a t -> 'b t
  val tv : cmp:('a -> 'a -> int) -> 'a t -> 'a t -> Q.t
end
module Gaussian : sig
  type t
  val make : base:Q.t -> radius:int -> t
  val weight : t -> int -> Q.t
  val normalizer : t -> Q.t
  val distribution : t -> int Probability.t
  val tail_upper : t -> Q.t
  val truncation_tv_upper : t -> Q.t
  val parity : t -> Q.t * Q.t
  val parity_bias : t -> Q.t
  val infinite_parity_bias_upper : t -> Q.t
end
module Gram : sig
  type t
  val make : Q.t array array -> t
  val dimension : t -> int
  val quadratic : t -> Q.t array -> Q.t
  val positive_definite : t -> bool
end
