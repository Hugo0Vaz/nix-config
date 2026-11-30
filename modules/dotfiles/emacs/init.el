;;; -*- lexical-binding: t; -*-

;; Emacs answers legacy selection targets (STRING/COMPOUND_TEXT) using
;; ICCCM's Latin-1 encoding, but requesters that ask for those targets
;; instead of UTF8_STRING (common on Wayland/pgtk) decode the bytes as
;; UTF-8 anyway, mangling accented characters into U+FFFD. Force every
;; selection target to go out as UTF-8 regardless of which one was asked.
(set-selection-coding-system 'utf-8)

(setq package-archives
'(("gnu"   . "https://elpa.gnu.org/packages/")
("melpa" . "https://melpa.org/packages/")))

;; Nix bumps the Emacs version out from under this config on unrelated
;; system updates. Packages byte-compiled by one Emacs major version can
;; reference internals (e.g. `define-globalized-minor-mode' generating
;; MODE--set-explicitly vs MODE-set-explicitly) that no longer match a
;; newer Emacs, causing "Symbol's value as variable is void" errors like
;; evil's `evil-local-mode--set-explicitly'. Keying package-user-dir off
;; the major version forces a clean reinstall/recompile whenever the
;; Emacs version changes, instead of silently reusing stale bytecode.
(setq package-user-dir
(expand-file-name (format "elpa-%s" emacs-major-version) user-emacs-directory))

;; `package-activate-all' already ran once, automatically, before this file
;; was loaded (per `package-enable-at-startup'), against the *previous*
;; value of `package-user-dir', and that run cached `package-alist'.
;; `package--alist' (used internally by `package-activate-all' and by
;; `package-install's "already installed?" check) only rescans disk when
;; `package-alist' is nil, so merely calling `package-activate-all' again
;; would just reuse that stale cache instead of looking at elpa-N. Clear
;; it so everything gets looked up fresh under the version-keyed dir;
;; anything missing there is freshly fetched by `use-package's :ensure
;; below, which is the whole point of keying the dir by Emacs version.
(setq package-alist nil
      package-activated-list nil)
(package-activate-all)

(require 'use-package)

(setq use-package-always-ensure t)

(tool-bar-mode -1)
(menu-bar-mode -1)
(scroll-bar-mode -1)

(setq display-line-numbers-type 'relative)
(global-display-line-numbers-mode 1)

(setq auto-revert-verbose nil
      global-auto-revert-non-file-buffers t
      auto-revert-avoid-polling t)
(global-auto-revert-mode 1)

(use-package gruvbox-theme
:config
(load-theme 'gruvbox-dark-medium t))

(defun ugo/apply-frame-faces (&optional frame)
"Apply font and face customizations to FRAME."
(with-selected-frame (or frame (selected-frame))
(set-face-attribute 'default nil
:font "Iosevka"
:height 100)))

(add-hook 'after-make-frame-functions #'ugo/apply-frame-faces)
(add-hook 'server-after-make-frame-hook #'ugo/apply-frame-faces)

(when (display-graphic-p)
(ugo/apply-frame-faces))

(use-package company
:custom
(company-idle-delay 0.2)
(company-minimum-prefix-length 2)
:config
(global-company-mode 1))

(use-package ivy
:diminish
:init
(ivy-mode 1)
:bind
(:map ivy-minibuffer-map
("TAB" . ivy-alt-done)
("C-l" . ivy-alt-done)
("C-j" . ivy-next-line)
("C-k" . ivy-previous-line)
:map ivy-switch-buffer-map
("C-k" . ivy-previous-line)
("C-l" . ivy-done)
("C-d" . ivy-switch-buffer-kill)
:map ivy-reverse-i-search-map
("C-k" . ivy-previous-line)
("C-d" . ivy-reverse-i-search-kill)))

(use-package swiper
:after ivy
:bind
("C-s" . swiper))

(use-package counsel
:after ivy
:config
(counsel-mode 1))

(setq project-mode-line-format t)

(use-package projectile
:init
(projectile-mode +1)

:bind
(:map projectile-mode-map
("C-c p" . projectile-command-map))

:custom
(projectile-enable-caching nil)
(projectile-project-search-path
'(("~/Projetos" . 1)
("~/Documentos/org" . 1)
("~/Documentos/org/tasks" . 1)))

:config
(projectile-discover-projects-in-search-path))

(use-package counsel-projectile
:after (counsel projectile)
:config
(counsel-projectile-mode 1))

(use-package magit
:bind
("C-x g" . magit-status))

(use-package rainbow-delimiters)

;; Needed by org's HTML export to fontify source blocks.
(use-package htmlize
:demand t)

(use-package yasnippet
:custom
(yas-snippet-dirs '("~/.config/emacs/templates"))
:init
(yas-global-mode 1))

(use-package yasnippet-snippets)

(use-package markdown-mode
:mode
("\.md\'" . markdown-mode)
("\.markdown\'" . markdown-mode))

(use-package which-key
:config
(which-key-mode 1))

(use-package doom-modeline
:custom
(doom-modeline-height 15)
(doom-modeline-project-name t)
:config
(doom-modeline-mode 1))

;; Collect all auto-save files in a dedicated directory,
;; so they never pollute your project trees.
(defvar ugo/emacs-auto-save-directory
  (expand-file-name "auto-save/" user-emacs-directory)
  "Directory where auto-save files are stored.")

(make-directory ugo/emacs-auto-save-directory t)

(setq auto-save-file-name-transforms
      `((".*" ,ugo/emacs-auto-save-directory t)))

(defvar ugo/emacs-backup-directory
(expand-file-name "backups/" user-emacs-directory))

(make-directory ugo/emacs-backup-directory t)

(setq backup-directory-alist
`(("." . ,ugo/emacs-backup-directory)))

(defvar ugo/external-file-regexp
  "\\.\\(ods\\|xlsx?\\|odt\\|docx?\\|odp\\|pptx?\\)\\'"
  "Arquivos que devem abrir no aplicativo nativo em vez do Emacs.")

;; Links do Org: a regra precisa vir ANTES de (auto-mode . emacs).
(with-eval-after-load 'org
  (push (cons ugo/external-file-regexp "xdg-open %s") org-file-apps))

;; find-file / Dired: abre externamente e nao cria buffer.
(defun ugo/find-file-externally-advice (orig-fn filename &rest args)
  (if (string-match-p ugo/external-file-regexp filename)
      (progn
        (call-process "xdg-open" nil 0 nil (expand-file-name filename))
        ;; Retorna o buffer atual para o chamador nao trocar para outro (ex: *scratch*).
        (current-buffer))
    (apply orig-fn filename args)))

(advice-add 'find-file-noselect :around #'ugo/find-file-externally-advice)

;; Links do Org (C-c C-o): abre externamente sem passar pelo find-file.
(defun ugo/org-open-file-externally-advice (orig-fn path &rest args)
  (if (string-match-p ugo/external-file-regexp path)
      (call-process "xdg-open" nil 0 nil (expand-file-name path))
    (apply orig-fn path args)))

(with-eval-after-load 'org
  (advice-add 'org-open-file :around #'ugo/org-open-file-externally-advice))

(global-set-key (kbd "C-c a") #'org-agenda)
(global-set-key (kbd "C-c c") #'org-capture)

(setq org-agenda-files '("~/Documentos/org/00_inbox.org"
                      "~/Documentos/org/01_tasks.org"
                      "~/Documentos/org/02_projetos.org"
                      "~/Documentos/org/03_eventos.org"))

(setq org-refile-targets
'((org-agenda-files :maxlevel . 4)))

(setq org-default-notes-file
"~/Documentos/org/02_notas.org")

(setq org-todo-keywords
'((sequence
"TODO(t!)"
"FEEDBACK(f!)"
"VERIFY(v!)"
"DELEGATED(D!)"
"|"
"DONE(d!)"
"DELEGATED-DONE(e!)"
"MOVED(m@)"
"CANCELLED(c@)")))

(setq org-log-into-drawer t)

(setq org-log-note-headings '((done        . "CLOSING NOTE %t")
                              (state       . "Estado %-12S para %-12s %t")
                              (note        . "Nota tomada às %t")
                              (reschedule  . "Agendamento mudou às %t: %S -> %s")
                              (delschedule . "Não agendado, era %S on %t")
                              (redeadline  . "Mudou o prazo final às %t: %S -> %s")
                              (deldeadline . "Prazo mudou, era %S on %t")
                              (refile      . "Rearquivado às %t")
                              (clock-out   . "")))

(setq org-agenda-custom-commands
      '(("u" "Tasks without a scheduled date" alltodo ""
         ((org-agenda-skip-function
           '(org-agenda-skip-entry-if 'scheduled))
          (org-agenda-overriding-header "Tasks without a scheduled date")))

        ("e" "Tasks without a deadline" alltodo ""
         ((org-agenda-skip-function
           '(org-agenda-skip-entry-if 'deadline))
          (org-agenda-overriding-header "Tasks without a deadline")))

        ("p" "Project tasks" alltodo ""
         ((org-agenda-files (list "~/Documentos/org/projetos"))
          (org-agenda-overriding-header "Project tasks")))

        ("j" "Journal tasks" alltodo ""
         ((org-agenda-files (list "~/Documentos/org/journals"))
          (org-agenda-overriding-header "Journal tasks")))))

(defvar ugo/journal-dir "~/Documentos/org/journals/")

(defun ugo/daily-note-path (notes-dir)
    "Return today's daily note path inside NOTES-DIR.
    The file name has the form YYYYMMDD.org."
(expand-file-name (format-time-string "%Y%m%d.org") notes-dir))

(defun ugo/create-daily-note ()
  "Create today's daily note file if it does not exist, without visiting it."
  (let ((filename (ugo/daily-note-path ugo/journal-dir)))
    (make-directory (file-name-directory filename) t)
    (unless (file-exists-p filename)
      (with-temp-buffer
        (org-mode)
        (yas-minor-mode 1)
        (insert "dn")
        (yas-expand)
        (write-region (point-min) (point-max) filename)))))

(defun ugo/daily-note-file ()
  "Ensure today's daily note exists and return its path."
  (ugo/create-daily-note)
  (ugo/daily-note-path ugo/journal-dir))

(defun ugo/open-daily-note ()
  "Open today's daily note, creating it first if it does not exist."
  (interactive)
  (ugo/create-daily-note)
  (find-file (ugo/daily-note-path ugo/journal-dir)))

(keymap-global-set "C-c d" 'ugo/open-daily-note)

(defun ugo/search-journals ()
  "Interactively search across all journal files.
Restricts counsel-rg to `ugo/journal-dir' so only journals are searched."
  (interactive)
  (counsel-rg nil ugo/journal-dir))

(keymap-global-set "C-c j" #'ugo/search-journals)

(defun ugo/search-org ()
  "Interactively search across all Org files in the org directory."
  (interactive)
  (counsel-rg nil "~/Documentos/org/"))

(keymap-global-set "C-c s" #'ugo/search-org)

(defun ugo/open-adjacent-daily-note (direction)
  "Navigate to the next (DIRECTION=+1) or previous (DIRECTION=-1) daily note.
Skips gaps — jumps directly to the nearest existing journal file in that direction."
  (if-let* ((file (buffer-file-name))
            (dir (expand-file-name ugo/journal-dir))
            (name (file-name-base file))
            ((string-prefix-p dir (expand-file-name file)))
            ((string-match
              "\\`\\([0-9]\\{4\\}\\)\\([0-9]\\{2\\}\\)\\([0-9]\\{2\\}\\)\\'"
              name)))
      (let* ((journals (directory-files dir t "\\`[0-9]\\{8\\}\\.org\\'" nil))
             (sorted (sort journals #'string<))
             (current (expand-file-name file))
             (pos (cl-position current sorted :test #'string=)))
        (cond
         ((not pos)
          (message "Current file not found in journal directory."))
         ((not (nth (+ pos direction) sorted))
          (message "No more daily notes in that direction."))
         (t
          (find-file (nth (+ pos direction) sorted)))))
    (message "Not in a daily note buffer.")))

(defun ugo/open-next-daily-note ()
  "Open the daily note for the day after the current buffer's date."
  (interactive)
  (ugo/open-adjacent-daily-note 1))

(defun ugo/open-previous-daily-note ()
  "Open the daily note for the day before the current buffer's date."
  (interactive)
  (ugo/open-adjacent-daily-note -1))

(keymap-global-set "C-c n" #'ugo/open-next-daily-note)

(keymap-global-set "C-c N" #'ugo/open-previous-daily-note)

(defun ugo/slugify (str)
  "Convert STR into a lowercase, hyphenated, accent-free slug."
  (let ((accents '(("[áàãâä]" . "a") ("[éèêë]" . "e") ("[íìîï]" . "i")
                    ("[óòõôö]" . "o") ("[úùûü]" . "u") ("ç" . "c")
                    ("ñ" . "n"))))
    (let ((s (downcase str)))
      (dolist (pair accents)
        (setq s (replace-regexp-in-string (car pair) (cdr pair) s)))
      (setq s (replace-regexp-in-string "[^a-z0-9]+" "-" s))
      (setq s (replace-regexp-in-string "\\`-+\\|-+\\'" "" s))
      s)))

(defun ugo/new-project-task ()
  "Prompt for a task name, create ~/Documentos/org/tasks/YYYYMMDD-slug/README.org
for it, and return an org link to the README.org for insertion in the
capture entry."
  (let* ((name (read-string "Task name: "))
         (dirname (concat (format-time-string "%Y%m%d") "-" (ugo/slugify name)))
         (dir (expand-file-name dirname "~/Documentos/org/tasks/"))
         (readme (expand-file-name "README.org" dir)))
    (make-directory dir t)
    (unless (file-exists-p readme)
      (with-temp-buffer
        (insert (format "#+TITLE: %s\n" name))
        (write-region (point-min) (point-max) readme)))
    (format "[[file:%s][%s]]" readme name)))

(setq org-capture-templates
      '(("d" "Daily")

        ("dl" "Daily Log" plain
         (file+headline ugo/daily-note-file "Daily Logbook")
         "- %<%H:%M> --- %?"
         :immediate-finish nil)

        ("dt" "Daily Task" entry
         (file+headline ugo/daily-note-file "Daily Tasks")
         "** TODO %?")

        ("dg" "Daily Goal" entry
         (file+headline ugo/daily-note-file "Daily Goals")
         "** %?")

        ("p" "Project Task" plain
         (file+headline ugo/daily-note-file "Daily Logbook")
         "- %<%H:%M> --- %(ugo/new-project-task) %?")

        ("t" "Global Task" entry
         (file+headline "~/Documentos/org/00_inbox.org" "Task Inbox")
         "** TODO %?\n")

        ("n" "New Note" entry
	 (file+headline "~/Documentos/org/00_inbox.org" "Note Inbox")
         "** %?\n")))

(use-package ob-mermaid
  :custom
  (ob-mermaid-cli-path (executable-find "mmdc")))

(org-babel-do-load-languages
 'org-babel-load-languages
 '((org . t)
   (shell . t)
   (mermaid . t)))

(put 'erase-buffer 'disabled nil)
(put 'upcase-region 'disabled nil)

(defun ugo/openrouter-api-key ()
  "Read the OpenRouter API key from the sops-nix decrypted file."
  (with-temp-buffer
    (insert-file-contents
     (expand-file-name "sops-nix/secrets/openrouter_api_key"
                       (or (getenv "XDG_CONFIG_HOME")
                           (expand-file-name "~/.config"))))
    (string-trim (buffer-string))))

(use-package gptel
  :config
  ;; Don't show the model's reasoning/thinking block in the chat buffer
  (setq gptel-include-reasoning nil)
  ;; OpenRouter offers an OpenAI-compatible API
  (gptel-make-openai "OpenRouter"
    :host "openrouter.ai"
    :endpoint "/api/v1/chat/completions"
    :stream t
    :key #'ugo/openrouter-api-key
    :models '(deepseek/deepseek-v4-pro
	      ~deepseek/deepseek-v4-flash-latest
              moonshotai/kimi-k3
              z-ai/glm-5.2)))

(use-package evil
  :init
  (setq evil-want-keybinding nil)
  :config
  (evil-mode 1))

(use-package evil-collection
  :after evil
  :config
  (evil-collection-init))

(add-hook 'org-agenda-mode-hook #'turn-off-evil-mode nil)

(use-package nix-mode
  :mode "\\.nix\\'"
  :hook (nix-mode . lsp-deferred))

(use-package python
  :mode ("\\.py\\'" . python-mode)
  :hook (python-mode . lsp-deferred))

(use-package lsp-mode
  :init
  ;; Optionally, set hooks globally instead of per-mode:
  (setq lsp-auto-guess-root t)          ; smart project detection
  (setq lsp-log-io nil)                 ; reduce verbosity
  :commands lsp
  :config
  ;; Automatically restart the server when it dies
  (setq lsp-restart 'auto-restart)

  ;; Enable breadcrumbs in the header line
  (setq lsp-headerline-breadcrumb-enable t)

  ;; If you want to centralise hooks (remove them from the individual mode configs):
  ;; :hook ((python-mode . lsp-deferred)
  ;;        (nix-mode . lsp-deferred))
  )

(use-package lsp-ui
  :after lsp
  :commands lsp-ui-mode
  :custom
  (lsp-ui-doc-enable t)
  (lsp-ui-doc-position 'top)
  (lsp-ui-sideline-enable t))
(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(org-agenda-files
   '("~/Documentos/org/02_programas.org"
     "/home/hugomvs/Documentos/org/00_inbox.org"
     "/home/hugomvs/Documentos/org/01_tasks.org"
     "/home/hugomvs/Documentos/org/03_eventos.org"))
 '(package-selected-packages
   '(evil evil-collection gptel htmlize lsp-mode lsp-ui nix-mode
	  ob-mermaid)))
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )
