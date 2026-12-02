(* Hermetic Crystallization — EasyCrypt commitment specification.
   Status: UNCHECKED (easycrypt unavailable on this machine).
   This file contains DEFINITIONS ONLY: the commitment scheme, the
   binding game and the hiding game. No lemma is stated, no proof is
   claimed, and no security property is concluded. The binding and
   hiding proof obligations are OPEN (see ledger). Production
   cryptography must use independently validated standardized
   implementations; nothing here authorizes a production claim. *)

require import AllCore Int.

theory HermeticCommitment.

  (* SHA3-512 as an abstract digest function. The function is
     uninterpreted here: no collision resistance is assumed by
     this specification. *)
  type digest.
  op H : bytes -> digest.

  (* A commitment binds a value to a random nonce. *)
  type commitment = digest * digest.
  op commit (v : bytes) (r : bytes) : commitment =
    (H (v ++ r), H r).

  (* Binding game: the adversary wins by opening one commitment
     two different ways. The game defines the property; the
     reduction to digest collision resistance is OPEN. *)
  module type Adv = {
    proc commit () : commitment
    proc open (c : commitment) : (bytes * bytes) option
  }.

  module BindingGame (A : Adv) = {
    proc main () : bool = {
      var c, o1, o2;
      c <@ A.commit();
      o1 <@ A.open(c);
      o2 <@ A.open(c);
      return (o1 <> None /\ o2 <> None /\
              oget o1 <> oget o2 /\
              commit (oget o1).`1 (oget o1).`2 = c /\
              commit (oget o2).`1 (oget o2).`2 = c);
    }
  }.

  (* Hiding game: the adversary cannot distinguish commitments to
     two chosen values under a caller-supplied random nonce. The
     game defines the property; the reduction to digest preimage
     resistance is OPEN. *)
  module HidingGame (A : Adv) = {
    var b : bool.
    proc main (v0 v1 r : bytes) : bool = {
      var c, guess;
      b <$ {true, false};
      if b then c <- commit v0 r else c <- commit v1 r;
      guess <@ A.open(c);
      return guess = Some (if b then (v0, r) else (v1, r));
    }
  }.

end HermeticCommitment.
