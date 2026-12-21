(defmodule pass-if-all-tests-pass-tests
  (behaviour ltest-unit)
  (export all))

(include-lib "ltest/include/ltest-macros.lfe")

(deftest returns-true
  (is (pass-if-all-tests-pass:identity 'true)))

(deftest returns-false
  (is-not (pass-if-all-tests-pass:identity 'false)))
