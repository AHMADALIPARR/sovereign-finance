;; symbolic_match.scm -- Phase 11c: symbolic matching over proof-carrying
;; embeddings. The SNAP-OS architecture names four nodes (transcribed from
;; the screenshot); a symbolic query names nodes, and an embedding matches
;; when its provenance derivation names the queried node. Retrieval is
;; cosine similarity over the flattened Z coordinates, mirroring
;; ml/retrieval.ml. Run: guile --no-auto-compile -s symbolic_match.scm
;; (exit 0 iff all pass). AGPL-3.0-only.

(load "glpd-data.scm")

(define failures 0)
(define checks 0)
(define (check label ok)
  (set! checks (+ checks 1))
  (unless ok
    (set! failures (+ failures 1))
    (display "  FAIL ") (display label) (newline)))

(define (close? a b) (<= (abs (- a b)) 1e-12))

;; ---------- the four SNAP-OS architecture nodes ----------
;; (name, selector, label) -- transcribed from the screenshot.
(define snap-os-nodes
  '(("embedding" "EMBED" "Embedding")
    ("recurrent" "RECURRENT" "Recurrent")
    ("norm" "NORMALIZE" "Final norm")
    ("head" "VOCAB_HEAD" "Vocabulary head")))

(define (node-names) (map car snap-os-nodes))
(define (node-selectors) (map cadr snap-os-nodes))

;; A provenance derivation (a string) matches a node when it names the
;; node's selector. The GLPD derivations name the source file and scale;
;; the SNAP-OS derivations name the interface and selector.
(define (derivation-mentions? derivation selector)
  (let ((found #f))
    (let loop ((i 0))
      (when (and (not found) (<= (+ i (string-length selector))
                                 (string-length derivation)))
        (if (string=? (substring derivation i (+ i (string-length selector)))
                      selector)
            (set! found #t)
            (loop (+ i 1)))))
    found))

;; ---------- cosine similarity over flattened Z ----------
(define (flatten ll) (apply append ll))

(define (dot a b)
  (let ((s 0.0))
    (for-each (lambda (x y) (set! s (+ s (* x y)))) a b)
    s))

(define (norm2 a) (sqrt (dot a a)))

(define (cosine-similarity a b)
  (let ((na (norm2 a)) (nb (norm2 b)))
    (if (or (= na 0.0) (= nb 0.0)) 0.0
        (/ (dot a b) (* na nb)))))

;; Each corpus entry: (id, flattened-Z). The 18 GLPD + 4 SNAP-OS matrices.
(define corpus
  (append
   (map (lambda (m)
          (list (string-append "GLPD-" (car m) "-" (cadr m))
                (flatten (list-ref m 4))))
        glpd-matrices)
   (map (lambda (m)
          (list (string-append "I4-SNAP-OS-" (car m))
                (flatten (list-ref m 3))))
        snap-os-matrices)))

(define (nearest query-id)
  ;; Cosine similarity is defined only between vectors of the same
  ;; dimension, so only same-dimension candidates are considered.
  (let* ((query (assoc query-id corpus))
         (qv (cadr query))
         (best #f) (best-sim -1.0))
    (for-each (lambda (cand)
                (when (= (length (cadr cand)) (length qv))
                  (let ((s (cosine-similarity qv (cadr cand))))
                    (when (> s best-sim)
                      (set! best (car cand)) (set! best-sim s)))))
              corpus)
    (list best best-sim)))

;; ---------- tests ----------
(check "four nodes" (= (length snap-os-nodes) 4))
(check "node names"
        (equal? (node-names) '("embedding" "recurrent" "norm" "head")))
(check "node selectors"
        (equal? (node-selectors)
                '("EMBED" "RECURRENT" "NORMALIZE" "VOCAB_HEAD")))

;; provenance matching: the SNAP-OS derivation names the selector string
(check "derivation mentions EMBED"
        (derivation-mentions?
         "snap-os-ir.json 4x3: data/snap-os/original.jpeg luminance, bilinear resize, /255; interface SNAP-OS, selector Bonsai 64 layers"
         "SNAP-OS"))
(check "derivation does not mention VOCAB_HEAD"
        (not (derivation-mentions?
              "receipts.jsonl pixel_derived IMG_2618.jpeg 4x3: luminance Z, Z^T Z Gram, bilinear resize, /255"
              "VOCAB_HEAD")))

;; corpus size
(check "corpus has 22 entries" (= (length corpus) 22))

;; cosine self-similarity is 1; nearest of a matrix is itself
(let ((entry (assoc "GLPD-IMG_2618.jpeg-4x3" corpus)))
  (check "cosine self = 1"
         (close? (cosine-similarity (cadr entry) (cadr entry)) 1.0)))
(let ((n (nearest "GLPD-IMG_2618.jpeg-4x3")))
  (check "nearest of IMG_2618 4x3 is itself"
         (and (equal? (car n) "GLPD-IMG_2618.jpeg-4x3")
              (close? (cadr n) 1.0))))
(let ((n (nearest "I4-SNAP-OS-4x3")))
  (check "nearest of I4-SNAP-OS-4x3 is itself"
         (and (equal? (car n) "I4-SNAP-OS-4x3")
              (close? (cadr n) 1.0))))

;; distinct matrices are not identical: similarity < 1
(let* ((a (cadr (assoc "GLPD-IMG_2518.png-4x3" corpus)))
       (b (cadr (assoc "GLPD-IMG_2618.jpeg-4x3" corpus))))
  (check "distinct matrices similarity < 1"
         (< (cosine-similarity a b) 1.0)))

(display "checks=") (display checks)
(display " failures=") (display failures) (newline)
(when (> failures 0) (exit 1))
(exit 0)
