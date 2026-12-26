" =============================================================================
"  pairs.vim
" =============================================================================
"  Minimal, dependency-free auto-pairs plugin for Vim, ported from my Neovim
"  config (pure/pairs.lua).  | is the cursor.
"
"  Mappings (disable with let g:pairs_no_mappings = 1):
"    ( [ {   (Insert)  insert the pair, cursor in the middle: (|)
"    ) ] }   (Insert)  step over the closer when it is already there
"    " ' `   (Insert)  both of the above; ' stays single after a letter (don't)
"    <BS>    (Insert)  between an empty pair, delete both sides
"    <CR>    (Insert)  between brackets, open an indented block
"    dl      (Normal)  delete the character under the cursor and its pair
"
"  <CR> is only mapped when nothing else maps it. To use it inside your own
"  <CR> mapping, make it type <C-r>=PairsEnter()<CR>.

if exists('g:loaded_pairs')
  finish
endif
let g:loaded_pairs = 1

let s:brackets = {'(': ')', '[': ']', '{': '}'}
let s:quotes = ['"', "'", '`']

let s:opener_of = {}
for [s:open, s:close] in items(s:brackets)
  let s:opener_of[s:close] = s:open
endfor

" <C-g>U keeps the cursor move inside the same undo step, so u and . treat the
" whole insert as one change
let s:left = "\<C-g>U\<Left>"
let s:right = "\<C-g>U\<Right>"

" -----------------------------------------------------------------------------
"  Helpers
" -----------------------------------------------------------------------------
" Characters right before and right after the Insert mode cursor ('' at an edge)
function! s:prev_char() abort
  return matchstr(strpart(getline('.'), 0, col('.') - 1), '.$')
endfunction

function! s:next_char() abort
  return matchstr(strpart(getline('.'), col('.') - 1), '^.')
endfunction

function! s:between_brackets() abort
  return get(s:brackets, s:prev_char(), '-') ==# s:next_char()
endfunction

function! s:between_quotes() abort
  let l:prev = s:prev_char()
  return index(s:quotes, l:prev) != -1 && l:prev ==# s:next_char()
endfunction

" -----------------------------------------------------------------------------
"  Insert mode: each function returns the keys to type
" -----------------------------------------------------------------------------
function! PairsOpen(open) abort
  return a:open . s:brackets[a:open] . s:left
endfunction

function! PairsClose(close) abort
  return s:next_char() ==# a:close ? s:right : a:close
endfunction

function! PairsQuote(quote) abort
  if s:next_char() ==# a:quote
    return s:right
  endif
  " An apostrophe, not a quote: don't, d'água, é'
  if a:quote ==# "'" && s:prev_char() =~# '[[:alnum:]]\|[^\x00-\x7F]'
    return a:quote
  endif
  return a:quote . a:quote . s:left
endfunction

function! PairsBackspace() abort
  return s:between_brackets() || s:between_quotes() ? "\<BS>\<Del>" : "\<BS>"
endfunction

" {|} becomes three lines, with the cursor on the indented middle one: break the
" line, align the closer with the opener's line, then open a line above it
function! PairsEnter() abort
  return s:between_brackets() ? "\<CR>\<C-r>=PairsAlignCloser()\<CR>\<C-o>O" : "\<CR>"
endfunction

function! PairsAlignCloser() abort
  let l:indent = matchstr(getline(line('.') - 1), '^\s*')
  call setline('.', l:indent . substitute(getline('.'), '^\s*', '', ''))
  return ''
endfunction

" -----------------------------------------------------------------------------
"  Completion
" -----------------------------------------------------------------------------
" A completion may bring its own closers: accepting 'getcwd()' inside (|) must
" keep the outer ), but accepting 'foo)' there must not leave 'foo))'. Drops
" the closers after the cursor that the word already typed, unless an opener
" before the word still needs them.
function! s:drop_repeated_closers() abort
  let l:word = get(v:completed_item, 'word', '')
  let l:line = getline('.')
  let l:before = strpart(l:line, 0, col('.') - 1)
  let l:after = strpart(l:line, col('.') - 1)
  let l:start = strlen(l:before) - strlen(l:word)
  if empty(l:word) || l:start < 0 || strpart(l:before, l:start) !=# l:word
    return
  endif

  let l:closers = matchstr(l:after, '^[])}]\+')
  while !empty(l:closers) && strpart(l:word, strlen(l:word) - strlen(l:closers)) !=# l:closers
    let l:closers = strpart(l:closers, 0, strlen(l:closers) - 1)
  endwhile
  if empty(l:closers)
    return
  endif

  " Closers the word has in excess of its own openers: 'foo)' has one,
  " 'getcwd()' has none. Only those repeat what is after the cursor.
  let l:drop = 0
  for l:close in split(l:closers, '\zs')
    if count(l:word, l:close) - count(l:word, s:opener_of[l:close])
          \ <= count(strpart(l:closers, 0, l:drop), l:close)
      break
    endif
    let l:drop += 1
  endfor
  if l:drop > 0
    call setline('.', l:before . strpart(l:after, l:drop))
  endif
endfunction

augroup PairsPlugin
  autocmd!
  autocmd CompleteDone * call s:drop_repeated_closers()
augroup END

" -----------------------------------------------------------------------------
"  Normal mode
" -----------------------------------------------------------------------------
" Position [line, col] of the pair of the character under the cursor, or [0, 0]
function! s:find_partner(char) abort
  if has_key(s:brackets, a:char)
    return searchpairpos('\V' . a:char, '', '\V' . s:brackets[a:char], 'nW')
  elseif has_key(s:opener_of, a:char)
    return searchpairpos('\V' . s:opener_of[a:char], '', '\V' . a:char, 'bnW')
  elseif index(s:quotes, a:char) == -1
    return [0, 0]
  endif

  " Quotes open and close with the same character: pair them up from the start
  " of the line, skipping escaped ones
  let l:line = getline('.')
  let l:cols = []
  let l:i = 0
  while l:i < strlen(l:line)
    if l:line[l:i] ==# '\'
      let l:i += 1
    elseif l:line[l:i] ==# a:char
      call add(l:cols, l:i + 1)
    endif
    let l:i += 1
  endwhile
  let l:at = index(l:cols, col('.'))
  if l:at == -1
    return [0, 0]
  endif
  let l:other = l:at % 2 == 0 ? l:at + 1 : l:at - 1
  return l:other < len(l:cols) ? [line('.'), l:cols[l:other]] : [0, 0]
endfunction

function! s:delete_at(lnum, col) abort
  let l:line = getline(a:lnum)
  call setline(a:lnum, strpart(l:line, 0, a:col - 1) . strpart(l:line, a:col))
endfunction

function! PairsDelete() abort
  let l:here = [line('.'), col('.')]
  let l:partner = s:find_partner(matchstr(getline('.'), '.', col('.') - 1))
  if l:partner[0] == 0
    execute 'normal! ' . v:count1 . 'x'
    return
  endif
  " The later one first, so the column of the other does not move
  let l:partner_first = l:partner[0] < l:here[0]
        \ || (l:partner[0] == l:here[0] && l:partner[1] < l:here[1])
  for l:pos in l:partner_first ? [l:here, l:partner] : [l:partner, l:here]
    call s:delete_at(l:pos[0], l:pos[1])
  endfor
  let l:shift = l:partner_first && l:partner[0] == l:here[0] ? 1 : 0
  call cursor(l:here[0], l:here[1] - l:shift)
endfunction

" -----------------------------------------------------------------------------
"  Default mappings
" -----------------------------------------------------------------------------
" <C-r>= and not <expr>: Vim may evaluate an <expr> mapping before the keys typed
" just before it are in the line (macros, fast typing), so the function would see
" the wrong characters around the cursor
if !get(g:, 'pairs_no_mappings', 0)
  for [s:open, s:close] in items(s:brackets)
    execute printf('inoremap <silent> %s <C-r>=PairsOpen(%s)<CR>', s:open, string(s:open))
    execute printf('inoremap <silent> %s <C-r>=PairsClose(%s)<CR>', s:close, string(s:close))
  endfor
  for s:quote in s:quotes
    execute printf('inoremap <silent> %s <C-r>=PairsQuote(%s)<CR>', s:quote, string(s:quote))
  endfor
  inoremap <silent> <BS> <C-r>=PairsBackspace()<CR>
  if empty(maparg('<CR>', 'i'))
    inoremap <silent> <CR> <C-r>=PairsEnter()<CR>
  endif
  nnoremap <silent> dl :<C-u>call PairsDelete()<CR>
endif
