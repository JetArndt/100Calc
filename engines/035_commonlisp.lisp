;;; Kind 1 arithmetic engine: reads "a op b" from stdin, prints the result or ERR.

(defun split-words (line)
  (loop with n = (length line) and start = 0 and words = nil
        for i from 0 to n
        when (or (= i n) (member (char line i) '(#\Space #\Tab #\Return #\Newline)))
          do (when (> i start) (push (subseq line start i) words))
             (setf start (1+ i))
        finally (return (nreverse words))))

(defun finite-p (x)
  (and (realp x) (= x x) (<= (abs x) most-positive-double-float)))

(defun parse-number (text)
  (let* ((first (char text 0))
         (sign (if (member first '(#\+ #\-)) (string first) ""))
         (body (subseq text (length sign)))
         (dots (count #\. body))
         (digits (count-if #'digit-char-p body)))
    (when (and (> (length body) 0) (<= dots 1) (> digits 0) (= (+ dots digits) (length body)))
      (let* ((left (if (char= (char body 0) #\.) "0" ""))
             (right (if (char= (char body (1- (length body))) #\.) "0" ""))
             (clean (concatenate 'string (if (string= sign "+") "" sign) left body right)))
        (handler-case
            (let* ((*read-default-float-format* 'double-float)
                   (value (float (read-from-string clean) 1.0d0)))
              (and (finite-p value) value))
          (error () nil))))))

(defun apply-op (a op b)
  (cond ((string= op "+") (+ a b))
        ((string= op "-") (- a b))
        ((string= op "*") (* a b))
        ((string= op "/") (unless (zerop b) (/ a b)))
        ((string= op "^") (if (and (< a 0) (/= b (ftruncate b))) nil (handler-case (expt a b) (error () nil))))
        (t nil)))

(let* ((tokens (split-words (or (read-line *standard-input* nil "") ""))))
  (if (= (length tokens) 3)
      (destructuring-bind (sa op sb) tokens
        (let* ((a (parse-number sa)) (b (parse-number sb))
               (r (and a b (handler-case (apply-op a op b) (error () nil)))))
          (if (and r (finite-p r))
              (format t "~F~%" (float r 1.0d0))
              (format t "ERR~%"))))
      (format t "ERR~%")))
