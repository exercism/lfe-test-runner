(defmodule misc-multiple-task-ids-ok-tests
  (behaviour ltest-unit)
  (export all)
  (task-ids (first-test 1)
            (second-test 1)
            (third-test 2)))

(include-lib "ltest/include/ltest-macros.lfe")

(deftest first-test
  (is-equal 1 (misc-multiple-task-ids-ok:identity 1)))

(deftest second-test
  (is-equal 2 (misc-multiple-task-ids-ok:identity 2)))

(deftest third-test
  (is-equal 3 (misc-multiple-task-ids-ok:identity 3)))
