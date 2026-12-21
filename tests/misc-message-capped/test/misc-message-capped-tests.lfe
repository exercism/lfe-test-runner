(defmodule misc-message-capped-tests
  (behaviour ltest-unit)
  (export all))

(include-lib "ltest/include/ltest-macros.lfe")

(deftest raises-long-error
  (misc-message-capped:long-error))
