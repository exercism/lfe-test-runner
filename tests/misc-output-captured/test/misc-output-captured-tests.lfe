(defmodule misc-output-captured-tests
  (behaviour ltest-unit)
  (export all))

(include-lib "ltest/include/ltest-macros.lfe")

(deftest prints-output
  (misc-output-captured:print))
