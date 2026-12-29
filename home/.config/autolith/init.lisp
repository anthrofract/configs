(define-context-contributor omp-global-instructions (request)
  (declare (ignore request))
  (let* ((home (user-homedir-pathname))
         (sections
           (loop for rel in '(".omp/agent/AGENTS.md" ".omp/agent/RULES.md")
                 for path = (merge-pathnames rel home)
                 when (uiop:file-exists-p path)
                   collect (format nil "From ~A:~2%~A"
                                   (namestring path)
                                   (uiop:read-file-string path)))))
    (when sections
      (make-context-contribution
       :identifier "omp-global-instructions"
       :instruction (format nil "~{~A~^~2%~}" sections)
       :priority 1000
       :lifetime :while-relevant
       :class :mandatory
       :deduplication-key "omp-global-instructions"))))
