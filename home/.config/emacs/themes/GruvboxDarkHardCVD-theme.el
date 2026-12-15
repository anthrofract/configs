;;; GruvboxDarkHardCVD-theme.el --- GruvboxDarkHardCVD for Emacs -*- lexical-binding: t; -*-

(require 'modus-themes)

(defconst gruvbox-dark-hard-cvd-palette
  (modus-themes-generate-palette
   '((bg-main "#1b1b1b") (bg-dim "#322d2a") (bg-alt "#3a3430")
     (bg-active "#403833") (bg-inactive "#181513") (border "#665c54")
     (fg-main "#ebdbb2") (fg-dim "#928374") (fg-alt "#e9d29b")
     (bg-hl-line "#241f1c")

     (red "#cf4a40") (red-warmer "#ff643b") (red-faint "#e9a996")
     (green "#75a255") (green-cooler "#a1be6c") (green-faint "#98b980")
     (yellow "#ffd25b") (blue "#83a598") (blue-cooler "#9cc1b3")
     (magenta "#b16286") (magenta-cooler "#d3869b") (cyan "#60d3d6")
     (operator "#c78f97")

     (bg-added "#202d07") (bg-removed "#621e22")
     (bg-changed "#2a3a57") (bg-changed-refine "#3a4a67")

     (fg-term-black "#161616") (fg-term-white "#a89984")
     (fg-term-yellow "#f1b63e") (fg-term-blue "#458588") (fg-term-cyan "#44b6b9"))
   'warm modus-themes-vivendi-palette
   '((fringe bg-main) (cursor fg-main)
     (bg-line-number-inactive bg-main) (fg-line-number-inactive border)
     (bg-line-number-active bg-hl-line) (fg-line-number-active fg-main)
     (bg-mode-line-active bg-dim) (bg-mode-line-inactive bg-dim)
     (border-mode-line-active bg-dim) (border-mode-line-inactive bg-dim)
     (bg-region bg-active) (fg-region unspecified)
     (bg-completion bg-active) (bg-hover bg-active) (bg-hover-secondary bg-alt)
     (bg-search-current red-warmer) (fg-search-current bg-main)
     (bg-search-lazy fg-alt) (fg-search-lazy bg-main)

     ;; Match Neovim's Tree-sitter highlights
     (keyword magenta) (preprocessor magenta) (builtin red-warmer)
     (constant red-warmer) (number red-warmer) (type yellow)
     (fnname blue) (fnname-call blue) (name blue) (identifier red)
     (variable fg-main) (variable-use fg-main) (property cyan) (property-use cyan)
     (string green) (docstring green-faint) (comment fg-dim)
     (punctuation fg-dim) (bracket fg-dim) (delimiter fg-dim)
     (rx-construct magenta-cooler) (rx-backslash red-faint)
     (err red) (warning yellow) (info blue) (fg-prompt cyan)
     (fg-link blue) (underline-link blue) (fg-link-symbolic cyan)
     (fg-heading-0 cyan) (fg-heading-1 cyan) (fg-heading-2 blue)
     (fg-heading-3 green) (fg-heading-4 yellow) (fg-heading-5 magenta)
     (fg-heading-6 red-warmer) (fg-heading-7 red) (fg-heading-8 red-faint)

     ;; Ghostty's ANSI palette uses darker colors for the normal variants
     (bg-term-black fg-term-black) (bg-term-white fg-term-white)
     (fg-term-black-bright fg-dim) (bg-term-black-bright fg-dim)
     (bg-term-yellow fg-term-yellow) (fg-term-yellow-bright yellow) (bg-term-yellow-bright yellow)
     (bg-term-blue fg-term-blue) (fg-term-blue-bright blue) (bg-term-blue-bright blue)
     (bg-term-cyan fg-term-cyan) (fg-term-cyan-bright cyan) (bg-term-cyan-bright cyan))))

(modus-themes-theme
 'GruvboxDarkHardCVD 'gruvbox "Gruvbox Dark Hard with red-green color vision adjustments."
 'dark 'gruvbox-dark-hard-cvd-palette nil nil)
