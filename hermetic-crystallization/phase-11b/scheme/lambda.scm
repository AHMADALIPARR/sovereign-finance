#lang racket
;;; Phase 11.B — Scheme semantic engine: closures and lambda calculus.
;;; SPDX-License-Identifier: AGPL-3.0-only
;;;
;;; A closure captures the lexical environment in which its function
;;; was defined. The evaluator builds a closure for every fn-def and
;;; applies it through apply-closure, so function application always
;;; runs in the defining environment, never in the caller's.
;;;
;;; apply-closure takes the body evaluator as a parameter
;;; (eval-body : stmts env -> (ok . value) | (fail . reason)) so
;;; that this module does not depend on the evaluator: the cycle is
;;; broken by passing the procedure in, not by requiring it.
;;;
;;; Results use the shared convention of arithmetic.scm:
;;;   (cons 'ok value)   — success
;;;   (cons 'fail reason) — failure, reason a symbol

(provide (struct-out closure)
         make-closure
         apply-closure)

(require "environment.scm")

(struct closure (params body env) #:transparent)

(define (make-closure params body env)
  (closure params body env))

(define (apply-closure c args eval-body)
  (unless (= (length (closure-params c)) (length args))
    (error 'apply-closure
           "arity mismatch: function takes ~a argument(s), got ~a"
           (length (closure-params c)) (length args)))
  (let ([env (env-extend (closure-env c) (closure-params c) args)])
    (eval-body (closure-body c) env)))
