(defmodule misc-output-capped
  (export (print 0)))

(defun print ()
  (io:put_chars (lists:duplicate 501 1)))
