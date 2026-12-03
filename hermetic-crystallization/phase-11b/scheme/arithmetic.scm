#lang racket
;;; Phase 11.B — Scheme semantic engine: exact arithmetic.
;;; SPDX-License-Identifier: AGPL-3.0-only
;;;
;;; Exact integer and rational reference arithmetic. Racket's exact
;;; integers are unbounded, so the checked operations compute the
;;; exact mathematical result first and then check the int64 range:
;;; a result outside [-2^63, 2^63-1] fails closed with ArithOverflow,
;;; exactly as the P-machine's checked operations do. Division and
;;; remainder are truncating (quotient/remainder), matching C++.
;;;
;;; Results use the shared convention:
;;;   (cons 'ok value)    — success
;;;   (cons 'fail reason) — failure, reason a symbol
;;;     'ArithOverflow | 'DivByZero | 'BadAddress | ...

(provide int64-min int64-max in-int64?
         ok? ok-value fail? fail-reason result-bind
         checked-add checked-sub checked-mul checked-neg
         checked-div checked-mod
         dyadic->rational)

(define int64-min -9223372036854775808)
(define int64-max 9223372036854775807)

(define (in-int64? v)
  (and (exact-integer? v) (<= int64-min v int64-max)))

(define (ok? r) (and (pair? r) (eq? (car r) 'ok)))
(define (ok-value r) (cdr r))
(define (fail? r) (and (pair? r) (eq? (car r) 'fail)))
(define (fail-reason r) (cdr r))

(define (result-bind r f)
  (if (ok? r) (f (cdr r)) r))

(define (check-range v)
  (if (in-int64? v)
      (cons 'ok v)
      (cons 'fail 'ArithOverflow)))

(define (checked-add a b) (check-range (+ a b)))
(define (checked-sub a b) (check-range (- a b)))
(define (checked-mul a b) (check-range (* a b)))

(define (checked-neg a)
  (if (= a int64-min)
      (cons 'fail 'ArithOverflow)
      (cons 'ok (- a))))

(define (checked-div a b)
  (cond
    [(= b 0) (cons 'fail 'DivByZero)]
    [(and (= a int64-min) (= b -1)) (cons 'fail 'ArithOverflow)]
    [else (cons 'ok (quotient a b))]))

(define (checked-mod a b)
  (cond
    [(= b 0) (cons 'fail 'DivByZero)]
    [(and (= a int64-min) (= b -1)) (cons 'fail 'ArithOverflow)]
    [else (cons 'ok (remainder a b))]))

;;; Exact dyadic rational: sign * mantissa * 2^exponent.
;;; Racket's exact arithmetic keeps this exact for any exponent
;;; (a negative exponent yields an exact rational).
(define (dyadic->rational sign mantissa exponent)
  (* sign mantissa (expt 2 exponent)))
