(defmodule misc-tests-unskipped-tests
  (behaviour ltest-unit)
  (export all))

(include-lib "ltest/include/ltest-macros.lfe")

(deftest ordinary-pass
  (is (misc-tests-unskipped:identity 'true)))

(deftestskip skipped-failure
  (is (misc-tests-unskipped:identity 'false)))
