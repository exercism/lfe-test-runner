(defmodule misc-task-id-order-not-kept-tests
  (behaviour ltest-unit)
  (export all)
  (task-ids (c-first-test 1)
            (b-third-test 1)
            (a-second-test 2)))

(include-lib "ltest/include/ltest-macros.lfe")

(deftest c-first-test
  (is-equal 1 (misc-task-id-order-not-kept:identity 1)))

(deftest a-second-test
  (is-equal 2 (misc-task-id-order-not-kept:identity 2)))

(deftest b-third-test
  (is-equal 3 (misc-task-id-order-not-kept:identity 3)))