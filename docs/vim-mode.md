# Vim Mode Reference

Clipora includes a built-in modal Vim editing engine inside its right-hand text editor panel.

## Enabling Vim Mode

1. Press `Ctrl + ,` to open **Settings**.
2. Navigate to **Editor**.
3. Toggle **Enable Vim Mode** to `On`.
*(You can also quickly toggle Vim mode by clicking the `Vim` chip in the editor status bar).*

---

## Modes

| Mode | Entry Key | Description |
|---|---|---|
| **Normal** | `Esc` or `jk` | Navigation, operator commands, motions |
| **Insert** | `i`, `a`, `I`, `A`, `o`, `O` | Regular text typing and insertion |
| **Visual (Char)** | `v` | Character-wise visual selection |
| **Visual Line** | `V` | Line-wise visual selection |
| **Visual Block** | `Ctrl + V` | Rectangular column block selection |
| **Search** | `/` | In-entry forward search |

---

## Motions & Navigation

| Key | Movement |
|---|---|
| `h` / `j` / `k` / `l` | Left / Down / Up / Right |
| `w` / `W` | Next word start |
| `b` / `B` | Previous word start |
| `e` / `E` | End of current / next word |
| `0` | Start of line |
| `$` | End of line |
| `^` | First non-whitespace character of line |
| `gg` | Jump to top of entry |
| `G` | Jump to bottom of entry |
| `f{char}` | Jump forward to character on current line |
| `F{char}` | Jump backward to character on current line |
| `t{char}` | Jump forward until character on current line |
| `T{char}` | Jump backward until character on current line |

---

## Operators & Commands

| Command | Action |
|---|---|
| `i` | Insert at cursor position |
| `a` | Append after cursor position |
| `I` | Insert at first non-blank character of line |
| `A` | Append at end of line |
| `o` / `O` | Open new line below / above and enter Insert mode |
| `x` / `X` | Delete character under cursor / before cursor |
| `dd` | Delete (cut) current line |
| `yy` | Yank (copy) current line |
| `p` | Paste after cursor (from yank buffer or system clipboard) |
| `P` | Paste before cursor |
| `C` | Change to end of line |
| `D` | Delete to end of line |
| `r{char}` | Replace single character under cursor |
| `J` | Join current line with the line below |
| `u` | Undo last change |
| `Ctrl + R` | Redo last undone change |

---

## Text Objects

In Normal mode with operators `c` (change), `d` (delete), or `y` (yank):

- `ciw` / `diw` / `yiw` — Inner word (without whitespace)
- `caw` / `daw` / `yaw` — Around word (including whitespace)
- `ci"` / `di"` / `yi"` — Inside double quotes
- `ci'` / `di'` / `yi'` — Inside single quotes
- `ci(` / `di(` / `yi(` — Inside parentheses (also `ci)`, `cib`)
- `ci[` / `di[` / `yi[` — Inside square brackets
- `ci{` / `di{` / `yi{` — Inside curly braces (also `ciB`)

---

## Search in Entry

1. Press `/` in Normal mode.
2. Type your search query and press `Enter`.
3. Press `n` to jump to next match, or `N` to jump to previous match.
