#lang racket
;;; Phase 11.B — Scheme semantic engine: reference entry point.
;;; SPDX-License-Identifier: AGPL-3.0-only
;;;
;;; run-reference evaluates a program twice, independently: once
;;; with the reference evaluator (evaluator.scm) and once by lowering
;;; it to P-machine code (the Scheme-side lowering below, mirroring
;;; ml/lowering.ml and grammar.hpp CodeGen) and running that code on
;;; the Scheme P-machine (pmachine.scm). The two canonical results
;;; (printed output, or a classified failure) are compared.
;;; Agreement is runtime evidence, not proof; a divergence is a
;;; finding, reported in the result hash.
;;;
;;; decode-f64-be / encode-f64-be are the CLOQ boundary: an 8-byte
;;; big-endian FP64 word decodes to an exact dyadic rational (or #f
;;; for NaN/Infinity), and an exact integer encodes to its FP64 word
;;; (or an explicit error when it is not exactly representable).

(provide run-reference lower-to-pmachine
         decode-f64-be encode-f64-be)

(require "grammar.scm"
         "evaluator.scm"
         "pmachine.scm"
         "arithmetic.scm")

;;; --- Scheme-side lowering (mirrors ml/lowering.ml) ---

(struct lower-state (code fn-arity fn-addr patches
                          next-scalar next-array names
                          in-function current-fn saw-return)
  #:mutable #:transparent)

(define (fresh-state)
  (lower-state '() '() '() '() 0 100 '() #f "" #f))

(define (emit st op [arg 0])
  (let ([instr (if (member op '(LIT LOD STO JMP JZ CALL))
                   (list op arg)
                   (list op))])
    (set-lower-state-code! st (append (lower-state-code st) (list instr)))
    (- (length (lower-state-code st)) 1)))

(define (patch st idx target)
  (set-lower-state-code!
   st
   (for/list ([instr (in-list (lower-state-code st))] [i (in-naturals)])
     (if (= i idx)
         (list (car instr) target)
         instr))))

(define (slot-of st name create?)
  (let ([hit (assoc name (lower-state-names st))])
    (cond
      [hit (cdr hit)]
      [(not create?) (error 'lower "undefined variable '~a" name)]
      [(>= (lower-state-next-scalar st) 100)
       (error 'lower "out of scalar slots (limit 100)")]
      [else
       (let ([s (lower-state-next-scalar st)])
         (set-lower-state-next-scalar! st (+ s 1))
         (set-lower-state-names! st (cons (cons name s) (lower-state-names st)))
         s)])))

(define (temp-slot st)
  (if (>= (lower-state-next-scalar st) 100)
      (error 'lower "out of scalar slots for temporaries (limit 100)")
      (let ([s (lower-state-next-scalar st)])
        (set-lower-state-next-scalar! st (+ s 1))
        s)))

(define (alloc-array st n)
  (let ([base (lower-state-next-array st)])
    (set-lower-state-next-array! st (+ base 1 n))
    (when (>= (lower-state-next-array st) 4096)
      (error 'lower "out of P-machine memory for array literal"))
    base))

(define (gen-expr st e)
  (cond
    [(integer? e) (emit st 'LIT e)]
    [(symbol? e) (emit st 'LOD (slot-of st e #f))]
    [(list? e)
     (let ([head (car e)])
       (cond
         [(eq? head '-)
          (if (= (length e) 2)
              (begin (gen-expr st (cadr e)) (emit st 'NEG))
              (begin (gen-expr st (cadr e))
                     (gen-expr st (caddr e))
                     (emit st 'SUB)))]
         [(eq? head '+)
          (gen-expr st (cadr e)) (gen-expr st (caddr e)) (emit st 'ADD)]
         [(eq? head '*)
          (gen-expr st (cadr e)) (gen-expr st (caddr e)) (emit st 'MUL)]
         [(eq? head 'div)
          (gen-expr st (cadr e)) (gen-expr st (caddr e)) (emit st 'DIV)]
         [(eq? head 'mod)
          (gen-expr st (cadr e)) (gen-expr st (caddr e)) (emit st 'MOD)]
         [(eq? head '=)
          (gen-expr st (cadr e)) (gen-expr st (caddr e)) (emit st 'EQ)]
         [(eq? head '!=)
          (gen-expr st (cadr e)) (gen-expr st (caddr e)) (emit st 'NE)]
         [(eq? head '<)
          (gen-expr st (cadr e)) (gen-expr st (caddr e)) (emit st 'LT)]
         [(eq? head '<=)
          (gen-expr st (cadr e)) (gen-expr st (caddr e)) (emit st 'LE)]
         [(eq? head '>)
          (gen-expr st (cadr e)) (gen-expr st (caddr e)) (emit st 'GT)]
         [(eq? head '>=)
          (gen-expr st (cadr e)) (gen-expr st (caddr e)) (emit st 'GE)]
         [(eq? head 'array)
          (let ([base (alloc-array st (length (cdr e)))])
            (emit st 'LIT base)
            (emit st 'LIT (length (cdr e)))
            (emit st 'STO base)
            (for ([elem (in-list (cdr e))] [i (in-naturals)])
              (emit st 'LIT base)
              (emit st 'LIT i)
              (gen-expr st elem)
              (emit st 'ASTORE))
            (emit st 'LIT base))]
         [(eq? head 'index)
          (gen-expr st (cadr e)) (gen-expr st (caddr e)) (emit st 'ALOAD)]
         [(eq? head 'len)
          (gen-expr st (cadr e)) (emit st 'ALEN)]
         [(eq? head 'sum) (gen-sum st (cadr e))]
         [(eq? head 'call)
          (let ([name (cadr e)] [args (cddr e)])
            (let ([arity (assoc name (lower-state-fn-arity st))])
              (unless arity
                (error 'lower "unknown function '~a" name))
              (unless (= (length args) (cdr arity))
                (error 'lower "function '~a' takes ~a argument(s), got ~a"
                       name (cdr arity) (length args)))
              (when (and (lower-state-in-function st)
                         (equal? name (lower-state-current-fn st)))
                (error 'lower "recursion not supported in v2 (function '~a)"
                       name))
              (for ([a (in-list args)]) (gen-expr st a))
              (let ([idx (emit st 'CALL 0)])
                (set-lower-state-patches!
                 st (cons (cons idx name) (lower-state-patches st))))))]
         [else (error 'lower "unsupported expression: ~s" e)]))]
    [else (error 'lower "unsupported expression: ~s" e)]))

(define (gen-sum st arr)
  (let ([t-base (temp-slot st)]
        [t-acc (temp-slot st)]
        [t-i (temp-slot st)])
    (gen-expr st arr)
    (emit st 'STO t-base)
    (emit st 'LIT 0) (emit st 'STO t-acc)
    (emit st 'LIT 0) (emit st 'STO t-i)
    (let ([loop (length (lower-state-code st))])
      (emit st 'LOD t-i)
      (emit st 'LOD t-base)
      (emit st 'ALEN)
      (emit st 'LT)
      (let ([jz (emit st 'JZ 0)])
        (emit st 'LOD t-base)
        (emit st 'LOD t-i)
        (emit st 'ALOAD)
        (emit st 'LOD t-acc)
        (emit st 'ADD)
        (emit st 'STO t-acc)
        (emit st 'LOD t-i)
        (emit st 'LIT 1)
        (emit st 'ADD)
        (emit st 'STO t-i)
        (emit st 'JMP loop)
        (patch st jz (length (lower-state-code st)))
        (emit st 'LOD t-acc)))))

(define (gen-stmt st s)
  (case (car s)
    [(return)
     (unless (lower-state-in-function st)
       (error 'lower "return outside function"))
     (gen-expr st (cadr s))
     (emit st 'RET)
     (set-lower-state-saw-return! st #t)]
    [(let)
     (let ([slot (slot-of st (cadr s) #t)])
       (gen-expr st (caddr s))
       (emit st 'STO slot))]
    [(set!)
     (let ([slot (slot-of st (cadr s) #f)])
       (gen-expr st (caddr s))
       (emit st 'STO slot))]
    [(print)
     (gen-expr st (cadr s))
     (emit st 'PRINT)]
    [else (error 'lower "unsupported statement: ~s" s)]))

(define (gen-function st f)
  (set-lower-state-names! st '())
  (set-lower-state-fn-addr!
   st (cons (cons (fn-name f) (length (lower-state-code st)))
            (lower-state-fn-addr st)))
  (let ([slots (map (lambda (p) (slot-of st p #t)) (fn-params f))])
    ;; Prologue: pop arguments into parameter slots, last first.
    (for ([s (in-list (reverse slots))]) (emit st 'STO s))
    (set-lower-state-in-function! st #t)
    (set-lower-state-current-fn! st (fn-name f))
    (set-lower-state-saw-return! st #f)
    (for ([s (in-list (fn-body f))]) (gen-stmt st s))
    (unless (lower-state-saw-return st)
      (error 'lower "function '~a' must end with return" (fn-name f)))
    (set-lower-state-in-function! st #f)
    (set-lower-state-current-fn! st "")))

(define (lower-to-pmachine prog-sexp)
  (let ([prog (parse-program prog-sexp)]
        [st (fresh-state)])
    (for ([f (in-list (program-fns prog))])
      (when (assoc (fn-name f) (lower-state-fn-arity st))
        (error 'lower "duplicate function '~a" (fn-name f)))
      (set-lower-state-fn-arity!
       st (cons (cons (fn-name f) (length (fn-params f)))
                (lower-state-fn-arity st))))
    (let ([jmp-main (emit st 'JMP 0)])
      (for ([f (in-list (program-fns prog))]) (gen-function st f))
      (patch st jmp-main (length (lower-state-code st)))
      (set-lower-state-names! st '())
      (set-lower-state-in-function! st #f)
      (for ([s (in-list (program-stmts prog))]) (gen-stmt st s))
      (emit st 'HALT)
      (for ([p (in-list (lower-state-patches st))])
        (let ([addr (assoc (cdr p) (lower-state-fn-addr st))])
          (unless addr
            (error 'lower "call to undefined function '~a" (cdr p)))
          (patch st (car p) (cdr addr))))
      (lower-state-code st))))

;;; --- comparison of the two independent legs ---

(define (results-agree? ref pm)
  (cond
    [(and (hash-ref ref 'ok) (hash-ref pm 'ok))
     (equal? (hash-ref ref 'output) (hash-ref pm 'output))]
    [(and (not (hash-ref ref 'ok)) (not (hash-ref pm 'ok)))
     (eq? (hash-ref ref 'fail) (hash-ref pm 'fail))]
    [else #f]))

(define (run-reference prog-sexp)
  (let ([ref
         (with-handlers ([exn:fail?
                          (lambda (e)
                            (hash 'ok #f 'fail 'EvalError
                                  'message (exn-message e) 'output '()))])
           (eval-program prog-sexp))]
        [pm
         (with-handlers ([exn:fail?
                          (lambda (e)
                            (hash 'ok #f 'fail 'LowerError
                                  'message (exn-message e) 'output '()
                                  'steps 0))])
           (run-code (lower-to-pmachine prog-sexp)))])
    (hash 'reference ref
          'pmachine pm
          'agree (results-agree? ref pm))))

;;; --- CLOQ boundary: FP64 words <-> exact rationals ---

(define (decode-f64-be bs)
  (and (= (length bs) 8)
       (let ([w (foldl (lambda (b a) (+ (* 256 a) b)) 0 bs)])
         (let ([e (bitwise-and (arithmetic-shift w -52) 2047)]
               [m (bitwise-and w 4503599627370495)]
               [sign (if (= (arithmetic-shift w -63) 0) 1 -1)])
           (cond
             [(= e 2047) #f]
             [(= e 0) (dyadic->rational sign m -1074)]
             [else (dyadic->rational sign (+ 4503599627370496 m) (- e 1075))])))))

(define (encode-f64-be v)
  (cond
    [(= v 0) (make-list 8 0)]
    [else
     (let ([sign (if (< v 0) -1 1)]
           [m (abs v)]
           [e 0])
       (let loop ()
         (cond
           [(< m 4503599627370496)
            (set! m (* 2 m)) (set! e (- e 1)) (loop)]
           [(>= m 9007199254740992)
            (if (odd? m)
                (error 'encode-f64-be
                       "integer not exactly representable as FP64")
                (begin (set! m (/ m 2)) (set! e (+ e 1)) (loop)))]
           [else (void)]))
       (let ([exp-field (+ e 1075)])
         (unless (<= 1 exp-field 2046)
           (error 'encode-f64-be "exponent outside the finite FP64 range"))
         (let ([word (+ (if (< sign 0) (arithmetic-shift 1 63) 0)
                        (arithmetic-shift exp-field 52)
                        (- m 4503599627370496))])
           (for/list ([k (in-range 8)])
             (bitwise-and (arithmetic-shift word (- (* 8 (- 7 k)))) 255)))))]))

;;; --- entry point ---

(define (selftest)
  (define cases
    (list
     (list "arith" '(program (print (+ 2 (* 3 4)))) '(14))
     (list "precedence" '(program (print (div (- 10 4) 2))) '(3))
     (list "arrays" '(program (let a (array 1 2 3 4))
                              (print (sum a)) (print (len a)) (print (index a 2)))
           '(10 4 3))
     (list "fn" '(program (fn double (x) (return (* x 2)))
                          (print (call double 21)))
           '(42))
     (list "div0" '(program (print (div 1 0))) 'DivByZero)
     (list "oob" '(program (let a (array 1)) (print (index a 5))) 'BadAddress)
     (list "overflow" '(program (print (+ 9223372036854775807 1))) 'ArithOverflow)
     (list "neg-div" '(program (print (div -7 2)) (print (mod -7 2))) '(-3 -1))))
  (define passed 0)
  (define failed 0)
  (for ([c (in-list cases)])
    (let* ([name (first c)]
           [prog (second c)]
           [expected (third c)]
           [report (run-reference prog)]
           [ref (hash-ref report 'reference)])
      (let ([ok (if (list? expected)
                    (and (hash-ref ref 'ok)
                         (equal? (hash-ref ref 'output) expected)
                         (hash-ref report 'agree))
                    (and (not (hash-ref ref 'ok))
                         (eq? (hash-ref ref 'fail) expected)
                         (hash-ref report 'agree)))])
        (if ok
            (begin (set! passed (+ passed 1))
                   (printf "PASS ~a\n" name))
            (begin (set! failed (+ failed 1))
                   (printf "FAIL ~a: ~s\n" name report))))))
  (printf "selftest: ~a passed, ~a failed\n" passed failed)
  (if (= failed 0) 0 1))

(module+ main
  (let ([args (current-command-line-arguments)])
    (if (= (vector-length args) 0)
        (exit (selftest))
        (for ([path (in-vector args)])
          (let ([sexp (call-with-input-file path read)])
            (printf "~a: ~s\n" path (run-reference sexp)))))))
