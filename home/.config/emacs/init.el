;;; -*- lexical-binding: t; -*-

;;; Basics

(setq inhibit-startup-message t)
(setq auto-save-default nil)
;; Emacs builds sh-quoted command lines (diff, grep, compile), which Nushell can't parse.
;; Terminals still use $SHELL.
(setq shell-file-name "/bin/sh")
(recentf-mode 1)
;; Reload unmodified file buffers when their files change on disk, such as from agent edits
(global-auto-revert-mode 1)
(keymap-global-set "M-S" #'save-buffer)

;;; Appearance

;; Osaka Jade follows bamboo.nvim's colors. Swap its Omarchy surfaces for bamboo vulgaris
;; ones and apply the same tweaks as in Neovim.
(require 'omarchy-themes)
(setq osaka-jade-palette-overrides
      '((bg-main "#1d1e1b") (bg-dim "#2f312c") (bg-alt "#383b35") (bg-active "#3a3d37")
        (bg-inactive "#1c1e1b") (border "#5b5e5a") (fringe bg-main)
        (bg-hl-line "#272924") (bg-line-number-active bg-hl-line) (bg-region "#363931")
        (bg-mode-line-active "#2b2d28") (bg-mode-line-inactive "#2b2d28")
        (bg-added "#202d07") (bg-removed "#621e22")
        ;; Modus falls back to bg-active for bright black, which is invisible on bg-main; jj and
        ;; terminals use it for dim text
        (fg-term-black-bright fg-dim) (bg-term-black-bright fg-dim)
        ;; The theme sets only the current search match's background; orange on it is unreadable
        (fg-search-current bg-main)))
(load-theme 'osaka-jade t)

(set-face-attribute 'default nil :font "JetBrains Mono NL" :height 130)
;; Nerd Font icons (devicons etc.) live in the Private Use Areas, which JetBrains Mono lacks
(dolist (range '((#xe000 . #xf8ff) (#xf0000 . #xfffff)))
  (set-fontset-font t range "Symbols Nerd Font Mono"))
(add-to-list 'default-frame-alist '(fullscreen . maximized))

(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)
(blink-cursor-mode -1)
(global-hl-line-mode 1)
(global-display-line-numbers-mode 1)

;; Close to lualine: project-relative path, line:column, no encoding. The project shows as
;; the current perspective's name (see Perspectives below).
(setq doom-modeline-buffer-file-name-style 'relative-to-project
      doom-modeline-buffer-encoding nil)
(column-number-mode 1)
(doom-modeline-mode 1)

;;; Completion

(fido-vertical-mode 1)
(keymap-set minibuffer-local-map "<escape>" #'abort-minibuffers)
;; fido already lists choices in the minibuffer, so don't also pop up *Completions* when a
;; prompt (like agent-shell's session picker) asks for its choices to show right away
(setq completion-eager-display nil)

(setq which-key-idle-delay 0)
(which-key-mode 1)

(require 'consult)
(consult-customize consult-fd :state (consult--file-preview))
;; In-buffer completion (agent-shell's / and @, Eglot) in the minibuffer, so it narrows as you type
(setq completion-in-region-function #'consult-completion-in-region)
;; Show diff-hl gutter markers in file previews
(add-to-list 'consult-preview-allowed-hooks 'global-diff-hl-mode)
(add-to-list 'consult-preview-allowed-hooks 'vc-refresh-state)

;;; Evil

;; These must be set before Evil loads
(setq evil-want-keybinding nil
      evil-want-C-u-scroll t
      evil-want-Y-yank-to-eol t
      evil-undo-system 'undo-redo
      evil-search-module 'evil-search
      evil-split-window-below t
      evil-vsplit-window-right t)
(require 'evil)
(evil-mode 1)
;; Keep SPC free for the leader in modes like Dired and Magit
(setq evil-collection-key-blacklist '("SPC"))
(evil-collection-init)
(global-evil-surround-mode 1)
;; Close transient menus (Magit, Majutsu, Forge) with Escape, like C-g
(with-eval-after-load 'transient
  (keymap-set transient-map "<escape>" #'transient-quit-one))

(evil-define-key 'normal 'global
  "U" #'evil-redo
  "gh" #'evil-beginning-of-line
  "gl" #'evil-end-of-line
  "gs" #'evil-first-non-blank)

;; Native transitions in Neomacs, smooth page scrolling in GNU Emacs
(if (require 'neomacs-effects nil t)
    (setopt neomacs-scroll-transition-enabled t
            neomacs-scroll-transition-duration 0.075
            neomacs-buffer-transition-enabled t
            neomacs-buffer-transition-duration 0.1
            neomacs-cursor-size-transition-enabled t
            neomacs-cursor-size-transition-duration 0.05
            neomacs-cursor-motion-duration 0.03
            neomacs-window-animations-slowdown 0.5)
  (pixel-scroll-precision-mode 1)
  (setq pixel-scroll-precision-interpolate-page t)
  (keymap-global-set "<next>" #'pixel-scroll-interpolate-down)
  (keymap-global-set "<prior>" #'pixel-scroll-interpolate-up)
  (keymap-set evil-motion-state-map "C-f" #'pixel-scroll-interpolate-down)
  (keymap-set evil-motion-state-map "C-b" #'pixel-scroll-interpolate-up))

;; gw jumps to any word in the window via labels, like hop.nvim's HopWord. While labels show,
;; the rest of the text is dimmed so they stand out.
(setq avy-all-windows nil
      avy-background t)
(evil-define-key '(normal visual operator) 'global
  "gw" #'evil-avy-goto-word-0)
;; Dim the text around the labels, and give the labels the theme's muted selection background
(with-eval-after-load 'avy
  (set-face-attribute 'avy-background-face nil
                      :foreground 'unspecified :background 'unspecified :inherit 'shadow)
  (dolist (face '(avy-lead-face avy-lead-face-0 avy-lead-face-1 avy-lead-face-2))
    (set-face-attribute face nil :background 'unspecified :inherit 'region)))

;; Tree-sitter text objects (af/if, aa/ia) and motions (]f/[f and so on)
(require 'evil-textobj-tree-sitter)
(define-key evil-outer-text-objects-map "f" (evil-textobj-tree-sitter-get-textobj "function.outer"))
(define-key evil-inner-text-objects-map "f" (evil-textobj-tree-sitter-get-textobj "function.inner"))
(define-key evil-outer-text-objects-map "a" (evil-textobj-tree-sitter-get-textobj "parameter.outer"))
(define-key evil-inner-text-objects-map "a" (evil-textobj-tree-sitter-get-textobj "parameter.inner"))
(dolist (motion '(("f" . "function.outer")
                  ("a" . "parameter.outer")
                  ("c" . "comment.outer")
                  ("t" . "class.outer")))
  (let ((group (cdr motion)))
    (evil-define-key 'normal 'global
      (kbd (concat "]" (car motion)))
      (lambda () (interactive) (evil-textobj-tree-sitter-goto-textobj group))
      (kbd (concat "[" (car motion)))
      (lambda () (interactive) (evil-textobj-tree-sitter-goto-textobj group t)))))

;;; Clipboard

;; Keep the kill ring separate from the system clipboard; use the "+ register, SPC y/p/P or
;; s-c/s-v for it
(setq select-enable-clipboard nil)

(evil-define-operator my/yank-to-clipboard (beg end type)
  "Yank the text to the system clipboard."
  :move-point nil
  :repeat nil
  (evil-yank beg end type ?+))

(defun my/paste-clipboard-after (count)
  "Paste the system clipboard after point, COUNT times."
  (interactive "p")
  (evil-paste-after count ?+))

(defun my/paste-clipboard-before (count)
  "Paste the system clipboard before point, COUNT times."
  (interactive "p")
  (evil-paste-before count ?+))

(defun my/copy-to-clipboard ()
  "Copy the visual selection or active region to the system clipboard."
  (interactive)
  (cond ((evil-visual-state-p)
         (evil-yank evil-visual-beginning evil-visual-end (evil-visual-type) ?+)
         (evil-exit-visual-state))
        ((use-region-p)
         (evil-set-register ?+ (buffer-substring-no-properties (region-beginning) (region-end)))
         (deactivate-mark))))

(defun my/paste-from-clipboard ()
  "Paste the system clipboard at point, replacing the visual selection if any.
In a terminal, send it to the terminal instead."
  (interactive)
  (cond ((derived-mode-p 'ghostel-mode)
         (ghostel-paste-string (evil-get-register ?+)))
        ((memq evil-state '(normal visual))
         (evil-paste-before 1 ?+))
        (t
         (insert-for-yank (evil-get-register ?+)))))

(keymap-global-set "s-c" #'my/copy-to-clipboard)
(keymap-global-set "s-v" #'my/paste-from-clipboard)

;;; Perspectives

;; Each project gets a perspective: its own window layout and buffer list, like a tmux
;; session. project.el still finds the root that project commands (SPC f, SPC /, ...) use.
;; Perspective's own commands are on SPC j, so it needs no prefix key.
(setq persp-suppress-no-prefix-key-warning t)
;; Show only the current perspective in the mode line, not the list of all of them
(setq persp-modestring-short t)
(persp-mode 1)

(defun my/persp-project-name (root)
  "Name the perspective for ROOT after its directory.
A jj workspace of a repo with several workspaces, like ~/work/hashi/default, also gets the
parent's name: hashi/default."
  (let* ((dir (directory-file-name (expand-file-name root)))
         (name (file-name-nondirectory dir))
         (default-directory root))
    (if (and (file-directory-p ".jj")
             (cdr (ignore-errors (process-lines "jj" "workspace" "list" "-T" "name ++ \"\\n\""))))
        (concat (file-name-nondirectory (directory-file-name (file-name-directory dir))) "/" name)
      name)))

(defun my/persp-project (root)
  "Switch to the perspective for the project at ROOT.
A new one starts with the Majutsu log, or Dired outside jj repos, and its scratch buffer
in ROOT."
  (interactive (list (project-prompt-project-dir)))
  (let* ((root (file-name-as-directory (expand-file-name root)))
         (name (my/persp-project-name root))
         (new (not (member name (persp-names)))))
    (persp-switch name)
    (when new
      (with-current-buffer (persp-get-scratch-buffer name)
        (setq default-directory root))
      (let ((default-directory root))
        (if (file-directory-p ".jj")
            ;; Majutsu shows its log beside the current window; take the whole frame
            (progn (majutsu-log) (delete-other-windows))
          (dired root))))
    (when-let* ((project (project-current nil root)))
      (project-remember-project project))))

(defun my/persp-buffer ()
  "Pick a buffer from the current perspective."
  (interactive)
  (consult-buffer '(persp-consult-source)))

;;; Leader

(defun my/comment ()
  "Comment or uncomment the visual selection or the current line."
  (interactive)
  (if (evil-visual-state-p)
      (progn
        (comment-or-uncomment-region evil-visual-beginning evil-visual-end)
        (evil-exit-visual-state))
    (comment-or-uncomment-region (line-beginning-position) (line-end-position))))

(defun my/copy-location ()
  "Copy the file path and selected line range to the system clipboard."
  (interactive)
  (let* ((visual (evil-visual-state-p))
         (start (line-number-at-pos (if visual evil-visual-beginning (point))))
         (end (line-number-at-pos (if visual (1- evil-visual-end) (point)))))
    (evil-set-register ?+ (format "@%s L%d-L%d" (or buffer-file-name (buffer-name)) start end))
    (when visual
      (evil-exit-visual-state))))

(defun my/select-all ()
  "Select the whole buffer linewise."
  (interactive)
  (evil-visual-select (point-min) (point-max) 'line))

(defun my/new-buffer ()
  "Switch to a new empty buffer."
  (interactive)
  (switch-to-buffer (generate-new-buffer "untitled")))

(defun my/changed-files ()
  "Pick a changed file in the current project, with preview."
  (interactive)
  (let* ((default-directory (project-root (project-current t)))
         (files (seq-filter #'file-exists-p
                            (append (process-lines "git" "diff" "--name-only" "HEAD")
                                    (process-lines "git" "ls-files" "--others" "--exclude-standard")))))
    (find-file (consult--read files
                              :prompt "Changed file: "
                              :category 'file
                              :require-match t
                              :state (consult--file-preview)))))

(evil-set-leader '(normal visual) (kbd "SPC"))

(evil-define-key 'normal 'global
  (kbd "<leader>/") #'consult-ripgrep
  (kbd "<leader>aa") #'agent-shell
  (kbd "<leader>A") #'eglot-code-actions
  (kbd "<leader>bb") #'my/persp-buffer
  (kbd "<leader>bB") #'consult-buffer
  (kbd "<leader>bl") #'evil-switch-to-windows-last-buffer
  (kbd "<leader>bn") #'next-buffer
  (kbd "<leader>bp") #'previous-buffer
  (kbd "<leader>bq") #'kill-current-buffer
  (kbd "<leader>br") #'revert-buffer-quick
  (kbd "<leader>bx") #'my/new-buffer
  (kbd "<leader>d") #'consult-flymake
  (kbd "<leader>D") (lambda () (interactive) (consult-flymake t))
  (kbd "<leader>e") #'project-dired
  (kbd "<leader>E") #'dired-jump
  (kbd "<leader>f") #'consult-fd
  (kbd "<leader>gb") #'magit-blame-addition
  (kbd "<leader>gd") #'magit-diff-working-tree
  (kbd "<leader>gf") #'my/changed-files
  (kbd "<leader>gg") #'majutsu-log
  (kbd "<leader>ja") #'persp-add-buffer
  (kbd "<leader>jj") #'my/persp-project
  (kbd "<leader>jl") #'persp-switch-last
  (kbd "<leader>jn") #'persp-next
  (kbd "<leader>jp") #'persp-prev
  (kbd "<leader>jq") #'persp-kill
  (kbd "<leader>jr") #'persp-rename
  (kbd "<leader>js") #'persp-switch
  (kbd "<leader>jx") #'persp-remove-buffer
  (kbd "<leader>k") #'eldoc
  (kbd "<leader>m") #'consult-recent-file
  (kbd "<leader>r") #'eglot-rename
  (kbd "<leader>s") #'consult-imenu
  (kbd "<leader>t") #'ghostel-project
  (kbd "<leader>S") #'xref-find-apropos
  (kbd "<leader>v") #'my/select-all
  (kbd "<leader>wh") #'evil-window-left
  (kbd "<leader>wj") #'evil-window-down
  (kbd "<leader>wk") #'evil-window-up
  (kbd "<leader>wl") #'evil-window-right
  (kbd "<leader>w <left>") #'evil-window-left
  (kbd "<leader>w <down>") #'evil-window-down
  (kbd "<leader>w <up>") #'evil-window-up
  (kbd "<leader>w <right>") #'evil-window-right
  (kbd "<leader>wH") #'windmove-swap-states-left
  (kbd "<leader>wJ") #'windmove-swap-states-down
  (kbd "<leader>wK") #'windmove-swap-states-up
  (kbd "<leader>wL") #'windmove-swap-states-right
  (kbd "<leader>wns") (lambda () (interactive) (evil-window-split) (my/new-buffer))
  (kbd "<leader>wnv") (lambda () (interactive) (evil-window-vsplit) (my/new-buffer))
  (kbd "<leader>wo") #'delete-other-windows
  (kbd "<leader>wq") #'evil-window-delete
  (kbd "<leader>wr") #'toggle-truncate-lines
  (kbd "<leader>ws") #'evil-window-split
  (kbd "<leader>wt") #'window-layout-transpose
  (kbd "<leader>wv") #'evil-window-vsplit
  (kbd "<leader>ww") #'evil-window-next)

(evil-define-key '(normal visual) 'global
  (kbd "<leader>c") #'my/comment
  (kbd "<leader>l") #'my/copy-location
  (kbd "<leader>p") #'my/paste-clipboard-after
  (kbd "<leader>P") #'my/paste-clipboard-before
  (kbd "<leader>y") #'my/yank-to-clipboard)

(which-key-add-key-based-replacements
  "SPC a" "Agent"
  "SPC b" "Buffer"
  "SPC g" "Vcs"
  "SPC j" "Perspective"
  "SPC w" "Window"
  "SPC w n" "New split scratch buffer")

;;; Terminal

(add-hook 'ghostel-mode-hook #'evil-ghostel-mode)

;;; Version control

;; Gutter markers for changed lines, updated as you type
(global-diff-hl-mode 1)
(diff-hl-flydiff-mode 1)
;; Draw markers as thin solid bars. The theme's face backgrounds would otherwise fill the
;; whole fringe width, whatever the bitmap.
(define-fringe-bitmap 'my/diff-hl-bar [7] nil 3 '(center t))
(setq diff-hl-fringe-bmp-function (lambda (_type _pos) 'my/diff-hl-bar))
(dolist (face '(diff-hl-insert diff-hl-change diff-hl-delete))
  (set-face-attribute face nil :background 'unspecified))
(evil-define-key 'normal 'global
  "]g" #'diff-hl-next-hunk
  "[g" #'diff-hl-previous-hunk)

;; evil-collection replaces Forge's Magit bindings with Evil ones
(setq forge-add-default-bindings nil)
;; GitHub pull requests and issues in the Majutsu log. The Forge token setup is in emacs.nix,
;; which knows the GitHub usernames.
(with-eval-after-load 'majutsu
  (require 'majutsu-forge)
  (majutsu-forge-mode 1)
  ;; majutsu-forge binds N and ', but Evil's normal state shadows both; keep N for search
  (evil-define-key 'normal majutsu-mode-map "'" #'majutsu-forge-dispatch)
  ;; Show each change as one line; TAB expands its full description
  (add-to-list 'magit-section-initial-visibility-alist '(jj-commit . hide)))
;; Refreshing the log scrolls it down a line when it's at the top: Majutsu measures each row
;; with string-pixel-width while the buffer is narrowed, which moves the selected window's
;; start into the narrowed region. Put windows that were at the top back there.
(define-advice majutsu-log-insert-logs (:around (insert) keep-window-start)
  (let ((windows (seq-filter (lambda (window) (= (window-start window) (point-min)))
                             (get-buffer-window-list nil nil t))))
    (funcall insert)
    (dolist (window windows)
      (set-window-start window (point-min) t))))
;; Conflict diffs hardcode bright refine backgrounds over the theme's diff-refine faces
(with-eval-after-load 'majutsu-conflict
  (dolist (face '(majutsu-conflict-refined-added majutsu-conflict-refined-removed))
    (set-face-attribute face nil :background 'unspecified)))
;; Show Majutsu buffers like diffs (d d) in the current window rather than a side split;
;; q returns to the previous buffer. The process log still pops up beside it.
(setq majutsu-display-buffer-function
      (lambda (buffer)
        (display-buffer buffer (unless (with-current-buffer buffer
                                         (derived-mode-p 'majutsu-process-mode))
                                 '(display-buffer-same-window)))))
;; Ediff (E in Majutsu) shows the two versions side by side, with its control panel as a
;; window in the same frame rather than its own OS window
(setq ediff-split-window-function #'split-window-horizontally
      ediff-window-setup-function #'ediff-setup-windows-plain)

(defvar my/forge-skip-sync nil
  "Non-nil while redrawing a Majutsu log without pulling from GitHub.")
(defvar-local my/forge-synced nil
  "Non-nil once this Majutsu log has pulled from GitHub.")

(defun my/forge-sync-repository ()
  "Pull the Forge repository of a Majutsu log when it opens and on g r, then redraw it.
Other refreshes, like those after jj operations, use the data pulled so far."
  (when (and (derived-mode-p 'majutsu-log-mode)
             (not my/forge-skip-sync)
             (or (not my/forge-synced) (eq this-command 'majutsu-refresh)))
    (setq my/forge-synced t)
    (with-demoted-errors "Forge sync failed: %S"
      (when-let* ((repo (forge-get-repository :tracked?)))
        (let ((log (current-buffer)))
          (forge--pull repo
                       (lambda (_repo)
                         (when (buffer-live-p log)
                           (with-current-buffer log
                             (let ((my/forge-skip-sync t))
                               (majutsu-refresh-buffer)))))))))))
(add-hook 'majutsu-refresh-buffer-hook #'my/forge-sync-repository)

;; Refresh Majutsu buffers whenever their repo's current jj operation changes, whatever ran it
;; (Majutsu, a terminal, an agent). jj names the current operation by a file in
;; .jj/repo/op_heads/heads, which Emacs watches per repo while a Majutsu buffer shows it.
(defvar my/majutsu-watches (make-hash-table :test #'equal)
  "File watches on op_heads/heads, by jj repo directory.")
(defvar my/majutsu-refresh-timers (make-hash-table :test #'equal)
  "Pending refreshes after new operations, by jj repo directory.")
(defvar-local my/majutsu-repo nil
  "The jj repo directory of this Majutsu buffer.")
(defvar-local my/majutsu-seen-op nil
  "The operation heads this Majutsu buffer was last drawn at.")

(defun my/majutsu-op-heads (repo)
  (directory-files (expand-file-name "op_heads/heads" repo) nil "\\`[^.]"))

(defun my/majutsu-repo-dir (dir)
  "Return the jj repo directory of the workspace containing DIR, or nil.
In a secondary workspace, .jj/repo is a file holding the path of the main one's."
  (when-let* ((root (locate-dominating-file dir ".jj")))
    (let ((repo (expand-file-name ".jj/repo" root)))
      (file-name-as-directory
       (if (file-directory-p repo)
           repo
         (expand-file-name (string-trim (with-temp-buffer
                                          (insert-file-contents repo)
                                          (buffer-string)))
                           (expand-file-name ".jj/" root)))))))

(defun my/majutsu-repo-buffers (repo)
  (seq-filter (lambda (buffer) (equal (buffer-local-value 'my/majutsu-repo buffer) repo))
              (buffer-list)))

(defun my/majutsu-track ()
  "Remember the operation this buffer was drawn at, and watch its repo for new ones."
  (when-let* ((repo (or my/majutsu-repo (my/majutsu-repo-dir default-directory))))
    (setq my/majutsu-repo repo
          my/majutsu-seen-op (my/majutsu-op-heads repo))
    (unless (gethash repo my/majutsu-watches)
      (puthash repo (file-notify-add-watch (expand-file-name "op_heads/heads" repo) '(change)
                                           (lambda (_event) (my/majutsu-schedule-refresh repo)))
               my/majutsu-watches))
    (add-hook 'kill-buffer-hook #'my/majutsu-untrack nil t)))
(add-hook 'majutsu-refresh-buffer-hook #'my/majutsu-track)

(defun my/majutsu-untrack ()
  "Stop watching this buffer's repo once no other Majutsu buffer shows it."
  (let ((repo my/majutsu-repo))
    (unless (seq-some (lambda (buffer) (not (eq buffer (current-buffer))))
                      (my/majutsu-repo-buffers repo))
      (when-let* ((watch (gethash repo my/majutsu-watches)))
        (file-notify-rm-watch watch)
        (remhash repo my/majutsu-watches)))))

(defun my/majutsu-schedule-refresh (repo)
  "Refresh REPO's Majutsu buffers once a burst of operations settles."
  (when-let* ((timer (gethash repo my/majutsu-refresh-timers)))
    (cancel-timer timer))
  (puthash repo (run-with-timer 0.3 nil #'my/majutsu-refresh-repo repo)
           my/majutsu-refresh-timers))

(defun my/majutsu-refresh-repo (repo)
  "Refresh REPO's Majutsu buffers that weren't drawn at its current operation."
  (remhash repo my/majutsu-refresh-timers)
  (let ((heads (ignore-errors (my/majutsu-op-heads repo))))
    (dolist (buffer (my/majutsu-repo-buffers repo))
      (with-current-buffer buffer
        (unless (equal my/majutsu-seen-op heads)
          (with-demoted-errors "Majutsu refresh failed: %S"
            (let ((my/forge-skip-sync t))
              (majutsu-refresh-buffer))))))))

;; Open pull requests in pr-review, which also shows and adds line comments, wherever Forge
;; would show them: RET on a pull request, its #123 link, or a Forge topic list
(defun my/forge-pullreq-in-pr-review (setup topic)
  (if (forge-pullreq-p topic)
      (pr-review (forge-get-url topic))
    (funcall setup topic)))
(advice-add 'forge-topic-setup-buffer :around #'my/forge-pullreq-in-pr-review)

;;; Languages

;; Enable all tree-sitter highlighting (the default level 3 leaves out properties, variables,
;; punctuation and more)
(setopt treesit-font-lock-level 4)
;; except parse errors, which paint code fragments (diff hunks, code mid-edit) in one warning
;; color; Flymake reports real errors. Advice rather than a mode hook, so it also covers the
;; buffers diff-mode highlights hunks in, which run without mode hooks.
(define-advice treesit-major-mode-setup (:after () no-error-highlighting)
  (when treesit-font-lock-settings
    (treesit-font-lock-recompute-features nil '(error))))
(add-to-list 'auto-mode-alist '("\\.nix\\'" . nix-ts-mode))
(add-to-list 'auto-mode-alist '("\\.nu\\'" . nushell-ts-mode))
(add-to-list 'auto-mode-alist '("\\.md\\'" . markdown-ts-mode))
;; Use the tree-sitter shell mode in place of sh-mode
(setopt treesit-enabled-modes '(bash-ts-mode))

(dolist (hook '(bash-ts-mode-hook
                markdown-ts-mode-hook
                nix-ts-mode-hook
                nushell-ts-mode-hook
                rust-ts-mode-hook))
  (add-hook hook #'eglot-ensure))
(with-eval-after-load 'eglot
  ;; Eglot knows the other servers already
  (add-to-list 'eglot-server-programs '(nix-ts-mode "nixd"))
  (add-to-list 'eglot-server-programs '(markdown-ts-mode "marksman"))
  (evil-define-key 'normal eglot-mode-map
    "K" #'eldoc
    "gy" #'eglot-find-typeDefinition))
;; Docs only on demand (K or SPC k), and only in the docs window rather than also in the echo
;; area
(add-hook 'eglot-managed-mode-hook
          (lambda ()
            (eldoc-mode -1)
            (setq-local eldoc-display-functions '(eldoc-display-in-buffer))))
(setq eglot-code-action-indications nil)
;; Render docs as markdown, highlighting code blocks. Eglot only uses a renderer that is
;; already defined, and markdown-ts-view-mode isn't autoloaded.
(require 'markdown-ts-mode)
(setq eglot-documentation-renderer 'markdown-ts-view-mode)
;; Select the docs window when it opens, so q closes it right away
(add-to-list 'display-buffer-alist
             '("\\`\\*eldoc" nil (body-function . select-window)))

;;; AI agents

;; Start agent-shell with omp instead of asking which agent to use
(setq agent-shell-preferred-agent-config 'omp)
;; When resuming a session, replay its whole conversation rather than only its title
(setq agent-shell-session-restore-verbosity 'full)
;; Show thinking and tool output while the agent works; the default `latest' activity groups
;; still fold each run of them once the agent moves on
(setq agent-shell-thought-process-expand-by-default t
      agent-shell-tool-use-expand-by-default t)
;; Approve every permission request from any agent
(setq agent-shell-permission-responder-function #'agent-shell-permission-allow-always)
;; TAB toggles folds; ]] and [[ jump between items (prompts, tool calls, code blocks)
(with-eval-after-load 'agent-shell
  (evil-define-key 'normal agent-shell-mode-map
    (kbd "TAB") #'agent-shell-ui-toggle-fragment
    (kbd "<tab>") #'agent-shell-ui-toggle-fragment
    "]]" #'agent-shell-next-item
    "[[" #'agent-shell-previous-item))
;; agent-shell picks a code block's mode by appending -mode to its language, but these
;; languages only have tree-sitter modes here
(with-eval-after-load 'agent-shell-markdown
  (dolist (language '(("rust" . "rust-ts") ("nix" . "nix-ts") ("nu" . "nushell-ts")
                      ("nushell" . "nushell-ts")))
    (add-to-list 'agent-shell-markdown-language-mapping language)))
