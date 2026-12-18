;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!


;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
(setq user-full-name "Diego Mora"
      user-mail-address "mora@visualma.com")

;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-unicode-font' -- for unicode glyphs
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
;;(setq doom-font (font-spec :family "Fira Code" :size 12 :weight 'semi-light)
;;      doom-variable-pitch-font (font-spec :family "Fira Sans" :size 13))
;;
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
(setq doom-theme 'doom-one)

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type t)

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/org/")


;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `after!' block, otherwise Doom's defaults may override your settings. E.g.
;;
;;   (after! PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look up their documentation).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
;; - `use-package!' for configuring packages
;; - `after!' for running code after a package has loaded
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;; Alternatively, use `C-h o' to look up a symbol (functions, variables, faces,
;; etc).
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.

;;(use-package! highlight-indent-guides
;;  :hook (prog-mode . highlight-indent-guides-mode)
;;  :init
;;  :config
;;  (setq highlight-indent-guides-method 'bitmap))

;; Nix is now a supported language in init.el
;;(use-package! nix-mode
;; :mode ("\\.nix\\'" "\\.nix.in\\'"))

(after! org
  (setq org-agenda-files '("~/org/agenda.org" "~/org/todo.org" "~/org/gtd/"))
  ;; Variables for latex taken from recommendation in nix minimal configuration
  ;;(setq org-latex-compiler "lualatex")
  ;;(setq org-preview-latex-default-process 'dvisvgm)
)

;;(setq company-global-modes '(not org-mode))

(setq doom-font (font-spec :family "FiraCode Nerd Font Mono" :size 14)
      doom-symbol-font (font-spec :family "Symbols Nerd Font Mono" :size 14)
      doom-variable-pitch-font (font-spec :family "FiraCode Nerd Font Mono" :size 14))

(use-package! ox-extra
  :after ox
  :config
  (ox-extras-activate '(latex-header-blocks ignore-headlines))
  (setq org-latex-pdf-process
        '("pdflatex -interaction nonstopmode -output-directory %o %f"
         "pdflatex -interaction nonstopmode -output-directory %o %f"
         "pdflatex -interaction nonstopmode -output-directory %o %f"))
  (setq org-latex-hyperref-template nil) ;; stop org adding hypersetup to latex export
  ;; delete unwanted file extensions after latexMK
  (setq org-latex-logfiles-extensions
        (quote ("lof" "lot" "tex~" "aux" "idx" "log" "out" "toc" "nav" "snm" "vrb" "dvi" "fdb_latexmk" "blg" "brf" "fls" "entoc" "ps" "spl" "bbl" "xmpi" "run.xml" "bcf" "acn" "acr" "alg" "glg" "gls" "ist")))

  (unless (boundp 'org-latex-classes)
    (setq org-latex-classes nil)))

(use-package! org-super-agenda
  :after org-agenda
  :config
  (setq org-super-agenda-groups '((:auto-dir-name t)))
  (org-super-agenda-mode))

(use-package! org-ql
  :defer t)

;; org-roam itself is set up by Doom (:lang org +roam). The directories are
;; read while it loads, so they are set here, before that.
(setq org-roam-directory "~/org/roam"
      org-roam-dailies-directory "~/org/roam/journals")

(after! org-roam
  (setq org-roam-capture-templates
        '(("d" "default" plain "%?"
           :target (file+head "pages/%<%Y%m%d%H%M%S>-${slug}.org" "#+title: ${title}\n")
           :unnarrowed t))))

(use-package! consult-org-roam
  :after org-roam
  :custom
  ;; Use `ripgrep' for searching with `consult-org-roam-search'
  (consult-org-roam-grep-func #'consult-ripgrep)
  ;; Narrow key for org-roam buffers in `consult-buffer'
  (consult-org-roam-buffer-narrow-key ?r)
  ;; Show org-roam buffers right after the other buffers in `consult-buffer'
  (consult-org-roam-buffer-after-buffers t)
  :config
  (consult-org-roam-mode 1)
  ;; No automatic preview for forward links; preview on demand with M-.
  (consult-customize consult-org-roam-forward-links :preview-key "M-."))

;; The commands are autoloaded, so the keys work before org-roam has loaded.
(map! "C-c n e" #'consult-org-roam-file-find
      "C-c n b" #'consult-org-roam-backlinks
      "C-c n l" #'consult-org-roam-forward-links
      "C-c n r" #'consult-org-roam-search)

;; org-journal is set up by Doom (:lang org +journal), in {org-directory}/journal.
(after! org-journal
  (setq org-journal-date-format "%A, %d %B %Y"
        org-journal-file-type 'monthly))

(after! ispell
  (setenv "LANG" "en_US.UTF-8")
  (setq ispell-program-name "hunspell")
  (ispell-set-spellchecker-params)
  (ispell-hunspell-add-multi-dic "es_MX,en_US")
  (setq ispell-dictionary "es_MX,en_US"))

;;(require 'org-protocol)

;; Avoid using non-POSIX shell (fish)
(setq shell-file-name (executable-find "bash"))

;; WSLg: the pgtk clipboard reaches Windows by itself, both ways. WSLg offers
;; Windows text as STRING (lossy: emoji become "??") and as
;; text/plain;charset=utf-8, and Emacs asks for STRING first by default.
(when (featurep :system 'wsl)
  (setq x-select-request-type '(text/plain\;charset=utf-8 UTF8_STRING STRING)))

;; Save notes to disk a few seconds after the last edit. Unsaved buffers are
;; what a sync can't see, and what is lost when the display server takes
;; Emacs down with it (WSLg). Notes only: saving code on idle would trigger
;; file watchers and builds.
(setq auto-save-visited-predicate
      (lambda ()
        (and buffer-file-name
             (derived-mode-p 'org-mode)
             (file-in-directory-p buffer-file-name org-directory))))
(add-hook 'doom-first-file-hook #'auto-save-visited-mode)

;; ~/org is synced with its git remote by a systemd timer (org-sync, from the
;; Nix config: users/apps/org-sync.nix). When a sync needs a person (a
;; conflict, a merge left half done, no network for 20 minutes), the script
;; writes the reason to this file, and removes it after the next good run.
;; Show it in every mode line; hover for the reason.
(defvar +org-sync-failed-file
  (expand-file-name "org-sync/failed"
                    (or (getenv "XDG_STATE_HOME") "~/.local/state"))
  "File that exists while the last sync of `org-directory' failed.")

(defun +org-sync-modeline ()
  "Return a mode line warning while `+org-sync-failed-file' exists."
  (when (file-exists-p +org-sync-failed-file)
    (propertize
     " org-sync failed "
     'face 'error
     'help-echo (lambda (&rest _)
                  (with-temp-buffer
                    (insert-file-contents +org-sync-failed-file)
                    (string-trim (buffer-string)))))))

(add-to-list 'global-mode-string '(:eval (+org-sync-modeline)) t)


;; Emacs LSP Booster (github.com/blahgeek/emacs-lsp-booster). Doom's +booster
;; flag only covers eglot, so lsp-mode still needs this advice.
(after! lsp-mode
  (defun lsp-booster--advice-json-parse (old-fn &rest args)
    "Try to parse bytecode instead of json."
    (or
     (when (equal (following-char) ?#)
       (let ((bytecode (read (current-buffer))))
         (when (byte-code-function-p bytecode)
           (funcall bytecode))))
     (apply old-fn args)))
  (advice-add (if (fboundp 'json-parse-buffer)
                  'json-parse-buffer
                'json-read)
              :around
              #'lsp-booster--advice-json-parse)

  (defun lsp-booster--advice-final-command (old-fn cmd &optional test?)
    "Prepend emacs-lsp-booster command to lsp CMD."
    (let ((orig-result (funcall old-fn cmd test?)))
      (if (and (not test?)                             ;; for check lsp-server-present?
               (not (file-remote-p default-directory)) ;; see lsp-resolve-final-command, it would add extra shell wrapper
               lsp-use-plists
               (not (functionp 'json-rpc-connection))  ;; native json-rpc
               (executable-find "emacs-lsp-booster"))
          (progn
            (when-let ((command-from-exec-path (executable-find (car orig-result))))  ;; resolve command from exec-path (in case not found in $PATH)
              (setcar orig-result command-from-exec-path))
            (message "Using emacs-lsp-booster for %s!" orig-result)
            (cons "emacs-lsp-booster" orig-result))
        orig-result)))
  (advice-add 'lsp-resolve-final-command :around #'lsp-booster--advice-final-command))
