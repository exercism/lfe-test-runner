(defmodule misc-message-capped
  (export (long-error 0)))

(defun long-error ()
  (erlang:error (lists:duplicate 65334 120)))
