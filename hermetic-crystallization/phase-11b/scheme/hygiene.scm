#lang racket
;;; Phase 11.B — Scheme semantic engine: hygienic substitution.
;;; SPDX-License-Identifier: AGPL-3.0-only
;;;
;;; Capture-avoiding substitution over the admitted program form.
;;; Binders are `let` (binds in the following statements of the
;;; same block) and `fn` parameters (bind in the function body).
;;; When a substitution would capture a free variable of the
;;; replacement, the binder is renamed to a fresh name first.
;;; Fresh names come from a deterministic counter, so receipts are
;;; reproducible. There are no macros in the admitted subset, so no
;;; macro hygiene is needed; this module covers the core language.

(provide fresh-name
         free-vars-expr
         subst-expr
         subst-stmts
         subst-fn
         rename-in-stmts)

(define name-counter (box 0))

(define (fresh-name base)
  (set-box! name-counter (+ (unbox name-counter) 1))
  (string->symbol (format "~a__~a" base (unbox name-counter))))

;;; --- free variables of an expression (function names in `call`
;;; are not variables) ---

(define (free-vars-expr e)
  (cond
    [(integer? e) '()]
    [(symbol? e) (list e)]
    [(list? e)
     (let ([head (car e)])
       (cond
         [(eq? head '-)
          (if (= (length e) 2)
              (free-vars-expr (cadr e))
              (append (free-vars-expr (cadr e))
                      (free-vars-expr (caddr e))))]
         [(memq head '(+ * div mod = != < <= > >=))
          (append (free-vars-expr (cadr e))
                  (free-vars-expr (caddr e)))]
         [(eq? head 'array)
          (append-map free-vars-expr (cdr e))]
         [(eq? head 'index)
          (append (free-vars-expr (cadr e))
                  (free-vars-expr (caddr e)))]
         [(eq? head 'len) (free-vars-expr (cadr e))]
         [(eq? head 'sum) (free-vars-expr (cadr e))]
         [(eq? head 'call)
          (append-map free-vars-expr (cddr e))]
         [else '()]))]
    [else '()]))

;;; --- substitution in one expression (no binders in expressions) ---

(define (subst-expr e var repl)
  (cond
    [(integer? e) e]
    [(symbol? e) (if (eq? e var) repl e)]
    [(list? e)
     (let ([head (car e)])
       (cond
         [(eq? head '-)
          (if (= (length e) 2)
              (list '- (subst-expr (cadr e) var repl))
              (list '- (subst-expr (cadr e) var repl)
                    (subst-expr (caddr e) var repl)))]
         [(memq head '(+ * div mod = != < <= > >=))
          (list head
                (subst-expr (cadr e) var repl)
                (subst-expr (caddr e) var repl))]
         [(eq? head 'array)
          (cons 'array (map (lambda (x) (subst-expr x var repl)) (cdr e)))]
         [(eq? head 'index)
          (list 'index
                (subst-expr (cadr e) var repl)
                (subst-expr (caddr e) var repl))]
         [(eq? head 'len)
          (list 'len (subst-expr (cadr e) var repl))]
         [(eq? head 'sum)
          (list 'sum (subst-expr (cadr e) var repl))]
         [(eq? head 'call)
          (cons 'call
                (cons (cadr e)
                      (map (lambda (x) (subst-expr x var repl)) (cddr e))))]
         [else (error 'subst-expr "unknown expression form: ~s" e)]))]
    [else (error 'subst-expr "not an expression: ~s" e)]))

;;; --- substitution in one statement (let is handled by subst-stmts) ---

(define (subst-stmt s var repl)
  (case (car s)
    [(set!)
     ;; The target is a binding position, never substituted; only
     ;; the value expression is.
     (list 'set! (cadr s) (subst-expr (caddr s) var repl))]
    [(print) (list 'print (subst-expr (cadr s) var repl))]
    [(return) (list 'return (subst-expr (cadr s) var repl))]
    [else (error 'subst-stmt "not a substitutable statement: ~s" s)]))

;;; --- renaming of free occurrences (stops at a rebinding let) ---

(define (rename-in-stmt s old new)
  (case (car s)
    [(let)
     ;; The binder is renamed by the caller; here only the
     ;; initializer is renamed (the binder is not yet in scope).
     (list 'let (cadr s) (subst-expr (caddr s) old new))]
    [(set!)
     (list 'set! (if (eq? (cadr s) old) new (cadr s))
           (subst-expr (caddr s) old new))]
    [(print) (list 'print (subst-expr (cadr s) old new))]
    [(return) (list 'return (subst-expr (cadr s) old new))]
    [else (error 'rename-in-stmt "not a statement: ~s" s)]))

(define (rename-in-stmts stmts old new)
  (cond
    [(null? stmts) '()]
    [else
     (let ([s (car stmts)] [rest (cdr stmts)])
       (if (and (eq? (car s) 'let) (eq? (cadr s) old))
           ;; This let rebinds `old`: rename in its initializer,
           ;; then stop (later occurrences refer to the new binding).
           (cons (rename-in-stmt s old new) rest)
           (cons (rename-in-stmt s old new)
                 (rename-in-stmts rest old new))))]))

;;; --- substitution over a statement list, in order ---
;;; A `let` binds its variable in the FOLLOWING statements.

(define (subst-stmts stmts var repl)
  (cond
    [(null? stmts) '()]
    [else
     (let ([s (car stmts)] [rest (cdr stmts)])
       (if (eq? (car s) 'let)
           (let ([x (cadr s)]
                 [e2 (subst-expr (caddr s) var repl)])
             (cond
               [(eq? x var)
                ;; x shadows var from here on: keep the let, and
                ;; return the rest unchanged.
                (cons (list 'let x e2) rest)]
               [(memq x (free-vars-expr repl))
                ;; x would be captured by the replacement: rename
                ;; the binder to a fresh name first.
                (let ([fresh (fresh-name x)])
                  (cons (list 'let fresh e2)
                        (subst-stmts (rename-in-stmts rest x fresh)
                                     var repl)))]
               [else
                (cons (list 'let x e2)
                      (subst-stmts rest var repl))]))
           (cons (subst-stmt s var repl)
                 (subst-stmts rest var repl))))]))

;;; --- substitution over a function definition ---

(define (subst-fn f var repl)
  (let ([name (cadr f)]
        [params (caddr f)]
        [body (cdddr f)])
    (if (memq var params)
        f
        (let ([clash (filter (lambda (p) (memq p (free-vars-expr repl)))
                             params)])
          (if (null? clash)
              (list* 'fn name params (subst-stmts body var repl))
              (let-values ([(new-params new-body)
                            (for/fold ([ps params] [bs body])
                                      ([p (in-list clash)])
                              (let ([fresh (fresh-name p)])
                                (values
                                 (map (lambda (q) (if (eq? q p) fresh q)) ps)
                                 (rename-in-stmts bs p fresh))))])
                (list* 'fn name new-params
                       (subst-stmts new-body var repl))))))))
