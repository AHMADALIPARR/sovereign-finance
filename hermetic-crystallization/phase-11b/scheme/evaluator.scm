#lang racket
;;; Phase 11.B — Scheme semantic engine: reference evaluator.
;;; SPDX-License-Identifier: AGPL-3.0-only
;;;
;;; The reference evaluator for the admitted source subset.
;;; Explicit left-to-right, call-by-value evaluation order.
;;; Failures are values ((fail . reason)), never exceptions, so the
;;; differential harness can compare classified failures across
;;; runtimes. Comparisons return 1/0, exactly as the P-machine's
;;; comparison instructions do. Arrays are Racket vectors with
;;; bounds checks; an out-of-bounds access fails with BadAddress.
;;; Printed output is collected in a box threaded through every
;;; evaluation, including function bodies, so a print inside a
;;; function reaches the program's output.
;;;
;;; Scoping matches the C++ grammar's per-region slots and the ML
;;; type checker: a function body sees only its parameters and its
;;; own lets, never top-level lets. Closures therefore capture an
;;; empty environment; calls resolve through the program's function
;;; table, not through the environment.

(provide eval-program eval-expr eval-stmts)

(require "grammar.scm"
         "environment.scm"
         "lambda.scm"
         "arithmetic.scm")

;;; --- expression evaluation ---

(define (eval-expr env fns out e)
  (cond
    [(integer? e) (cons 'ok e)]
    [(symbol? e)
     (if (member e (env-names env))
         (cons 'ok (env-lookup env e))
         (cons 'fail 'UnboundVariable))]
    [(list? e)
     (let ([head (car e)])
       (cond
         [(eq? head '-)
          (if (= (length e) 2)
              (result-bind (eval-expr env fns out (cadr e)) checked-neg)
              (eval-binop env fns out 'sub (cadr e) (caddr e)))]
         [(eq? head '+) (eval-binop env fns out 'add (cadr e) (caddr e))]
         [(eq? head '*) (eval-binop env fns out 'mul (cadr e) (caddr e))]
         [(eq? head 'div) (eval-binop env fns out 'div (cadr e) (caddr e))]
         [(eq? head 'mod) (eval-binop env fns out 'mod (cadr e) (caddr e))]
         [(memq head '(= != < <= > >=))
          (eval-compare env fns out head (cadr e) (caddr e))]
         [(eq? head 'array)
          (eval-list env fns out (cdr e)
                     (lambda (vs) (cons 'ok (list->vector vs))))]
         [(eq? head 'index)
          (result-bind (eval-expr env fns out (cadr e))
                       (lambda (a)
                         (result-bind (eval-expr env fns out (caddr e))
                                      (lambda (i)
                                        (eval-index a i)))))]
         [(eq? head 'len)
          (result-bind (eval-expr env fns out (cadr e))
                       (lambda (a)
                         (if (vector? a)
                             (cons 'ok (vector-length a))
                             (cons 'fail 'NotAnArray))))]
         [(eq? head 'sum)
          (result-bind (eval-expr env fns out (cadr e))
                       (lambda (a)
                         (if (vector? a)
                             (eval-sum (vector->list a))
                             (cons 'fail 'NotAnArray))))]
         [(eq? head 'call)
          (eval-call env fns out (cadr e) (cddr e))]
         [else (cons 'fail 'UnsupportedExpression)]))]
    [else (cons 'fail 'UnsupportedExpression)]))

(define (eval-binop env fns out op a b)
  (result-bind (eval-expr env fns out a)
               (lambda (va)
                 (result-bind (eval-expr env fns out b)
                              (lambda (vb)
                                (case op
                                  [(add) (checked-add va vb)]
                                  [(sub) (checked-sub va vb)]
                                  [(mul) (checked-mul va vb)]
                                  [(div) (checked-div va vb)]
                                  [(mod) (checked-mod va vb)]))))))

(define (eval-compare env fns out op a b)
  (result-bind (eval-expr env fns out a)
               (lambda (va)
                 (result-bind (eval-expr env fns out b)
                              (lambda (vb)
                                (let ([pred (case op
                                              [(=) =]
                                              [(!=) (lambda (x y) (not (= x y)))]
                                              [(<) <]
                                              [(<=) <=]
                                              [(>) >]
                                              [(>=) >=])])
                                  (cons 'ok (if (pred va vb) 1 0))))))))

(define (eval-list env fns out es k)
  (let loop ([es es] [acc '()])
    (if (null? es)
        (k (reverse acc))
        (let ([r (eval-expr env fns out (car es))])
          (if (ok? r)
              (loop (cdr es) (cons (ok-value r) acc))
              r)))))

(define (eval-index a i)
  (cond
    [(not (vector? a)) (cons 'fail 'NotAnArray)]
    [(not (exact-integer? i)) (cons 'fail 'NotAnInteger)]
    [(or (< i 0) (>= i (vector-length a))) (cons 'fail 'BadAddress)]
    [else (cons 'ok (vector-ref a i))]))

(define (eval-sum vs)
  (let loop ([vs vs] [acc 0])
    (if (null? vs)
        (cons 'ok acc)
        (let ([r (checked-add acc (car vs))])
          (if (ok? r)
              (loop (cdr vs) (ok-value r))
              r)))))

(define (eval-call env fns out name args)
  (let ([c (assoc name fns)])
    (if (not c)
        (cons 'fail 'UnknownFunction)
        (eval-list env fns out args
                   (lambda (vals)
                     (apply-closure (cdr c) vals
                                    (lambda (stmts cenv)
                                      (eval-stmts stmts cenv fns out))))))))

;;; --- statement evaluation ---
;;; A statement returns (ok . 'unit), (fail . reason), or
;;; (return . value). eval-stmts stops at the first return or
;;; failure: a return becomes (ok . value) for the caller, a
;;; failure is passed through, and a block that ends without a
;;; return reports (ok . 'unit).

(define (eval-stmt env fns out s)
  (case (car s)
    [(let)
     (let ([r (eval-expr env fns out (caddr s))])
       (if (ok? r)
           (begin (env-define! env (cadr s) (ok-value r))
                  (cons 'ok 'unit))
           r))]
    [(set!)
     (let ([r (eval-expr env fns out (caddr s))])
       (cond
         [(fail? r) r]
         [(not (member (cadr s) (env-names env)))
          (cons 'fail 'UnboundVariable)]
         [else
          (env-set! env (cadr s) (ok-value r))
          (cons 'ok 'unit)]))]
    [(print)
     (let ([r (eval-expr env fns out (cadr s))])
       (if (ok? r)
           (begin (set-box! out (cons (ok-value r) (unbox out)))
                  (cons 'ok 'unit))
           r))]
    [(return)
     (let ([r (eval-expr env fns out (cadr s))])
       (if (ok? r)
           (cons 'return (ok-value r))
           r))]
    [else (cons 'fail 'UnsupportedStatement)]))

(define (eval-stmts stmts env fns out)
  (let loop ([stmts stmts])
    (cond
      [(null? stmts) (cons 'ok 'unit)]
      [else
       (let ([r (eval-stmt env fns out (car stmts))])
         (cond
           [(and (pair? r) (eq? (car r) 'return)) (cons 'ok (cdr r))]
           [(fail? r) r]
           [else (loop (cdr stmts))]))])))

;;; --- whole programs ---

(define (eval-program prog)
  (let ([prog (parse-program prog)])
    (let ([fns '()]
          [env (env-empty)]
          [out (box '())])
      ;; Build the function table: every fn-def becomes a closure
      ;; over an empty environment (see the scoping note above).
      (for ([f (in-list (program-fns prog))])
        (set! fns (cons (cons (fn-name f)
                              (make-closure (fn-params f) (fn-body f)
                                            (env-empty)))
                        fns)))
      (let ([r (eval-stmts (program-stmts prog) env fns out)])
        (if (fail? r)
            (hash 'ok #f 'fail (fail-reason r)
                  'output (reverse (unbox out)))
            (hash 'ok #t 'output (reverse (unbox out))))))))
