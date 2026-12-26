# pairs.vim

A minimal, dependency-free auto-pairs plugin for Vim, ported from my Neovim config (`pure/pairs.lua`).

That's it — use it if you like it.

## Mappings

`|` is the cursor.

| Key | Mode | Action |
|---|---|---|
| `(` `[` `{` | i | Insert the pair, cursor in the middle: `(\|)` |
| `)` `]` `}` | i | Step over the closer when it is already there |
| `"` `'` `` ` `` | i | Both of the above; `'` stays single after a letter (`don't`) |
| `<BS>` | i | Between an empty pair, delete both sides |
| `<CR>` | i | Between brackets, open an indented block |
| `dl` | n | Delete the character under the cursor and its pair |

Accepting a completion that brings its own closer does not leave it doubled.

`<>` is not paired on purpose: it gets in the way of `a < b`.

### Your own `<CR>` mapping

`<CR>` is only mapped when nothing else maps it. To keep yours, make it type `<C-r>=PairsEnter()<CR>`:

```vim
inoremap <expr> <CR> pumvisible() ? "\<C-y>" : "\<C-r>=PairsEnter()\<CR>"
```

## Installation

### [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug 'MiaSchionato/pairs.vim'
```

### Vim native packages (Vim 8+)

```sh
git clone https://github.com/MiaSchionato/pairs.vim.git ~/.vim/pack/plugins/start/pairs.vim
```

Loads automatically — set `let g:pairs_no_mappings = 1` if you want to bind the functions yourself.
