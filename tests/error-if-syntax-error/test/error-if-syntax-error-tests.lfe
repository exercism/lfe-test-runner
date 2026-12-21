(defmodule error-if-syntax-error-tests
  (behaviour ltest-unit)
  (export all))

(include-lib "ltest/include/ltest-macros.lfe")

(deftest returns-true
  (is (error-if-syntax-error:identity 'true)))
