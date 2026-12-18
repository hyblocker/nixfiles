;;; -*- lexical-binding: t; -*-

(setopt custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file 'noerror)

;; theme
(load-theme 'manoj-dark t)

;; emacs but more epic
(tool-bar-mode 0)
(menu-bar-mode 0)
(setopt inhibit-startup-screen t)

;; line modes
(line-number-mode 1)
(setopt display-line-numbers-type 'relative)
(global-display-line-numbers-mode 1)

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

;; simpc mode because built in C mode is terrible

;; download simpc-mmode from github
(unless (package-installed-p 'simpc-mode)
    (package-vc-install "https://github.com/rexim/simpc-mode"))

(require 'simpc-mode)

;; use simpc-mode instead of built-in c-mode / c-ts-mode
(add-to-list 'auto-mode-alist '("\\.[hc]\\(pp\\)?\\'" . simpc-mode))
(add-to-list 'major-mode-remap-alist '(c-mode . simpc-mode))
(add-to-list 'major-mode-remap-alist '(c-ts-mode . simpc-mode))
