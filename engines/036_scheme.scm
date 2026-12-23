;;; Kind 1 arithmetic engine for Guile: reads "a op b", prints the result or ERR.
(use-modules (srfi srfi-1))
(use-modules (ice-9 rdelim))

(define (finite? x) (and (real? x) (= x x) (< (abs x) +inf.0)))

(define (parse-number text)
  (define n (string-length text))
  (define sign (if (and (> n 0) (char=? (string-ref text 0) #\-)) "-" ""))
  (define body (substring text (if (and (> n 0) (memv (string-ref text 0) '(#\+ #\-))) 1 0) n))
  (define chars (string->list body))
  (define dots (count (lambda (c) (char=? c #\.)) chars))
  (define digits (count (lambda (c) (char<=? #\0 c #\9)) chars))
  (if (and (> digits 0) (<= dots 1) (= (+ dots digits) (length chars)))
      (let* ((clean (string-append sign
                                   (if (char=? (string-ref body 0) #\.) "0" "")
                                   body (if (char=? (string-ref body (1- (string-length body))) #\.) "0" "")))
             (value (string->number (string-append "#i" clean))))
        (and value (finite? value) value))
      #f))

(define (apply-op a op b)
  (cond
    ((string=? op "+") (+ a b))
    ((string=? op "-") (- a b))
    ((string=? op "*") (* a b))
    ((string=? op "/") (and (not (= b 0)) (/ a b)))
    ((string=? op "^") (and (or (>= a 0) (= b (floor b))) (expt a b)))
    (else #f)))

(define (calc sa op sb)
  (let ((a (parse-number sa)) (b (parse-number sb)))
    (and a b
         (let ((result (apply-op a op b)))
           (and result (finite? result) result)))))

(let* ((line (read-line)) (tokens (if (eof-object? line) '() (string-tokenize line))))
  (catch #t
    (lambda ()
      (let ((result (and (= (length tokens) 3)
                         (calc (car tokens) (cadr tokens) (caddr tokens)))))
        (if result
            (begin (display result) (newline))
            (begin (display "ERR") (newline)))))
    (lambda args
      (display "ERR") (newline))))
