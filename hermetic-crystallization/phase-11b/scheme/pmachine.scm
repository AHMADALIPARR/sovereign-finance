#lang racket
;;; Phase 11.B — Scheme semantic engine: the P-machine in Scheme.
;;; SPDX-License-Identifier: AGPL-3.0-only
;;;
;;; A P-machine in Scheme mirroring hermetic-crystallization/src/
;;; pmachine.hpp exactly: the same 29 instructions, the same memory
;;; (4096 cells), value-stack (1024) and call-stack (256) limits,
;;; the same failure classes, the same checked int64 arithmetic
;;; (via arithmetic.scm), the same array layout (mem[base] = length,
;;; elements follow) including the FRACTURE fix against forged
;;; length cells, and the same default step limit (100000).
;;; Deterministic: same program, same outcome, every run.
;;; This is an independent implementation, not a wrapper around the
;;; C++ machine: it is the Scheme leg of the differential harness.

(provide mem-size stack-max call-max default-max-steps
         make-machine run-code disassemble)

(require "arithmetic.scm")

(define mem-size 4096)
(define stack-max 1024)
(define call-max 256)
(define default-max-steps 100000)

(struct machine (mem stack calls pc output steps failed fail-pc message halted)
  #:mutable #:transparent)

(define (make-machine)
  (machine (make-vector mem-size 0) '() '() 0 '() 0 #f #f "" #f))

(define (fail! m reason pc msg)
  (set-machine-failed! m reason)
  (set-machine-fail-pc! m pc)
  (set-machine-message! m msg)
  #f)

(define (outcome m)
  (if (machine-failed m)
      (hash 'ok #f
            'fail (machine-failed m)
            'fail-pc (machine-fail-pc m)
            'message (machine-message m)
            'steps (machine-steps m)
            'output (reverse (machine-output m))
            'stack (machine-stack m))
      (hash 'ok #t
            'fail 'None
            'steps (machine-steps m)
            'output (reverse (machine-output m))
            'stack (machine-stack m))))

(define (op-name instr) (car instr))
(define (op-arg instr) (if (>= (length instr) 2) (cadr instr) 0))

(define (disassemble code)
  (string-join
   (for/list ([instr (in-list code)] [i (in-naturals)])
     (format "~a: ~a" i
             (if (member (op-name instr) '(LIT LOD STO JMP JZ CALL))
                 (format "~a ~a" (op-name instr) (op-arg instr))
                 (format "~a" (op-name instr)))))
   "\n"))

(define (run-code code [max-steps default-max-steps])
  (let ([m (make-machine)]
        [vec (list->vector code)]
        [n (length code)])
    (define cur 0)
    (define (try-pop)
      (if (null? (machine-stack m))
          (begin (fail! m 'StackUnderflow cur "stack fault: StackUnderflow") #f)
          (let ([v (car (machine-stack m))])
            (set-machine-stack! m (cdr (machine-stack m)))
            v)))
    (define (try-push v)
      (if (>= (length (machine-stack m)) stack-max)
          (begin (fail! m 'StackOverflow cur "stack fault: StackOverflow") #f)
          (begin (set-machine-stack! m (cons v (machine-stack m))) #t)))
    (define (binary-checked f)
      (let ([b (try-pop)])
        (and b
             (let ([a (try-pop)])
               (and a
                    (let ([r (f a b)])
                      (if (ok? r)
                          (try-push (ok-value r))
                          (begin
                            (fail! m (fail-reason r) cur "arithmetic failure")
                            #f))))))))
    (define (binary-compare pred)
      (let ([b (try-pop)])
        (and b
             (let ([a (try-pop)])
               (and a (try-push (if (pred a b) 1 0)))))))
    (define (addr-ok? a)
      (and (exact-integer? a) (<= 0 a (- mem-size 1))))
    (define (step! instr)
      (set! cur (machine-pc m))
      ;; Default: fall through to the next instruction.
      (set-machine-pc! m (+ cur 1))
      (case (op-name instr)
        [(LIT) (try-push (op-arg instr))]
        [(LOD)
         (let ([a (op-arg instr)])
           (if (not (addr-ok? a))
               (fail! m 'BadAddress cur "LOD address out of memory")
               (try-push (vector-ref (machine-mem m) a))))]
        [(STO)
         (let ([a (op-arg instr)])
           (if (not (addr-ok? a))
               (fail! m 'BadAddress cur "STO address out of memory")
               (let ([v (try-pop)])
                 (and v (begin (vector-set! (machine-mem m) a v) #t)))))]
        [(ADD) (binary-checked checked-add)]
        [(SUB) (binary-checked checked-sub)]
        [(MUL) (binary-checked checked-mul)]
        [(DIV) (binary-checked checked-div)]
        [(MOD) (binary-checked checked-mod)]
        [(NEG)
         (let ([a (try-pop)])
           (and a
                (let ([r (checked-neg a)])
                  (if (ok? r)
                      (try-push (ok-value r))
                      (begin (fail! m (fail-reason r) cur "arithmetic failure")
                             #f)))))]
        [(EQ) (binary-compare =)]
        [(NE) (binary-compare (lambda (a b) (not (= a b))))]
        [(LT) (binary-compare <)]
        [(LE) (binary-compare <=)]
        [(GT) (binary-compare >)]
        [(GE) (binary-compare >=)]
        [(JMP)
         (let ([t (op-arg instr)])
           (if (or (< t 0) (>= t n))
               (fail! m 'BadJump cur "JMP target outside code")
               (begin (set-machine-pc! m t) #t)))]
        [(JZ)
         (let ([v (try-pop)])
           (and v
                (if (= v 0)
                    (let ([t (op-arg instr)])
                      (if (or (< t 0) (>= t n))
                          (fail! m 'BadJump cur "JZ target outside code")
                          (begin (set-machine-pc! m t) #t)))
                    #t)))]
        [(CALL)
         (let ([t (op-arg instr)])
           (cond
             [(or (< t 0) (>= t n))
              (fail! m 'BadJump cur "CALL target outside code")]
             [(>= (length (machine-calls m)) call-max)
              (fail! m 'CallUnderflow cur "call stack overflow")]
             [else
              (set-machine-calls! m (cons (+ cur 1) (machine-calls m)))
              (set-machine-pc! m t)
              #t]))]
        [(RET)
         (if (null? (machine-calls m))
             (fail! m 'CallUnderflow cur "RET with empty call stack")
             (let ([ret (car (machine-calls m))])
               (set-machine-calls! m (cdr (machine-calls m)))
               (set-machine-pc! m ret)
               #t))]
        [(HALT)
         (set-machine-halted! m #t)
         #f]
        [(PRINT)
         (let ([v (try-pop)])
           (and v
                (begin
                  (set-machine-output! m (cons v (machine-output m)))
                  #t)))]
        [(DUP)
         (if (null? (machine-stack m))
             (fail! m 'StackUnderflow cur "stack fault: StackUnderflow")
             (try-push (car (machine-stack m))))]
        [(DROP)
         (let ([v (try-pop)]) (and v #t))]
        [(SWAP)
         (let ([b (try-pop)])
           (and b
                (let ([a (try-pop)])
                  (and a (try-push b) (try-push a)))))]
        [(ALOAD)
         (let ([idx (try-pop)])
           (and idx
                (let ([base (try-pop)])
                  (and base
                       (cond
                         [(not (addr-ok? base))
                          (fail! m 'BadAddress cur "ALOAD base out of memory")]
                         [else
                          (let ([len (vector-ref (machine-mem m) base)])
                            (cond
                              [(or (< idx 0) (>= idx len))
                               (fail! m 'BadAddress cur "ALOAD index out of bounds")]
                              [(>= idx (- mem-size base 1))
                               (fail! m 'BadAddress cur "ALOAD cell outside memory")]
                              [else
                               (try-push (vector-ref (machine-mem m)
                                                     (+ base 1 idx)))]))]))))))]
        [(ASTORE)
         (let ([v (try-pop)])
           (and v
                (let ([idx (try-pop)])
                  (and idx
                       (let ([base (try-pop)])
                         (and base
                              (cond
                                [(not (addr-ok? base))
                                 (fail! m 'BadAddress cur "ASTORE base out of memory")]
                                [else
                                 (let ([len (vector-ref (machine-mem m) base)])
                                   (cond
                                     [(or (< idx 0) (>= idx len))
                                      (fail! m 'BadAddress cur "ASTORE index out of bounds")]
                                     [(>= idx (- mem-size base 1))
                                      (fail! m 'BadAddress cur "ASTORE cell outside memory")]
                                     [else
                                      (vector-set! (machine-mem m) (+ base 1 idx) v)
                                      #t]))]))))))))]
        [(ALEN)
         (let ([base (try-pop)])
           (and base
                (if (not (addr-ok? base))
                    (fail! m 'BadAddress cur "ALEN base out of memory")
                    (try-push (vector-ref (machine-mem m) base)))))]
        [else
         (fail! m 'BadJump cur (format "unknown instruction ~a" (op-name instr)))]))
    (let loop ()
      (cond
        [(machine-halted m) (outcome m)]
        [(machine-failed m) (outcome m)]
        [(>= (machine-steps m) max-steps)
         (fail! m 'StepLimit (machine-pc m) "step limit reached")
         (outcome m)]
        [(or (< (machine-pc m) 0) (>= (machine-pc m) n))
         (fail! m 'BadJump (machine-pc m) "pc ran off the end of code")
         (outcome m)]
        [else
         (let ([instr (vector-ref vec (machine-pc m))])
           (set-machine-steps! m (+ (machine-steps m) 1))
           (if (step! instr)
               (loop)
               (outcome m)))]))))
