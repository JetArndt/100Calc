; Kind 1 arithmetic engine: reads "a op b" from stdin, prints the result or ERR.
(require '[clojure.string :as str])

(def number-pattern #"[+-]?(?:\d+\.?\d*|\.\d+)")

(defn finite? [x]
  (and (real? x)
       (not (Double/isNaN x))
       (not (Double/isInfinite x))))

(defn parse-number [text]
  (when (re-matches number-pattern text)
    (try
      (let [value (Double/parseDouble text)]
        (when (finite? value)
          value))
      (catch Exception _
        nil))))

(defn apply-op [a op b]
  (case op
    "+" (+ a b)
    "-" (- a b)
    "*" (* a b)
    "/" (if (zero? b) nil (/ a b))
    "^" (if (or (>= a 0.0) (== b (Math/rint b)))
          (Math/pow a b)
          nil)
    nil))

(defn calc [sa op sb]
  (let [a (parse-number sa)
        b (parse-number sb)]
    (when (and a b)
      (let [r (apply-op a op b)]
        (when (and r (finite? r))
          r)))))

(let [line (or (read-line) "")
      tokens (str/split (str/trim line) #"\s+")]
  (if (= 3 (count tokens))
    (let [[sa op sb] tokens
          r (calc sa op sb)]
      (if r
        (println r)
        (println "ERR")))
    (println "ERR")))
