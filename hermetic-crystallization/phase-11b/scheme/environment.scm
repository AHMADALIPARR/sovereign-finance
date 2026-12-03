#lang racket
;;; Phase 11.B — Scheme semantic engine: lexical environments.
;;; SPDX-License-Identifier: AGPL-3.0-only
;;;
;;; An environment is a list of frames. A frame is a BOX holding a
;;; list of (name . box) pairs: the box makes the frame itself
;;; mutable, so env-define! adds a binding to the innermost frame
;;; in place and every closure over the environment sees it. Lookup
;;; walks outward from the innermost frame. An unbound variable is
;;; an explicit error, never a default value.

(provide env-empty env-extend env-define! env-lookup env-set!
         env-names)

(define (env-empty) (list (box '())))

;;; Extend an environment with one frame binding [names] to [values].
;;; The two lists must have the same length.
(define (env-extend env names values)
  (unless (= (length names) (length values))
    (error 'env-extend "parameter/argument length mismatch"))
  (cons (box (map (lambda (n v) (cons n (box v))) names values)) env))

;;; Define a binding in the innermost frame, in place. Returns the
;;; environment (for convenience; the mutation already happened).
(define (env-define! env name value)
  (let ([frame (car env)])
    (let ([existing (assoc name (unbox frame))])
      (if existing
          (set-box! (cdr existing) value)
          (set-box! frame (cons (cons name (box value)) (unbox frame)))))
    env))

(define (env-lookup env name)
  (let loop ([frames env])
    (cond
      [(null? frames)
       (error 'env-lookup "unbound variable '~a" name)]
      [else
       (let ([hit (assoc name (unbox (car frames)))])
         (if hit
             (unbox (cdr hit))
             (loop (cdr frames))))])))

(define (env-set! env name value)
  (let loop ([frames env])
    (cond
      [(null? frames)
       (error 'env-set! "assignment to undefined variable '~a" name)]
      [else
       (let ([hit (assoc name (unbox (car frames)))])
         (if hit
             (set-box! (cdr hit) value)
             (loop (cdr frames))))])))

(define (env-names env)
  (remove-duplicates (append-map (lambda (f) (map car (unbox f))) env)))
