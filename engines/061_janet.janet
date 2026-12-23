# 100Calc cell 61 -- Janet (1.3x)
# Run: janet 061_janet.janet
# Reads one line "<number> <op> <number>" from stdin and prints the result
# or ERR.  num-peg accepts exactly the contract's decimal literals (optional
# sign, digits, optional single dot, no exponent/hex/inf/nan).  parse-num
# normalises ".5", "5." and "-.5" before scan-number, finite? rejects NaN
# and infinities (x - x is 0 only for finite numbers), and string renders
# the double with Janet's round-trip formatting.

(def num-peg
  (peg/compile
    '(* (opt (set "+-"))
        (choice (some (range "09"))
                (* (some (range "09")) "." (any (range "09")))
                (* "." (some (range "09"))))
        -1)))
(defn parse-num [s]
  (var t s)
  (when (string/has-prefix? "+" t) (set t (string/slice t 1)))
  (cond
    (string/has-prefix? "." t) (set t (string "0" t))
    (string/has-prefix? "-." t) (set t (string "-0" (string/slice t 1))))
  (when (string/has-suffix? "." t) (set t (string t "0")))
  (scan-number t))
(defn finite? [x]
  (and (number? x) (= (- x x) 0)))
(defn apply-op [a op b]
  (cond
    (= op "+") (+ a b)
    (= op "-") (- a b)
    (= op "*") (* a b)
    (= op "/") (if (= b 0) nil (/ a b))
    (= op "^") (math/pow a b)
    nil))
(defn calc [line]
  (let [toks (filter (fn [s] (not= s "")) (string/split " " (string/trim line)))]
    (if (not= (length toks) 3)
      "ERR"
      (let [sa (toks 0) op (toks 1) sb (toks 2)]
        (if (or (not (num-peg sa)) (not (num-peg sb)) (not= (length op) 1))
          "ERR"
          (let [a (parse-num sa) b (parse-num sb)]
            (if (or (not (finite? a)) (not (finite? b)))
              "ERR"
              (let [r (apply-op a op b)]
                (if (finite? r)
                  (string r)
                  "ERR")))))))))
(print (calc (or (file/read-line stdin) "")))
