;;; -*- lexical-binding: t -*-
(require 'package)

;; disable auto-backups (foo.txt~)
(setq make-backup-files nil
      auto-save-default nil
      create-lockfiles nil)

;; nice macro for updating lists in place
(defmacro append-to-list (target suffix)
  "Append SUFFIX to TARGET in place"
  `(setq ,target (append ,target ,suffix)))

;; set up emacs package archives with 'package
(append-to-list package-archives
                '(("melpa" . "http://melpa.org/packages/") ;; Main package archive
                  ("melpa-stable" . "http://stable.melpa.org/packages/") ;; Some packages might only do stable releases?
                  ("org-elpa" . "https://orgmode.org/elpa/"))) ;; Org packages, I don't use org but seems like a harmless default

(package-initialize)

;; Ensure use package is present - this is a handy macro for importing, installing and keeping packages up to date
(unless (package-installed-p 'use-package)
  (package-refresh-contents)
  (package-install 'use-package))

(require 'use-package)
(setq
 use-package-always-ensure t ;; download new packages if they aren't on disk
 use-package-verbose t) ;; package instllation should have logging

;;; OS specific config
(defconst *is-mac* (eq system-type 'darwin))
(defconst *is-linux* (eq system-type 'gnu/linux))
(defconst *is-win32* (eq system-type '(windows-nt cygwin ms-dos)))

;; pull env vars from shell
(use-package exec-path-from-shell
  :if (or *is-mac* *is-linux*)
  :config
  (exec-path-from-shell-initialize))

;; throw customize settings into a sepearate file
(setopt custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file 'noerror)

;; fullscreen by default
(add-to-list 'default-frame-alist '(fullscreen . maximized))

;; theme
(load-theme 'manoj-dark t)

;; emac but more epic
(tool-bar-mode 0)
(menu-bar-mode 0)
(setopt inhibit-startup-screen t)

;; line modes
(line-number-mode 1)
(setopt display-line-numbers-type 'relative)
(global-display-line-numbers-mode 1)
(set-face-attribute 'line-number nil :foreground "#555555")
(set-face-attribute 'line-number-current-line nil :foreground "#7f7f7f" :weight 'bold)

;; global formatting stuff
(setq-default indent-tabs-mode nil)
(setq-default tab-width 4)
(setq-default standard-indent 4)
(prefer-coding-system 'utf-8-dos)
(setq-default buffer-file-coding-system 'utf-8-dos)

;; ido mode
(ido-mode 1)
(setq ido-enable-flex-matching t)
(setq ido-everywhere t)

;; simpc mode because built in C mode is slow

;; download simpc-mode from github
(unless (package-installed-p 'simpc-mode)
  (package-vc-install "https://github.com/rexim/simpc-mode"))

(require 'simpc-mode)

;; use simpc-mode instead of built-in c-mode / c-ts-mode
;; (add-to-list 'auto-mode-alist '("\\.[hc]\\(pp\\)?\\'" . simpc-mode))
;; (add-to-list 'major-mode-remap-alist '(c-mode . simpc-mode))
;; (add-to-list 'major-mode-remap-alist '(c-ts-mode . simpc-mode))

;; fuck it we're trying tree sitter for now
(add-to-list 'auto-mode-alist '("\\.[ch]\\'" . c-ts-mode))
(add-to-list 'auto-mode-alist '("\\.\\(cpp\\|hpp\\)\\'" . c++-ts-mode))
(add-to-list 'major-mode-remap-alist '(c-mode . c-ts-mode))
(add-to-list 'major-mode-remap-alist '(c++-mode . c++-ts-mode))
(setq treesit-font-lock-level 3)

;; nicer M-x
(use-package ivy
  :init
  (ivy-mode 1)
  (setq ivy-height 15
        ivy-use-virtual-buffers t
        ivy-use-selectable-prompt t))

(use-package counsel
  :after ivy
  :init
  (counsel-mode 1)
  :bind (:map ivy-minibuffer-map))

(setq treesit-language-source-alist
      '((c "https://github.com/tree-sitter/tree-sitter-c")))