(defparameter *segment-background-sgr*
  (flet ((rgb (r g b) (format nil "~C[48;2;~D;~D;~Dm" #\Escape r g b)))
    (list (cons :user         (rgb #x17 #x1e #x1e))
          (cons :tool-pending (rgb #x20 #x1e #x1d))
          (cons :tool-success (rgb #x1a #x1b #x19))
          (cons :tool-error   (rgb #x34 #x1e #x1c))
          (cons :diff-add     (rgb #x20 #x2d #x07))
          (cons :diff-remove  (rgb #x52 #x26 #x38)))))

(defvar *segment-bg-width* nil)
(defvar *segment-bg-record* nil)

(defun segment-bg--diff-line-fill (ordered-spans default-fill)
  (let ((first (find-if (lambda (s)
                          (some (lambda (c) (char/= c #\Space))
                                (terminal-span-text s)))
                        ordered-spans)))
    (or (when first
          (let ((style (terminal-span-style first))
                (text  (terminal-span-text first)))
            (when (and (plusp (length text)) (search " │ " text))
              (cond ((and (eq style :success) (char= (char text 0) #\+))
                     (cdr (assoc :diff-add *segment-background-sgr*)))
                    ((and (eq style :failure) (char= (char text 0) #\-))
                     (cdr (assoc :diff-remove *segment-background-sgr*)))))))
        default-fill)))

(defun segment-bg--pad-spans (spans width default-fill)
  (let ((result nil)
        (fills nil)
        (line nil))
    (flet ((flush (newline-p)
             (let* ((ordered (nreverse line))
                    (pad (- width (termdown:spans-width ordered))))
               (push (segment-bg--diff-line-fill ordered default-fill) fills)
               (dolist (s ordered) (push s result))
               (when (plusp pad)
                 (push (terminal-span :plain (make-string pad :initial-element #\Space)) result))
               (when newline-p
                 (push (terminal-span :plain (string #\Newline)) result))
               (setf line nil))))
      (dolist (span spans)
        (let* ((style (terminal-span-style span))
               (text  (terminal-span-text span))
               (len   (length text)))
          (loop with start = 0
                for pos = (position #\Newline text :start start)
                do (when (< start (or pos len))
                     (push (terminal-span style (subseq text start (or pos len))) line))
                   (if pos
                       (progn (flush t) (setf start (1+ pos)))
                       (return)))))
      (when line (flush nil)))
    (values (nreverse result) (nreverse fills))))

(defun segment-bg--paint-display (display fills default-fill)
  (let ((reset *terminal-style-reset*)
        (rlen (length *terminal-style-reset*))
        (remaining fills))
    (with-output-to-string (out)
      (loop with start = 0
            with len = (length display)
            for nl = (position #\Newline display :start start)
            for end = (or nl len)
            do (when (< start end)
                 (let ((fill (or (pop remaining) default-fill)))
                   (write-string fill out)
                   (loop with pos = start
                         for rpos = (search reset display :start2 pos :end2 end)
                         do (write-string display out :start pos :end (or rpos end))
                            (if rpos
                                (progn
                                  (write-string reset out)
                                  (write-string fill out)
                                  (setf pos (+ rpos rlen)))
                                (return)))
                   (write-string reset out)))
               (when nl (write-char #\Newline out))
               (if nl (setf start (1+ nl)) (return))))))

(defun segment-bg--fill (record entry)
  (cdr (assoc (case (getf record :kind)
                ((:call :result)
                 (case (getf record :state)
                   (:success :tool-success)
                   (:failure :tool-error)
                   (otherwise :tool-pending)))
                (otherwise
                 (when (and (listp entry)
                            (loop for span in entry
                                  for i below 6
                                  thereis (eq (terminal-span-style span) :user)))
                   :user)))
              *segment-background-sgr*)))

(defvar *segment-bg-orig-finalized-content* (fdefinition 'terminal-ui--finalized-content))
(defvar *segment-bg-orig-record-content* (fdefinition 'terminal-ui-fullscreen--record-content))

(handler-bind ((style-warning #'muffle-warning))
  (setf (fdefinition 'terminal-ui-fullscreen--record-content)
        (lambda (ui record width &rest args)
          (let ((*segment-bg-width* width)
                (*segment-bg-record* record))
            (apply *segment-bg-orig-record-content* ui record width args))))

  (setf (fdefinition 'terminal-ui--finalized-content)
        (lambda (ui entry &key group)
          (let ((fill (and *segment-bg-width*
                           (terminal-styled-p (terminal-ui-terminal ui))
                           (segment-bg--fill *segment-bg-record* entry))))
            (if fill
                (multiple-value-bind (padded fills)
                    (segment-bg--pad-spans
                     (if (stringp entry) (list (terminal-span :plain entry)) entry)
                     *segment-bg-width*
                     fill)
                  (multiple-value-bind (text display regions)
                      (funcall *segment-bg-orig-finalized-content* ui padded :group group)
                    (values text (segment-bg--paint-display display fills fill) regions)))
                (funcall *segment-bg-orig-finalized-content* ui entry :group group))))))
