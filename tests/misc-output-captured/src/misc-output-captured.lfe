(defmodule misc-output-captured
  (export (print 0)))

(defun print ()
  (io:put_chars "hello"))
