;;; init.el --- thin bootstrap; real config lives in config/  -*- lexical-binding: t -*-

;; Stash backups + autosaves out of the working tree.
(let ((bk (expand-file-name "backups/"   user-emacs-directory))
      (as (expand-file-name "auto-save/" user-emacs-directory)))
  (make-directory bk t) (make-directory as t)
  (setq backup-directory-alist        `(("." . ,bk))
        auto-save-file-name-transforms `((".*" ,as t))))

;; Keep init.el clean — customize writes to its own file.
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file 'noerror 'nomessage)

;;; ──── Package bootstrap ───────────────────────────────────────────────
(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(package-initialize)
(unless package-archive-contents (package-refresh-contents))
(unless (package-installed-p 'use-package) (package-install 'use-package))
(require 'use-package)
(setq use-package-always-ensure t)

;;; ──── Modular config under ./config ───────────────────────────────────
(add-to-list 'load-path (expand-file-name "config" user-emacs-directory))
(require 'init-warnings)
(require 'init-ui)

;;; ──── nyan cat mode dud ───────────────────────────────────────────────

;;; ──── Markdown writing setup ──────────────────────────────────────────
(use-package markdown-mode
  :ensure t
  :mode ("\\.md\\'" . gfm-mode)
  :config
  ;; Hide formatting markup tags (**, #, _) unless editing that exact line
  (setq markdown-hide-markup t)
  (setq markdown-hide-urls t)
  (setq markdown-header-scaling t)               ; Dynamic header sizing
  (setq markdown-fontify-code-blocks-natively t) ; Syntax-highlight code blocks
  :hook
  ((markdown-mode . visual-line-mode)            ; Soft word wrapping at borders
   (markdown-mode . olivetti-mode)               ; Center text document canvas
   (markdown-mode . (lambda () (setq-local line-spacing 0.35))))) ; Breatheable padding

;; Automatically centers the page like a premium Mac writing application
(use-package olivetti
  :ensure t
  :config
  (setq olivetti-body-width 82))

;; Keeps tables & code blocks aligned in monospaced font, while prose looks pretty
(use-package mixed-pitch
  :ensure t
  :hook (markdown-mode . mixed-pitch-mode))

;; Configures your main text reading font (Clean, modern proportional font)
(set-face-attribute 'variable-pitch nil 
                    :font "Open Sans" 
                    :height 135 
                    :weight 'regular)

;; Configures your code block / alignment font (Perfect monospaced grid)
(set-face-attribute 'fixed-pitch nil 
                    :font "Noto Sans Mono" 
                    :height 120)

;; -----------------------------------------------------------------------------
;; MAGAZINE-STYLE UI SCALING AND HEADER COSMETICS
;; -----------------------------------------------------------------------------
(custom-theme-set-faces
 'user
 `(markdown-header-face-1 ((t (:inherit outline-1 :height 1.6 :weight bold :foreground "#2c3e50"))))
 `(markdown-header-face-2 ((t (:inherit outline-2 :height 1.35 :weight bold :foreground "#34495e"))))
 `(markdown-header-face-3 ((t (:inherit outline-3 :height 1.18 :weight bold :foreground "#7f8c8d"))))
 `(markdown-code-face ((t (:inherit fixed-pitch :background "#f8f9fa"))))
 `(markdown-inline-code-face ((t (:inherit fixed-pitch :foreground "#e74c3c" :background "#f8f9fa")))))

;;; ──── Claude Gravity (emacs-bridge plugin) ───────────────────────────
;; Only loads if the plugin is installed; otherwise init carries on.
(add-to-list 'load-path (expand-file-name "~/.claude/plugins/marketplaces/emacs-gravity-marketplace"))
(when (require 'claude-gravity nil t)
  (claude-gravity-server-start))

;;; ──── idk where to put `add-hook' calls for dired stuff so im throwin' it here i don't fucking care
(setq dired-hide-details-hide-symlink-targets nil)
(setenv "LC_COLLATE" "C")
(setq dired-listing-switches "-GFhl --group-directories-first")
(add-hook 'dired-mode-hook #'dired-hide-details-mode)

(use-package treemacs-icons-dired
  :hook (dired-mode . treemacs-icons-dired-mode))

;;; we got gleam-mode here and rust
;; LSP talks a lot of JSON; let it read bigger chunks at once.
(setq read-process-output-max (* 1024 1024))

(use-package lsp-mode
  :ensure t
  :commands (lsp lsp-deferred)
  :init
  ;; Default is s-l, but Super belongs to Hyprland.
  (setq lsp-keymap-prefix "C-c l")
  :hook ((gleam-ts-mode . lsp-deferred)   ; rustic starts lsp on its own
         (lsp-mode . lsp-enable-which-key-integration))
  :custom
  ;; Use clippy instead of cargo check for richer diagnostics
  (lsp-rust-analyzer-cargo-watch-command "clippy")
  ;; Enable inline type hints
  (lsp-inlay-hint-enable t)
  (lsp-rust-analyzer-display-lifetime-elision-hints-enable "skip_trivial")
  (lsp-rust-analyzer-display-chaining-hints t)
  ;; Gleam projects have big build/ trees; without this lsp-mode stops
  ;; to ask "watch all these files?" each time a project opens.
  (lsp-file-watch-threshold 5000)
  ;; Completion popups come from corfu, not company.
  (lsp-completion-provider :none)
  :config
  (add-to-list 'lsp-file-watch-ignored-directories "[/\\\\]build\\'"))

;; Snippets: lsp-mode uses these to fill in function arguments.
(use-package yasnippet
  :ensure t
  :hook (prog-mode . yas-minor-mode))

;; Completion popup at point (works with lsp-mode's completion).
(use-package corfu
  :ensure t
  :custom
  (corfu-auto t)              ; pop up while typing, no key needed
  (corfu-auto-delay 0.2)
  (corfu-auto-prefix 2)       ; after 2 characters
  (corfu-cycle t)             ; wrap around at the ends of the list
  (corfu-popupinfo-delay '(0.5 . 0.2))
  :init
  (global-corfu-mode 1)
  (corfu-popupinfo-mode 1))   ; docs beside the selected candidate

(use-package gleam-ts-mode
  :ensure t
  :mode ("\\.gleam\\'" . gleam-ts-mode)
  :config
  ;; Fetch + compile the tree-sitter grammar the first time.
  (unless (treesit-language-available-p 'gleam)
    (gleam-ts-install-grammar)))

(use-package rustic
  :ensure t
  :bind (:map rustic-mode-map
              ("M-j" . lsp-ui-imenu)
              ("M-?" . lsp-find-references)
              ("C-c C-c l" . flycheck-list-errors)
              ("C-c C-c a" . lsp-execute-code-action)
              ("C-c C-c r" . lsp-rename))
  :config
  (setq rustic-lsp-client 'lsp-mode)
  ;; rustic overwrites lsp-rust-analyzer-cargo-watch-command with this,
  ;; so clippy has to be set here, not in lsp-mode.
  (setq rustic-lsp-check-command "clippy")
  (setq rustic-format-on-save t))

(use-package lsp-ui
  :ensure t
  :commands lsp-ui-mode)

;;; Init.el End here
