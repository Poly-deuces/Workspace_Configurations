;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!

(setq ns-use-native-fullscreen nil)

;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
;; (setq user-full-name "John Doe"
;;       user-mail-address "john@doe.com")

;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-symbol-font' -- for symbols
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
(setq doom-theme 'doom-nord-light)
;; Specify both a dark and light theme, like so and Doom will choose which one
;; to load based on your system light/dark setting:
;;
;;   (setq doom-theme '(doom-one   . doom-one-light))   ; (DARK . LIGHT)
;;
;; If you want more pro-active theme switching based on OS light/dark mode, look
;; up the `auto-dark' package.

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type t)

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/org/")

;; Agenda files.  Directory entries are scanned non-recursively, so each
;; subdirectory must be listed explicitly.
(setq org-agenda-files
      '("~/org/to_read/"
        "~/org/todo/trivial/"
        "~/org/todo/default/"))


;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `with-eval-after-load' block, otherwise Doom's defaults may override your
;; settings. E.g.
;;
;;   (with-eval-after-load 'PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look them up).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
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

;; Ghostel: keep the default `semi-char' input mode.  `char' mode sends
;; every key straight to the PTY and overrides Evil's keymaps, so
;; evil-ghostel's PTY-backed operators (dd, cc, x, ...) never run.  Use
;; `C-c M-d' for temporary char mode and `M-RET' to return.
;;
;; Doom's evil-collection integration defaults ESC routing to `evil' even
;; in alt-screen TUIs; restore Ghostel's own `auto' policy so ESC reaches
;; the terminal app there and Evil elsewhere.
(after! evil-collection
  (setq evil-collection-evil-ghostel-escape 'auto))


;; Ghostel: keep the full Doom mode line visible.
;;
;; Doom's :term ghostel module hides the mode line via
;; `mode-line-invisible-mode', and its popup rule hides it again with
;; `:modeline nil'.  Keep both the Evil state and Ghostel input-mode tag
;; visible, including the otherwise unlabelled semi-char mode.

(defun my/ghostel--semi-char-tag ()
  "Return the mode-line tag for Ghostel's default semi-char input mode."
  (propertize ":Semi-char"
              'help-echo "Ghostel semi-char mode (default input mode)"
              'mouse-face 'mode-line-highlight))

(defun my/ghostel--refit-window-later (window buffer)
  "Refit WINDOW's Ghostel terminal after its mode line is restored."
  (when (and (window-live-p window)
             (buffer-live-p buffer)
             (eq (window-buffer window) buffer)
             (fboundp 'ghostel-fit-window))
    (with-selected-window window
      (ghostel-fit-window window))))

(defun my/ghostel--show-mode-line-h ()
  "Show the full Doom mode line in the current Ghostel buffer."
  (when (derived-mode-p 'ghostel-mode)
    (when (bound-and-true-p mode-line-invisible-mode)
      (mode-line-invisible-mode -1))
    ;; Remove a stale local re-enable hook even if the mode variable is nil.
    (remove-hook 'after-change-major-mode-hook
                 #'mode-line-invisible-mode t)
    (unless mode-line-format
      (setq-local mode-line-format (default-value 'mode-line-format)))
    (dolist (win (get-buffer-window-list (current-buffer) nil t))
      (when (eq (window-parameter win 'mode-line-format) 'none)
        (set-window-parameter win 'mode-line-format nil))
      ;; The mode line consumes one row; refit the PTY after redisplay so
      ;; tmux/OpenCode see the correct terminal height.
      (run-at-time 0 nil #'my/ghostel--refit-window-later
                   win (current-buffer)))
    (when (fboundp 'ghostel--mode-line-refresh)
      (ghostel--mode-line-refresh))
    (force-mode-line-update t)))

(defun my/ghostel--mode-line-refresh-a (orig)
  "Add the missing semi-char tag before Ghostel composes its mode line."
  (when (and (derived-mode-p 'ghostel-mode)
             (eq (bound-and-true-p ghostel--input-mode) 'semi-char))
    (setq ghostel--mode-line-tag (my/ghostel--semi-char-tag)))
  (funcall orig))

(defun my/ghostel--keep-mode-line-a (orig &optional arg)
  "Prevent `mode-line-invisible-mode' from hiding Ghostel's mode line."
  (if (not (derived-mode-p 'ghostel-mode))
      (funcall orig arg)
    (cond
     ((or (null arg)
          (eq arg 'toggle)
          (and (numberp arg) (> arg 0)))
      (when mode-line-invisible-mode
        (funcall orig -1))
      nil)
     (t
      (funcall orig arg)))))

;; Doom adds this hook in :term ghostel; remove it for new Ghostel buffers.
(remove-hook 'ghostel-mode-hook #'mode-line-invisible-mode)
(add-hook 'ghostel-mode-hook #'my/ghostel--show-mode-line-h 100)

;; Re-assert visibility if another hook/package tries to enable the hiding mode.
(unless (advice-member-p #'my/ghostel--keep-mode-line-a
                         'mode-line-invisible-mode)
  (advice-add 'mode-line-invisible-mode :around
              #'my/ghostel--keep-mode-line-a))

;; Doom's popup rule hides the mode line in `*doom:ghostel-popup*' windows.
;; A more specific rule is prepended, so it wins over Doom's rule.
(set-popup-rule! "^\\*doom:ghostel-popup"
  :vslot -5 :size 0.35 :select t :modeline t :quit nil :ttl nil)

(after! ghostel
  (setq ghostel-shell (executable-find "zsh"))

  (unless (advice-member-p #'my/ghostel--mode-line-refresh-a
                           'ghostel--mode-line-refresh)
    (advice-add 'ghostel--mode-line-refresh :around
                #'my/ghostel--mode-line-refresh-a))

  ;; Repair buffers/windows that already exist when config is reloaded.
  (dolist (buf (buffer-list))
    (with-current-buffer buf
      (when (derived-mode-p 'ghostel-mode)
        (my/ghostel--show-mode-line-h)))))


;;; MinerU: convert documents to Markdown or Org

(defun my/mineru-convert ()
  "Convert a document to Markdown or Org."
  (interactive)
  (let* ((input (expand-file-name
                 (read-file-name "Source file: " nil
                                 (buffer-file-name) t)))
         (format (completing-read
                  "Output format: " '("md" "org") nil t nil nil "md"))
         (source-dir (file-name-directory input))
         (dir (expand-file-name
               (read-directory-name "Output directory: "
                                    source-dir source-dir)))
         (base (file-name-base input))
         (md (expand-file-name (concat base ".md") dir))
         (org (expand-file-name (concat base ".org") dir))
         (output (if (equal format "org") org md))
         (mineru (executable-find "mineru-kit"))
         (pandoc (and (equal format "org")
                      (executable-find "pandoc"))))
    (unless (file-regular-p input)
      (user-error "Please select a file"))
    (unless mineru
      (user-error "Cannot find mineru-kit"))
    (when (and (equal format "org") (not pandoc))
      (user-error "Cannot find pandoc"))
    (when (or (file-exists-p md)
              (file-exists-p output))
      (user-error "Output file already exists"))
    (make-directory dir t)
    (let ((command
           (concat
            (format "%s parse %s -o %s"
                    (shell-quote-argument mineru)
                    (shell-quote-argument input)
                    (shell-quote-argument md))
            (when (equal format "org")
              (format " && %s %s -f markdown -t org -o %s"
                      (shell-quote-argument pandoc)
                      (shell-quote-argument md)
                      (shell-quote-argument org))))))
      (make-process
       :name "mineru-convert"
       :buffer (generate-new-buffer "*MinerU*")
       :command (list shell-file-name shell-command-switch command)
       :sentinel
       (apply-partially #'my/mineru-finish output)))))

(defun my/mineru-finish (output process _event)
  (when (memq (process-status process) '(exit signal))
    (if (and (zerop (process-exit-status process))
             (file-exists-p output))
        (progn
          (find-file output)
          (when (buffer-live-p (process-buffer process))
            (kill-buffer (process-buffer process)))
          (message "Conversion completed: %s" output))
      (display-buffer (process-buffer process))
      (message "MinerU conversion failed"))))

(map! :leader
      :prefix ("y" . "document")
      :desc "Convert document"
      "c" #'my/mineru-convert)


;;; EWW: open in a right-side popup

(after! eww
  (set-popup-rule! "^\\*eww"
    :side 'right
    :size 0.5
    :select t
    :quit nil
    :ttl nil))


;;; ETAF Markdown Preview (etaf-md)

(let ((etaf-root (expand-file-name "~/.local/share/emacs-taf/etaf"))
      (etaf-md-root (expand-file-name "~/.local/share/emacs-taf/etaf-md")))
  (when (and (file-directory-p etaf-root)
             (file-directory-p etaf-md-root))
    (dolist (pkg '("ecss" "ebox" "etaf" "etaf-media" "etaf-ui" "etaf-doc"))
      (add-to-list 'load-path
                   (expand-file-name pkg (expand-file-name "packages" etaf-root))))
    (add-to-list 'load-path etaf-md-root)
    (autoload 'etaf-md-open "etaf-md" nil t)
    (autoload 'etaf-md-preview "etaf-md" nil t)
    (autoload 'etaf-md-doctor "etaf-md" nil t)))

(after! markdown-mode
  (map! :map markdown-mode-map
        "C-c C-c m" #'etaf-md-preview))


;;; LLM: gptel via Volcengine Ark (OpenAI-compatible API)

(defun my/gptel--ark-api-key ()
  "Return the Volcengine Ark API key.
Uses ARK_API_KEY when set, otherwise reuses the key already configured for
OpenCode's `volcengine-agent-plan' provider so secrets are not duplicated in
this repository."
  (or (getenv "ARK_API_KEY")
      (condition-case nil
          (let* ((file (expand-file-name "~/.config/opencode/opencode.jsonc"))
                 (json (json-parse-string
                        (with-temp-buffer
                          (insert-file-contents file)
                          (buffer-string))
                        :object-type 'hash-table))
                 (settings (gethash "settings"
                                    (gethash "volcengine-agent-plan"
                                             (gethash "providers" json)))))
            (and (hash-table-p settings)
                 (gethash "apiKey" settings)))
        (error nil))))

(defun my/gptel--format-token-count (n)
  "Format token count N with comma thousands separators."
  (let ((digits (number-to-string (truncate (or n 0))))
        (grouped ""))
    (while (> (length digits) 3)
      (setq grouped (concat "," (substring digits -3) grouped)
            digits (substring digits 0 -3)))
    (concat digits grouped)))

(defun my/gptel--token-total (tokens)
  "Return total token count from TOKENS plist (:input :cached :output)."
  (+ (or (plist-get tokens :input) 0)
     (or (plist-get tokens :cached) 0)
     (or (plist-get tokens :output) 0)))

(defun my/gptel--response-metadata (fsm)
  "Show metadata after the response associated with FSM."
  (let* ((info (gptel-fsm-info fsm))
         (beg (plist-get info :position))
         (end (plist-get info :tracking-marker))
         (buffer (marker-buffer beg)))
    (when (and buffer end (eq buffer (marker-buffer end)) (< beg end))
      (with-current-buffer buffer
        (let* ((model (gptel--model-name (plist-get info :model)))
               (tokens (or (plist-get info :tokens-full) (plist-get info :tokens)))
               (count (when tokens
                        (my/gptel--format-token-count (my/gptel--token-total tokens)))))
          (save-excursion
            (save-restriction
              (widen)
              (goto-char end)
              (if gptel-mode
                  (let* ((provider (gptel-backend-name (plist-get info :backend)))
                         (effort (plist-get (plist-get info :data) :reasoning_effort))
                         (session-tokens (or (nth 1 gptel--token-usage) tokens))
                         (session-count
                          (when session-tokens
                            (my/gptel--format-token-count
                             (my/gptel--token-total session-tokens))))
                         (line (format "%s · %s · %s · %s · %s"
                                       model provider
                                       (if (member effort '(nil "")) "default" effort)
                                       (or count "—") (or session-count "—"))))
                    (insert (propertize
                             (concat (unless (bolp) "\n") line)
                             'gptel 'ignore
                             'face 'shadow
                             'front-sticky '(gptel)
                             'rear-nonsticky t))
                    (insert "\n"))
                (let ((overlay (make-overlay beg end buffer t))
                      (usage (if count (concat count " tokens") "tokens unavailable")))
                  (overlay-put overlay 'evaporate t)
                  (overlay-put overlay 'after-string
                               (propertize
                                (concat (unless (bolp) "\n") model " · " usage
                                        (unless (eolp) "\n"))
                                'face 'shadow)))))))))))

(after! gptel
  (setq gptel-model 'deepseek-v4.1-flash-1214
        gptel-backend
        (gptel-make-openai "Volcengine Ark"
          :host "ark.cn-beijing.volces.com"
          :endpoint "/api/plan/v3/chat/completions"
          :stream t
          :key #'my/gptel--ark-api-key
          ;; Per-model parameters can be set like:
          ;; (deepseek-v4.1-flash-1214 :request-params (:reasoning_effort "high"))
          :models '(ark-code-latest
                    deepseek-v4-flash
                    deepseek-v4-pro
                    deepseek-v4.1-flash-1214
                    deepseek-v4.1-flash-economy
                    doubao-seed-2.1-lite
                    doubao-seed-2.1-pro
                    kimi-k3.1-pro)))
  (remove-hook 'gptel-post-response-functions #'my/gptel--response-metadata)
  (advice-add 'gptel--handle-post-insert :after #'my/gptel--response-metadata))


;;; gptel-agent: agent mode for gptel (autonomous tool use, sub-agents)
(use-package! gptel-agent
  :after gptel
  :config
  (gptel-agent-update))


;;; RSS: elfeed via FreshRSS (Fever API, reached through an SSH tunnel)

(use-package! elfeed-protocol
  :after elfeed
  :init
  (setq elfeed-feeds
        '(("fever+http://Schwa@localhost:8080"
           :api-url "http://localhost:8080/api/fever.php"
           :use-authinfo t))
        ;; FreshRSS works best with unread-only incremental fetches.
        elfeed-protocol-fever-update-unread-only t)
  :config
  (setq elfeed-protocol-enabled-protocols '(fever))
  (elfeed-protocol-enable))

(after! elfeed-search
  (require 'dom)

  (defun my/elfeed-apply-rss-brief (entry body)
    "Import the server's RSS Brief header from BODY into ENTRY."
    (let ((case-fold-search nil))
      (when (and (stringp body)
                 (libxml-available-p)
                 (string-prefix-p "<p class=\"rss-brief\" data-tags=\"" body)
                 (string-match "</p>" body))
        (let* ((header (substring body 0 (match-end 0)))
               (paragraph (with-temp-buffer
                            (insert header)
                            (dom-by-tag (libxml-parse-html-region (point-min) (point-max)) 'p)))
               (tags (split-string (or (dom-attr (car paragraph) 'data-tags) "") "," t))
               (excerpt (car (dom-by-tag (car paragraph) 'span))))
          (dolist (tag tags)
            (when (member tag '("llm-go" "llm-linux" "llm-containers" "llm-network"
                                "llm-monitoring" "llm-ai" "llm-dev" "llm-rss"
                                "llm-release" "llm-personal"))
              (cl-pushnew (intern tag) (elfeed-entry-tags entry))))
          (when excerpt
            (setf (elfeed-meta entry :rss-brief) (string-trim (dom-texts excerpt " "))))))))

  (defun my/elfeed-parse-rss-brief (protocol _item entry)
    "Import the server's RSS Brief header from a Fever article."
    (when (eq protocol :fever)
      (let ((content (elfeed-entry-content entry)))
        (my/elfeed-apply-rss-brief
         entry
         (cond ((stringp content) content)
               ((elfeed-ref-p content) (elfeed-deref content)))))))

  (defun my/elfeed-print-rss-brief (entry)
    "Print the article and its server-provided excerpt on the same row."
    (let* ((brief (elfeed-meta entry :rss-brief))
           (elfeed-search-title-max-width (if (string-empty-p (or brief ""))
                                              elfeed-search-title-max-width
                                            (min elfeed-search-title-max-width 38))))
      (elfeed-search-print-entry--default entry)
      (unless (string-empty-p (or brief ""))
        (insert "  " (propertize brief 'face 'shadow 'help-echo brief)))))

  (add-hook 'elfeed-new-entry-parse-hook #'my/elfeed-parse-rss-brief)
  (setq elfeed-search-print-entry-function #'my/elfeed-print-rss-brief))

;; Emacs 32 can repeatedly retry partial cursor rows in try_scrolling.
(defun my/elfeed-recenter-on-scroll ()
  "Recenter when point leaves the Elfeed article window."
  (setq-local scroll-conservatively 0))

(add-hook 'elfeed-show-mode-hook #'my/elfeed-recenter-on-scroll)

;; Org 10: edit TeX in place and update its preview while typing.
(when (locate-library "org-latex-preview")
  ;; This TeX Live install does not include mylatexformat.
  (setq org-latex-preview-process-precompile nil
        org-latex-preview-mode-display-live t)
  (add-hook 'org-mode-hook #'org-latex-preview-mode)
  ;; Org 10 runs org-load-hook before its core libraries finish loading.
  (defvar doom-org10-init-hook nil)
  (dolist (function (copy-sequence org-load-hook))
    (when (and (symbolp function)
               (string-prefix-p "+org-init-" (symbol-name function)))
      (remove-hook 'org-load-hook function)
      (add-hook 'doom-org10-init-hook function t)))
  (with-eval-after-load 'org
    (run-hooks 'doom-org10-init-hook))
  (with-eval-after-load 'org-latex-preview
    ;; Doom's action on Org headings still calls this Org 9.8 helper.
    (unless (fboundp 'org--latex-preview-region)
      (defun org--latex-preview-region (beg end)
        (org-latex-preview--preview-region org-latex-preview-process-default beg end)))))
