(defmodule fail-if-a-test-errors-tests
  (behaviour ltest-unit)
  (export all))

(include-lib "ltest/include/ltest-macros.lfe")

(deftest test-passes
  (is (fail-if-a-test-errors:identity 'true)))

(deftest test-errors
  (is (fail-if-a-test-errors:error 'true)))
