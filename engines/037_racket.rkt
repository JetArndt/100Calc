#lang racket
;;; Kind 1 arithmetic engine: reads "a op b", prints the numeric result or ERR.
(require racket/string)

(define (finite? x) (and (real? x) (= x x) (< (abs x) +inf.0)))

(define (parse-number s)
  (define n (string-length s))
  (define signed (and (> n 0) (memv (string-ref s 0) '(#\+ #\-))))
  (define body (substring s (if signed 1 0) n))
  (define chars (string->list body))
  (define dots (for/sum ([c (in-list chars)]) (if (char=? c #\.) 1 0)))
  (define digits (for/sum ([c (in-list chars)]) (if (char<=? #\0 c #\9) 1 0)))
  (and (> digits 0)
       (<= dots 1)
       (= (+ dots digits) (length chars))
       (let* ([left (if (char=? (string-ref body 0) #\.) "0" "")]
              [right (if (char=? (string-ref body (1- (string-length body))) #\.) "0" "")]
              [sign (if (and signed (char=? (string-ref s 0) #\-)) "-" "")]
              [clean (string-append sign left body right)]
              [value (exact->inexact (string->number clean))])
         (and (real? value) (finite? value) value))))

(define (apply-op a op b)
  (cond
    [(string=? op "+") (+ a b)]
    [(string=? op "-") (- a b)]
    [(string=? op "*") (* a b)]
    [(string=? op "/") (and (not (= b 0)) (/ a b))]
    [(string=? op "^") (and (or (>= a 0) (= b (floor b))) (or (not (= a 0)) (>= b 0)) (expt a b))]
    [else #f]))

(define (calc sa op sb)
  (let ([a (parse-number sa)] [b (parse-number sb)])
    (and a b
         (let ([r (apply-op a op b)])
           (and r (finite? r) r)))))

(define line (read-line))
(define tokens (if (eof-object? line) '() (string-split line)))
(if (= (length tokens) 3)
    (let ([r (calc (first tokens) (second tokens) (third tokens))])
      (if r
          (displayln r)
          (displayln "ERR")))
    (displayln "ERR"))
