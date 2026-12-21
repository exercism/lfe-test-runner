(defmodule error-if-all-tests-error
  (export (run 1)))

(defun run (reason)
  (erlang:error reason))
