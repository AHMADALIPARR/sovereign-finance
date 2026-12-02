;; morphology.scm -- Phase 11c: image morphology for proof-carrying embeddings.
;; Bilinear resize (align-corners) and luminance thresholding: the operations
;; that turn a screenshot's luminance into the Z matrices. The resize is
;; verified against a hand-computed 2x2 -> 4x4 grid; the threshold is the
;; same b = Z > threshold that feeds the Boolean co-occurrence product.
;; Run: guile --no-auto-compile -s morphology.scm  (exit 0 iff all pass)
;; AGPL-3.0-only.

(define failures 0)
(define checks 0)
(define (check label ok)
  (set! checks (+ checks 1))
  (unless ok
    (set! failures (+ failures 1))
    (display "  FAIL ") (display label) (newline)))

(define (close? a b) (<= (abs (- a b)) 1e-12))

;; ---------- grids: vector of vectors of inexact reals ----------
(define (make-grid h w x)
  (let ((g (make-vector h)))
    (do ((i 0 (+ i 1))) ((= i h))
      (vector-set! g i (make-vector w x)))
    g))

(define (grid-ref g i j) (vector-ref (vector-ref g i) j))
(define (grid-set! g i j x) (vector-set! (vector-ref g i) j x))
(define (grid-rows g) (vector-length g))
(define (grid-cols g)
  (if (= (vector-length g) 0) 0 (vector-length (vector-ref g 0))))

(define (list->grid ll)
  (let* ((h (length ll)) (w (length (car ll))) (g (make-grid h w 0.0)))
    (do ((i 0 (+ i 1)) (rows ll (cdr rows))) ((= i h))
      (do ((j 0 (+ j 1)) (row (car rows) (cdr row))) ((= j w))
        (grid-set! g i j (car row))))
    g))

;; ---------- bilinear resize, align-corners ----------
;; Output (i,j) samples the source at y = i*(h-1)/(h'-1), x = j*(w-1)/(w'-1),
;; bilinearly interpolated. Corners of the output equal corners of the input.
(define (bilinear-resize g h2 w2)
  (let* ((h1 (grid-rows g)) (w1 (grid-cols g))
         (out (make-grid h2 w2 0.0)))
    (do ((i 0 (+ i 1))) ((= i h2))
      (let* ((y (if (= h2 1) 0.0 (* (/ i (- h2 1)) (- h1 1))))
             (y0 (inexact->exact (floor y)))
             (y1 (min (+ y0 1) (- h1 1)))
             (dy (- y y0)))
        (do ((j 0 (+ j 1))) ((= j w2))
          (let* ((x (if (= w2 1) 0.0 (* (/ j (- w2 1)) (- w1 1))))
                 (x0 (inexact->exact (floor x)))
                 (x1 (min (+ x0 1) (- w1 1)))
                 (dx (- x x0))
                 (v00 (grid-ref g y0 x0)) (v01 (grid-ref g y0 x1))
                 (v10 (grid-ref g y1 x0)) (v11 (grid-ref g y1 x1)))
            (grid-set! out i j
              (+ (* (- 1.0 dy) (- 1.0 dx) v00)
                 (* (- 1.0 dy) dx v01)
                 (* dy (- 1.0 dx) v10)
                 (* dy dx v11)))))))
    out))

;; ---------- luminance threshold: b = grid > threshold ----------
(define (threshold-grid g threshold)
  (let* ((h (grid-rows g)) (w (grid-cols g)) (b (make-grid h w 0)))
    (do ((i 0 (+ i 1))) ((= i h))
      (do ((j 0 (+ j 1))) ((= j w))
        (grid-set! b i j (if (> (grid-ref g i j) threshold) 1 0))))
    b))

(define (grid-density b)
  (let ((ones 0) (total 0))
    (do ((i 0 (+ i 1))) ((= i (grid-rows b)))
      (do ((j 0 (+ j 1))) ((= j (grid-cols b)))
        (set! total (+ total 1))
        (when (= (grid-ref b i j) 1) (set! ones (+ ones 1)))))
    (if (= total 0) 0.0 (/ (exact->inexact ones) (exact->inexact total)))))

;; ---------- tests ----------
;; 2x2 [[0,1],[2,3]] -> 4x4, hand-computed (align-corners):
;;   row0: 0, 1/3, 2/3, 1
;;   row1: 2/3, 1, 4/3, 5/3
;;   row2: 4/3, 5/3, 2, 7/3
;;   row3: 2, 7/3, 8/3, 3
(let* ((src (list->grid '((0.0 1.0) (2.0 3.0))))
       (out (bilinear-resize src 4 4))
       (expected (list->grid '((0.0 0.3333333333333333 0.6666666666666666 1.0)
                                (0.6666666666666666 1.0 1.3333333333333333 1.6666666666666667)
                                (1.3333333333333333 1.6666666666666667 2.0 2.3333333333333335)
                                (2.0 2.3333333333333335 2.6666666666666665 3.0)))))
  (do ((i 0 (+ i 1))) ((= i 4))
    (do ((j 0 (+ j 1))) ((= j 4))
      (check (string-append "resize 2x2->4x4 [" (number->string i) ","
                            (number->string j) "]")
             (close? (grid-ref out i j) (grid-ref expected i j))))))

;; corners are preserved exactly
(let* ((src (list->grid '((0.25 0.75) (0.5 0.125))))
       (out (bilinear-resize src 8 8)))
  (check "corner (0,0)" (close? (grid-ref out 0 0) 0.25))
  (check "corner (0,7)" (close? (grid-ref out 0 7) 0.75))
  (check "corner (7,0)" (close? (grid-ref out 7 0) 0.5))
  (check "corner (7,7)" (close? (grid-ref out 7 7) 0.125)))

;; a constant grid resizes to the same constant
(let* ((src (list->grid '((0.5 0.5 0.5) (0.5 0.5 0.5))))
       (out (bilinear-resize src 5 7)))
  (let ((ok #t))
    (do ((i 0 (+ i 1))) ((= i 5))
      (do ((j 0 (+ j 1))) ((= j 7))
        (unless (close? (grid-ref out i j) 0.5) (set! ok #f))))
    (check "constant grid preserved" ok)))

;; threshold + density on a known grid
(let* ((g (list->grid '((0.1 0.6) (0.9 0.3))))
       (b (threshold-grid g 0.5)))
  (check "threshold 0.5"
         (and (= (grid-ref b 0 0) 0) (= (grid-ref b 0 1) 1)
              (= (grid-ref b 1 0) 1) (= (grid-ref b 1 1) 0)))
  (check "density 0.5" (close? (grid-density b) 0.5)))

(display "checks=") (display checks)
(display " failures=") (display failures) (newline)
(when (> failures 0) (exit 1))
(exit 0)
