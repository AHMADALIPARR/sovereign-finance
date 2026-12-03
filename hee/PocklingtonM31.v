(* SPDX-License-Identifier: AGPL-3.0-only *)
(* PocklingtonM31.v *)
(* Mersenne prime Q = 2^31 - 1 = 2147483647 via Pocklington. *)
(* Q - 1 = 2 * 3^2 * 7 * 11 * 31 * 151 * 331, fully factored into verified *)
(* primes. Small certificates for 7, 31, 151, 331 join prime_2, prime_3, *)
(* prime_11 from NandFermat.v / NandPocklington.v. Discharges the *)
(* "Fermat: Q prime" assumption of the HEE specification. *)
(* Verification: coqc exit 0, coqchk exit 0, Print Assumptions closed, *)
(* l0_gate.pl ADMIT, SHA3-512 provenance. *)

Require Import Bool Lia Arith List Nat.
Require Import ZArith Znumtheory Permutation.
Require Import FermatNumbers.
Require Import NandFermat.
Require Import NandPocklington.
Import ListNotations.

(* Witnesses found by exhaustive search over a = 2..50 (perl, modpow + gcd):
   7: a=3; 31: a=3; 151: a=6; 331: a=3; Q: a=7. Each satisfies a^(p-1) = 1
   mod p and gcd(a^((p-1)/q) - 1, p) = 1 for every prime q in its list. *)

Definition wit7 (q : Z) : Z := 3.
Definition wit31 (q : Z) : Z := 3.
Definition wit151 (q : Z) : Z := 6.
Definition wit331 (q : Z) : Z := 3.
Definition witQ (q : Z) : Z := 7.

Lemma prime_7 : prime 7.
Proof.
  apply (pocklington_sound_gen 7 [2;3] wit7).
  - lia.
  - intros q Hq. simpl in Hq.
    destruct Hq as [Heq|[Heq|[]]]; subst q.
    + split; [lia | split; [exact prime_2 |
        split; [exists 3; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((7 - 1) / 2)%Z with 3%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_3 |
        split; [exists 2; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((7 - 1) / 3)%Z with 2%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
  - repeat constructor.
    + simpl. intros [H|[]]; discriminate.
    + simpl. intros [].
  - simpl. lia.
Qed.

Lemma prime_31 : prime 31.
Proof.
  apply (pocklington_sound_gen 31 [2;3;5] wit31).
  - lia.
  - intros q Hq. simpl in Hq.
    destruct Hq as [Heq|[Heq|[Heq|[]]]]; subst q.
    + split; [lia | split; [exact prime_2 |
        split; [exists 15; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((31 - 1) / 2)%Z with 15%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_3 |
        split; [exists 10; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((31 - 1) / 3)%Z with 10%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_5 |
        split; [exists 6; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((31 - 1) / 5)%Z with 6%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
  - repeat constructor.
    + simpl. intros [H|[H|[]]]; discriminate.
    + simpl. intros [H|[]]; discriminate.
    + simpl. intros [].
  - simpl. lia.
Qed.

Lemma prime_151 : prime 151.
Proof.
  apply (pocklington_sound_gen 151 [2;3;5] wit151).
  - lia.
  - intros q Hq. simpl in Hq.
    destruct Hq as [Heq|[Heq|[Heq|[]]]]; subst q.
    + split; [lia | split; [exact prime_2 |
        split; [exists 75; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((151 - 1) / 2)%Z with 75%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_3 |
        split; [exists 50; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((151 - 1) / 3)%Z with 50%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_5 |
        split; [exists 30; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((151 - 1) / 5)%Z with 30%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
  - repeat constructor.
    + simpl. intros [H|[H|[]]]; discriminate.
    + simpl. intros [H|[]]; discriminate.
    + simpl. intros [].
  - simpl. lia.
Qed.

Lemma prime_331 : prime 331.
Proof.
  apply (pocklington_sound_gen 331 [2;3;5;11] wit331).
  - lia.
  - intros q Hq. simpl in Hq.
    destruct Hq as [Heq|[Heq|[Heq|[Heq|[]]]]]; subst q.
    + split; [lia | split; [exact prime_2 |
        split; [exists 165; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((331 - 1) / 2)%Z with 165%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_3 |
        split; [exists 110; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((331 - 1) / 3)%Z with 110%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_5 |
        split; [exists 66; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((331 - 1) / 5)%Z with 66%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_11 |
        split; [exists 30; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((331 - 1) / 11)%Z with 30%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
  - repeat constructor.
    + simpl. intros [H|[H|[H|[]]]]; discriminate.
    + simpl. intros [H|[H|[]]]; discriminate.
    + simpl. intros [H|[]]; discriminate.
    + simpl. intros [].
  - simpl. lia.
Qed.

Lemma prime_2147483647 : prime 2147483647.
Proof.
  apply (pocklington_sound_gen 2147483647 [2;3;7;11;31;151;331] witQ).
  - lia.
  - intros q Hq. simpl in Hq.
    destruct Hq as [Heq|[Heq|[Heq|[Heq|[Heq|[Heq|[Heq|[]]]]]]]]; subst q.
    + split; [lia | split; [exact prime_2 |
        split; [exists 1073741823; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((2147483647 - 1) / 2)%Z with 1073741823%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_3 |
        split; [exists 715827882; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((2147483647 - 1) / 3)%Z with 715827882%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_7 |
        split; [exists 306783378; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((2147483647 - 1) / 7)%Z with 306783378%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_11 |
        split; [exists 195225786; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((2147483647 - 1) / 11)%Z with 195225786%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_31 |
        split; [exists 69273666; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((2147483647 - 1) / 31)%Z with 69273666%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_151 |
        split; [exists 14221746; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((2147483647 - 1) / 151)%Z with 14221746%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
    + split; [lia | split; [exact prime_331 |
        split; [exists 6487866; reflexivity |
        split; [rewrite <- modpow_correct by lia; reflexivity |
                replace ((2147483647 - 1) / 331)%Z with 6487866%Z by reflexivity;
                rewrite gcd_pow_sub_one by lia;
                rewrite <- modpow_correct by lia; reflexivity]]]].
  - repeat constructor.
    + simpl. intros [H|[H|[H|[H|[H|[H|[]]]]]]]; discriminate.
    + simpl. intros [H|[H|[H|[H|[H|[]]]]]]; discriminate.
    + simpl. intros [H|[H|[H|[H|[]]]]]; discriminate.
    + simpl. intros [H|[H|[H|[]]]]; discriminate.
    + simpl. intros [H|[H|[]]]; discriminate.
    + simpl. intros [H|[]]; discriminate.
    + simpl. intros [].
  - simpl. lia.
Qed.
