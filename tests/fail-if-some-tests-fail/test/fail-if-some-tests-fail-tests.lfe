(defmodule fail-if-some-tests-fail-tests
  (behaviour ltest-unit)
  (export all))

(include-lib "ltest/include/ltest-macros.lfe")

(deftest test-passes
  (is (fail-if-some-tests-fail:identity 'true)))

(deftest test-fails
  (is (fail-if-some-tests-fail:identity 'false)))
