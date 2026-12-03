#lang racket
;;; Phase 11.B — Scheme semantic engine: S-expression grammar.
;;; SPDX-License-Identifier: AGPL-3.0-only
;;;
;;; The admitted source subset (charter section 4) as S-expressions.
;;; External S-expressions are DATA: parse-program validates the
;;; structure and returns it, or raises an explicit error. It never
;;; evaluates the input. Unsupported constructs are rejected, not
;;; silently faked.
;;;
;;; Program form:
;;;   (program <fn-def> ... <stmt> ...)
;;;   fn-def: (fn name (param ...) <stmt> ...)
;;;   stmt:   (let x e) | (set! x e) | (print e) | (return e)
;;;   expr:   <exact integer> | <symbol>
;;;           (- e) | (+ a b) | (- a b) | (* a b) | (div a b) | (mod a b)
;;;           (= a b) | (!= a b) | (< a b) | (<= a b) | (> a b) | (>= a b)
;;;           (array e ...) | (index a i) | (len a) | (sum a)
;;;           (call f arg ...)
;;; There is no if in the admitted subset (control flow is the sum
;;; loop and function calls), no lambda in source programs, and no
;;; floating-point literal. Recursion is rejected.

(provide parse-program
         program-fns program-stmts
         fn-name fn-params fn-body
         valid-expr? valid-stmt?)

(define int64-min -9223372036854775808)
(define int64-max 9223372036854775807)

(define (int64-literal? v)
  (and (exact-integer? v) (<= int64-min v int64-max)))

(define binops '(+ - * div mod = != < <= > >=))

(define (binop? s) (and (symbol? s) (memq s binops)))

;;; --- validation ---

(define (valid-expr? e)
  (cond
    [(int64-literal? e) #t]
    [(symbol? e) #t]
    [(and (list? e) (not (null? e)))
     (let ([head (car e)])
       (cond
         [(eq? head '-)
          ;; '-' is both unary negation (length 2) and binary
          ;; subtraction (length 3); both are in the admitted subset.
          (or (and (= (length e) 2) (valid-expr? (cadr e)))
              (and (= (length e) 3)
                   (valid-expr? (cadr e))
                   (valid-expr? (caddr e))))]
         [(binop? head)
          (and (= (length e) 3)
               (valid-expr? (cadr e))
               (valid-expr? (caddr e)))]
         [(eq? head 'array)
          (andmap valid-expr? (cdr e))]
         [(eq? head 'index)
          (and (= (length e) 3)
               (valid-expr? (cadr e))
               (valid-expr? (caddr e)))]
         [(eq? head 'len)
          (and (= (length e) 2) (valid-expr? (cadr e)))]
         [(eq? head 'sum)
          (and (= (length e) 2) (valid-expr? (cadr e)))]
         [(eq? head 'call)
          (and (>= (length e) 2)
               (symbol? (cadr e))
               (andmap valid-expr? (cddr e)))]
         [else #f]))]
    [else #f]))

(define (valid-stmt? s)
  (and (list? s) (not (null? s))
       (let ([head (car s)])
         (cond
           [(eq? head 'let)
            (and (= (length s) 3)
                 (symbol? (cadr s))
                 (valid-expr? (caddr s)))]
           [(eq? head 'set!)
            (and (= (length s) 3)
                 (symbol? (cadr s))
                 (valid-expr? (caddr s)))]
           [(eq? head 'print)
            (and (= (length s) 2) (valid-expr? (cadr s)))]
           [(eq? head 'return)
            (and (= (length s) 2) (valid-expr? (cadr s)))]
           [else #f]))))

(define (valid-fn? f)
  (and (list? f) (>= (length f) 3)
       (eq? (car f) 'fn)
       (symbol? (cadr f))
       (list? (caddr f))
       (andmap symbol? (caddr f))
       (andmap valid-stmt? (cdddr f))))

;;; --- accessors over the validated program form ---

(define (program-fns prog) (filter valid-fn? (cdr prog)))
(define (program-stmts prog)
  (filter (lambda (x) (not (valid-fn? x))) (cdr prog)))

(define (fn-name f) (cadr f))
(define (fn-params f) (caddr f))
(define (fn-body f) (cdddr f))

;;; --- the parser: validation only, never evaluation ---

(define (parse-program sexp)
  (unless (and (list? sexp) (not (null? sexp)) (eq? (car sexp) 'program))
    (error 'parse-program "a program must be a list starting with 'program"))
  (for ([item (in-list (cdr sexp))])
    (unless (or (valid-fn? item) (valid-stmt? item))
      (error 'parse-program
             "unsupported construct (not a function definition or a statement): ~s"
             item)))
  ;; A function body must end with a return, and no top-level
  ;; statement may be a return (mirrors grammar.hpp CodeGen).
  (for ([f (in-list (program-fns sexp))])
    (unless (and (not (null? (fn-body f)))
                 (eq? (car (last (fn-body f))) 'return))
      (error 'parse-program
             "function '~a' must end with return" (fn-name f))))
  (for ([s (in-list (program-stmts sexp))])
    (when (eq? (car s) 'return)
      (error 'parse-program "return outside function")))
  ;; Duplicate function names are rejected.
  (let ([names (map fn-name (program-fns sexp))])
    (unless (= (length names) (length (remove-duplicates names)))
      (error 'parse-program "duplicate function definition")))
  sexp)
