(defmodule fail-if-a-test-errors
  (export (identity 1)
          (error 1)))

(defun identity (value)
  value)

(defun error (value)
  (erlang:error 'my-error))
