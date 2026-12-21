(defmodule error-if-empty-solution-tests
  (behaviour ltest-unit)
  (export all))

(include-lib "ltest/include/ltest-macros.lfe")

(deftest calls-function
  (is (error-if-empty-solution:identity 'true)))
