;;; init.el --- Simple but feature-rich Emacs config -*- lexical-binding: t; -*-

;;; ------------------------------------------------------------------
;;; Package management (built-in package.el + use-package, Emacs 29+)
;;; Missing packages are installed automatically on first launch.
;;; ------------------------------------------------------------------
(require 'package)
(setq package-archives
      '(("gnu"    . "https://elpa.gnu.org/packages/")
        ("nongnu" . "https://elpa.nongnu.org/nongnu/")
        ("melpa"  . "https://melpa.org/packages/")))
(package-initialize)
(unless package-archive-contents (package-refresh-contents))

(require 'use-package)
(setq use-package-always-ensure t)

;;; ------------------------------------------------------------------
;;; Files: backups, auto-saves, lock files, custom file
;;; ------------------------------------------------------------------
;; Everything Emacs saves on the side goes in one place: ~/.local/state/emacs/
(defconst my/state-dir
  (expand-file-name "emacs/" (or (getenv "XDG_STATE_HOME") "~/.local/state")))
(defconst my/backup-dir    (expand-file-name "backups/"    my/state-dir))
(defconst my/auto-save-dir (expand-file-name "auto-saves/" my/state-dir))
(defconst my/undo-dir      (expand-file-name "undo/"       my/state-dir))
(make-directory my/state-dir t)
(set-file-modes my/state-dir #o700)   ; private: these are copies of your files
(make-directory my/backup-dir t)
(make-directory my/auto-save-dir t)
(make-directory my/undo-dir t)

;; file~ backups go to ~/.local/state/emacs/backups/ instead of next to the file
(setq backup-directory-alist `(("." . ,my/backup-dir))
      backup-by-copying t          ; safe with symlinks / hard links
      version-control t             ; numbered backups
      kept-new-versions 10
      kept-old-versions 2
      delete-old-versions t
      vc-make-backup-files t)       ; also back up files under git

;; #file# auto-save files go to ~/.local/state/emacs/auto-saves/
(setq auto-save-file-name-transforms `((".*" ,my/auto-save-dir t))
      auto-save-list-file-prefix (concat my/auto-save-dir ".saves-")
      create-lockfiles nil)         ; no .#file lock symlinks in projects

;; Keep no copies of secrets. SOPS opens files for editing from the temp folder,
;; so skip backups, auto-saves and undo history there, and for any *.sops.* file.
(put 'undo-tree-auto-save-history 'permanent-local t)  ; survive major mode changes
(defun my/keep-no-copies ()
  (when (and buffer-file-name
             (or (string-match-p "\\.sops\\." (file-name-nondirectory buffer-file-name))
                 (file-in-directory-p buffer-file-name temporary-file-directory)))
    (setq-local backup-inhibited t
                undo-tree-auto-save-history nil)
    (auto-save-mode -1)))
(add-hook 'find-file-hook #'my/keep-no-copies)

(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(when (file-exists-p custom-file) (load custom-file))

;;; ------------------------------------------------------------------
;;; Sane defaults / quality of life
;;; ------------------------------------------------------------------
(setq inhibit-startup-screen t
      initial-scratch-message nil
      ring-bell-function 'ignore
      use-short-answers t                 ; y/n instead of yes/no
      sentence-end-double-space nil
      require-final-newline t
      load-prefer-newer t
      confirm-kill-emacs 'y-or-n-p
      scroll-conservatively 101
      scroll-margin 3
      mouse-wheel-progressive-speed nil
      read-process-output-max (* 1024 1024) ; faster LSP
      gc-cons-threshold (* 50 1024 1024))

(setq-default indent-tabs-mode nil
              tab-width 4
              fill-column 100
              truncate-lines t)

(set-language-environment "UTF-8")
(prefer-coding-system 'utf-8)

(menu-bar-mode 1)
(when (fboundp (quote tool-bar-mode)) (tool-bar-mode -1))
(when (fboundp (quote scroll-bar-mode)) (scroll-bar-mode -1))
(blink-cursor-mode -1)

(column-number-mode 1)
(global-display-line-numbers-mode 1)
(dolist (m '(term-mode-hook eshell-mode-hook shell-mode-hook
             help-mode-hook compilation-mode-hook vterm-mode-hook))
  (add-hook m (lambda () (display-line-numbers-mode 0))))
(global-hl-line-mode 1)
(show-paren-mode 1)
(electric-pair-mode 1)
(delete-selection-mode 1)             ; typing replaces selection
(global-auto-revert-mode 1)           ; reload files changed on disk
(setq global-auto-revert-non-file-buffers t)
(recentf-mode 1)
(setq recentf-max-saved-items 200)
(save-place-mode 1)                   ; remember cursor position
(savehist-mode 1)                     ; remember minibuffer history
(global-so-long-mode 1)               ; don't choke on huge/minified files
(global-subword-mode 1)               ; camelCase-aware word motion
(repeat-mode 1)
(editorconfig-mode 1)                 ; honor .editorconfig (built-in in 30)
(add-hook 'before-save-hook #'delete-trailing-whitespace)
(add-hook 'prog-mode-hook #'hs-minor-mode)  ; code folding (C-c @ ...)

;; Font (falls back silently if not installed)
(when (and (display-graphic-p) (find-font (font-spec :name "JetBrains Mono")))
  (set-face-attribute 'default nil :font "JetBrains Mono" :height 140))
(when (eq system-type 'darwin)
  (setq mac-option-modifier 'meta
        mac-command-modifier 'super
        ns-use-native-fullscreen t)
  (global-set-key (kbd "s-s") #'save-buffer)
  (global-set-key (kbd "s-z") #'undo)
  (global-set-key (kbd "s-v") #'yank)
  (global-set-key (kbd "s-c") #'kill-ring-save)
  (global-set-key (kbd "s-x") #'kill-region)
  (global-set-key (kbd "s-a") #'mark-whole-buffer)
  (global-set-key (kbd "s-f") #'consult-line))

;; Handy keys
(global-set-key (kbd "C-x C-b") #'ibuffer)
(global-set-key (kbd "M-/") #'hippie-expand)
(global-set-key (kbd "C-c r") #'recentf-open)
(global-set-key (kbd "M-o") #'other-window)

;;; ------------------------------------------------------------------
;;; Environment (macOS GUI doesn't inherit your shell PATH)
;;; ------------------------------------------------------------------
(use-package exec-path-from-shell
  :if (memq window-system '(mac ns x))
  :config (exec-path-from-shell-initialize))

;;; ------------------------------------------------------------------
;;; Look
;;; ------------------------------------------------------------------
(use-package doom-themes
  :config
  (setq doom-themes-enable-bold t doom-themes-enable-italic t)
  (load-theme 'doom-one t))

(use-package doom-modeline
  :init (doom-modeline-mode 1))

(use-package nerd-icons)
(use-package rainbow-delimiters :hook (prog-mode . rainbow-delimiters-mode))
(use-package rainbow-mode :hook (css-mode web-mode scss-mode)) ; colorize #hex
(use-package hl-todo :hook (prog-mode . hl-todo-mode))         ; TODO/FIXME
(use-package diff-hl
  :hook ((prog-mode text-mode) . diff-hl-mode)
  :config (diff-hl-flydiff-mode 1))
(use-package indent-bars :hook (prog-mode . indent-bars-mode))

;;; ------------------------------------------------------------------
;;; Completion & navigation (vertico / orderless / consult / corfu)
;;; ------------------------------------------------------------------
(use-package vertico :init (vertico-mode 1))
(use-package orderless
  :custom (completion-styles '(orderless basic))
          (completion-category-overrides '((file (styles basic partial-completion)))))
(use-package marginalia :init (marginalia-mode 1))
(use-package consult
  :bind (("C-s"     . consult-line)
         ("C-x b"   . consult-buffer)
         ("M-y"     . consult-yank-pop)
         ("M-g g"   . consult-goto-line)
         ("M-g i"   . consult-imenu)
         ("C-c s"   . consult-ripgrep)   ; needs `brew install ripgrep`
         ("C-c f"   . consult-fd)))      ; needs `brew install fd`
(use-package corfu
  :custom (corfu-auto t) (corfu-auto-delay 0.2) (corfu-auto-prefix 2)
  :init (global-corfu-mode 1))
(use-package which-key :init (which-key-mode 1))
(use-package avy :bind ("C-;" . avy-goto-char-timer))     ; jump anywhere
(use-package expand-region :bind ("C-=" . er/expand-region))
(use-package multiple-cursors
  :bind (("C->" . mc/mark-next-like-this)
         ("C-<" . mc/mark-previous-like-this)
         ("C-c C-<" . mc/mark-all-like-this)))
(use-package undo-tree
  :init (global-undo-tree-mode 1)
  :config (setq undo-tree-history-directory-alist
                `(("." . ,my/undo-dir))))
(use-package move-text :config (move-text-default-bindings)) ; M-up / M-down
(use-package helpful
  :bind (("C-h f" . helpful-callable) ("C-h v" . helpful-variable)
         ("C-h k" . helpful-key)))

;;; ------------------------------------------------------------------
;;; Projects, git, terminal
;;; ------------------------------------------------------------------
;; project.el is built in: C-x p p (switch), C-x p f (find file), C-x p g (grep)
(use-package magit :bind ("C-x g" . magit-status))
(use-package vterm :if (executable-find "cmake") :bind ("C-c t" . vterm))

;;; ------------------------------------------------------------------
;;; Syntax highlighting: tree-sitter + major modes for everything
;;; ------------------------------------------------------------------
(setq font-lock-maximum-decoration t)

;; treesit-auto swaps in tree-sitter modes (python-ts-mode, tsx-ts-mode, ...)
;; and offers to download the grammar the first time you open a file type.
(use-package treesit-auto
  :custom (treesit-auto-install 'prompt)
  :config
  (treesit-auto-add-to-auto-mode-alist 'all)
  (global-treesit-auto-mode 1))
(setq treesit-font-lock-level 4)      ; max highlighting detail

;; Languages with no built-in (or better-than-built-in) support
(use-package markdown-mode :mode ("\\.md\\'" "\\.markdown\\'") :custom (markdown-fontify-code-blocks-natively t))
(use-package yaml-mode :mode ("\\.ya?ml\\'"))
(use-package json-mode :mode ("\\.json\\'" "\\.jsonc\\'" "\\.babelrc\\'"))
(use-package web-mode
  :mode ("\\.html?\\'" "\\.vue\\'" "\\.svelte\\'" "\\.erb\\'" "\\.hbs\\'"
         "\\.jinja2?\\'" "\\.njk\\'" "\\.twig\\'" "\\.liquid\\'" "\\.astro\\'" "\\.ejs\\'")
  :custom (web-mode-enable-current-element-highlight t))
(use-package typescript-mode)          ; fallback if the TS grammar isn't installed
(use-package js2-mode :mode ("\\.jsx?\\'" "\\.mjs\\'" "\\.cjs\\'"))
(use-package go-mode)
(use-package rust-mode)
(use-package zig-mode)
(use-package kotlin-mode)
(use-package swift-mode)
(use-package scala-mode)
(use-package groovy-mode)              ; Gradle / Jenkinsfile
(use-package php-mode)
(use-package lua-mode)
(use-package haskell-mode)
(use-package elixir-mode)
(use-package erlang)
(use-package clojure-mode)
(use-package tuareg)                   ; OCaml
(use-package dart-mode)
(use-package julia-mode)
(use-package ess)                      ; R
(use-package nix-mode)
(use-package dockerfile-mode)
(use-package terraform-mode)
(use-package nginx-mode)
(use-package protobuf-mode)
(use-package graphql-mode)
(use-package cmake-mode)
(use-package meson-mode)
(use-package just-mode)
(use-package csv-mode)
(use-package toml-mode :mode ("\\.toml\\'" "Cargo\\.lock\\'"))
(use-package gitignore-mode :ensure git-modes)
(use-package ssh-config-mode)
(use-package sql-indent :hook (sql-mode . sqlind-minor-mode))
(use-package systemd)
(use-package apache-mode)
(use-package bazel)
(use-package adoc-mode)                ; AsciiDoc
(use-package pkgbuild-mode)
(use-package dotenv-mode :mode "\\.env\\..*\\'")
(add-to-list 'auto-mode-alist '("\\.\\(zsh\\|zshrc\\|zprofile\\|envrc\\)\\'" . sh-mode))
(add-to-list 'auto-mode-alist '("Makefile\\..*\\'" . makefile-mode))
(add-to-list 'auto-mode-alist '("\\.\\(ini\\|cfg\\|conf\\|properties\\)\\'" . conf-mode))
(add-to-list 'auto-mode-alist '("Dockerfile\\..*\\'" . dockerfile-mode))
(add-to-list 'auto-mode-alist '("\\.\\(cu\\|cuh\\|ino\\|glsl\\|frag\\|vert\\)\\'" . c++-mode))
;; Built in already: C/C++/Java/Python/Ruby/Perl/Shell/SQL/CSS/XML/Org/LaTeX/Lisp/...

;;; ------------------------------------------------------------------
;;; IDE features: LSP (eglot, built in) + diagnostics (flymake)
;;; Install language servers separately, e.g.:
;;;   pyright / ruff, typescript-language-server, gopls, rust-analyzer,
;;;   clangd, lua-language-server, etc.
;;; ------------------------------------------------------------------
(use-package eglot
  :ensure nil
  :hook ((python-mode python-ts-mode
          js-mode js-ts-mode typescript-ts-mode tsx-ts-mode
          go-mode go-ts-mode rust-mode rust-ts-mode
          c-mode c-ts-mode c++-mode c++-ts-mode
          java-mode java-ts-mode) . eglot-ensure)
  :bind (:map eglot-mode-map
              ("C-c a" . eglot-code-actions)
              ("C-c n" . eglot-rename)
              ("C-c o" . eglot-format))
  :config (setq eglot-autoshutdown t))

(use-package flymake
  :ensure nil
  :hook (prog-mode . flymake-mode)
  :bind (("M-n" . flymake-goto-next-error)
         ("M-p" . flymake-goto-prev-error)))

(use-package apheleia                  ; format on save with prettier/black/gofmt...
  :config (apheleia-global-mode 1))

(provide 'init)
;;; init.el ends here
