; Replaces vim-matchup's after/queries/markdown_inline/matchup.scm (no `extends`: the first such file
; in the runtimepath is the base query, and the config dir comes first). Same matches, but each pair is
; written as two anchored patterns (open / close) instead of one pattern with two sibling delimiters:
; compiling the plugin's version took ~430 ms (the `code_span` pattern alone ~300 ms) on the first
; markdown buffer of every session; this one compiles in a few ms. matchup groups open/close by the
; @scope node, so splitting the patterns does not change behaviour. Same fix as in ~/.config/nvim (LazyVim).

; inline code `
(code_span . (code_span_delimiter) @open.code) @scope.code
(code_span (code_span_delimiter) @close.code .) @scope.code

; emphasis (italic, *...* / _..._)
(emphasis . (emphasis_delimiter) @open.emphasis) @scope.emphasis
(emphasis (emphasis_delimiter) @close.emphasis .) @scope.emphasis

; strong emphasis (bold, **...** / __...__)
(strong_emphasis . (emphasis_delimiter) @open.strong . (emphasis_delimiter) @open.strong) @scope.strong
(strong_emphasis (emphasis_delimiter) @close.strong . (emphasis_delimiter) @close.strong .) @scope.strong

; strikethrough (~~...~~)
(strikethrough . (emphasis_delimiter) @open.strikethrough) @scope.strikethrough
(strikethrough (emphasis_delimiter) @close.strikethrough .) @scope.strikethrough
