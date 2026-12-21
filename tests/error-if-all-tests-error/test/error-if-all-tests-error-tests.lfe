(defmodule error-if-all-tests-error-tests
  (behaviour ltest-unit)
  (export all))

(include-lib "ltest/include/ltest-macros.lfe")

(deftest raises-first-error
  (error-if-all-tests-error:run 'first-error))

(deftest raises-second-error
  (error-if-all-tests-error:run 'second-error))
