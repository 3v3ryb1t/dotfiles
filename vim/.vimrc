set number              " line numbrs
set relativenumber      " relative nums (easier j/k movement)
set history=1000        " keep more commands in history
set undolevels=1000     " deeper undo depth (u)
set title               " show filename in terminal title
set mouse=a             " mouse support (scroll, selection, etc)

syntax on               " syntax hlight
set t_Co=256            " 256 colors for terminal
set cursorline          " highlight current line
set showmatch           " show matching brackets

set tabstop=4           " tab width = 4 spaces
set shiftwidth=4        " indent size for >> and << 
set softtabstop=4       " spaces when hittin tab
set expandtab           " turn tabs into spaces (python style)
set autoindent          " auto indentation
set smartindent         " smart indent for curly braces

set hlsearch            " highlight search results
set incsearch           " search on the fly while typin
set ignorecase          " ignore case when searchin...
set smartcase           " ...until i use uppercase

set encoding=utf-8      " default enc
set fileencodings=utf-8,cp1251,koi8-r  " read older encodings too
set noswapfile          " dont spawn annoying .swp files everywhere
set nobackup            " dont backup on save

" no jumps for signs
set signcolumn=yes

" hotkeys
nnoremap <Esc><Space> :noh<CR>
nnoremap <Tab> :tabnext<CR>
nnoremap <S-Tab> :tabprevious<CR>


" ==== AUTOCLOSE BRACKETS AND QUOTES

" sam line autoclose
inoremap ( ()<Left>
inoremap [ []<Left>
inoremap " ""<Left>
inoremap ' ''<Left>

" smart autoclose with NL and indentation
" when pressed '{' then 'Enter', Vim will space the bracket and make indent
inoremap { {}<Left>
inoremap {<CR> {<CR>}<Esc>O



" move viminfo history out of home root to cache
set viminfofile=$HOME/.cache/viminfo

" no tab2space conversion in make files
autocmd FileType make set noexpandtab   


" ===============INIT PATHS FOR DOTFILES
" make vim look for files in dotfiels
set packpath^=$HOME/dotfiles/vim/.vim
set runtimepath^=$HOME/dotfiles/vim/.vim
let g:netrw_home = $XDG_CACHE_HOME . '/vim'

" scan for native packages if paths have changed
packloadall


" RUST ANALYZER
if executable('rust-analyzer')
    au User lsp_setup call lsp#register_server({
        \ 'name': 'rust-analyzer',
        \ 'cmd': {server_info->['rust-analyzer']},
        \ 'allowlist': ['rust'],
        \ })
endif


" TS/JS LANGUAGE SERVER
if executable('typescript-language-server')
    au User lsp_setup call lsp#register_server({
        \ 'name': 'typescript-language-server',
        \ 'cmd': {server_info->[&shell, &shellcmdflag, 'typescript-language-server --stdio']},
        \ 'root_uri': {server_info->lsp#utils#path_to_uri(
        \     !empty(lsp#utils#find_nearest_parent_file_directory(lsp#utils#get_buffer_path(), ['package.json', 'tsconfig.json', 'jsconfig.json', '.git']))
        \     ? lsp#utils#find_nearest_parent_file_directory(lsp#utils#get_buffer_path(), ['package.json', 'tsconfig.json', 'jsconfig.json', '.git'])
        \     : expand('%:p:h')
        \ )},
        \ 'allowlist': ['javascript', 'javascriptreact', 'typescript', 'typescriptreact'],
        \ })
endif



" HTML LANGUAGE SERVER (MANUAL CONFIG)
function! s:html_capabilities() abort
    let l:caps = lsp#default_get_supported_capabilities({})
    let l:caps['textDocument']['completion']['completionItem']['snippetSupport'] = v:true
    return l:caps
endfunction

if executable(expand('~/.local/share/vim-lsp-settings/servers/vscode-html-language-server/vscode-html-language-server'))
    au User lsp_setup call lsp#register_server({
        \ 'name': 'vscode-html-language-server',
        \ 'cmd': {server_info->[expand('~/.local/share/vim-lsp-settings/servers/vscode-html-language-server/vscode-html-language-server'), '--stdio']},
        \ 'root_uri': {server_info->lsp#utils#path_to_uri(
        \     !empty(lsp#utils#find_nearest_parent_file_directory(lsp#utils#get_buffer_path(), ['.git', 'package.json']))
        \     ? lsp#utils#find_nearest_parent_file_directory(lsp#utils#get_buffer_path(), ['.git', 'package.json'])
        \     : expand('%:p:h')
        \ )},
        \ 'allowlist': ['html'],
        \ 'capabilities': s:html_capabilities(),
        \ 'initialization_options': {'embeddedLanguages': {'css': v:true, 'javascript': v:true}, 'provideFormatter': v:true},
        \ })
endif
" autoclose tags
let g:closetag_filenames = '*.html,*.xhtml,*.phtml'
let g:closetag_xhtml_filenames = '*.xhtml,*.jsx,*.tsx'
let g:closetag_filetypes = 'html,xhtml,phtml'
let g:closetag_emptyTags_caseSensitive = 1
let g:closetag_shortcut = '>'


" ==== AUTOMATIC UV/.VENV INTERPOLATION WITH AUTO-LOAD
function! s:activate_local_venv() abort
    " find .venv in parent dirs relative to the open file
    let l:venv_path = finddir('.venv', expand('%:p:h') . ';')
    if l:venv_path != ''
        let l:abs_venv = fnamemodify(l:venv_path, ':p')
        " $PATH replacement for .venv to be used by pylsp
        let $PATH = l:abs_venv . 'bin:' . $PATH
        let $VIRTUAL_ENV = l:abs_venv
        
        " make jedi use .project .venv
        let $JEDI_ENVIRONMENT = l:abs_venv
        " attempt to make it work faster
        let $PYLSP_JEDI_COMPLETION_EAGER = '1'
    endif
endfunction

augroup VenvActivation
    autocmd!
    " triggered on any python file opened before starting LSP
    autocmd BufNewFile,BufRead *.py call s:activate_local_venv()
augroup END









" ================INSTANT AUTOCOMPLETION POPUPS
" Allow popups
let g:asyncomplete_auto_popup = 1

" Forbid asyncomplete to reset windows display params
let g:asyncomplete_auto_completeopt = 0

" menu params:
" menuone — show even for single option
" noinsert — don't paste text automtically
" noselect — don't select 1st str until tab is pressed
set completeopt=menuone,noinsert,noselect

" Close docs window when out of insert mode
autocmd InsertLeave,CompleteDone * if pumvisible() == 0 | pclose | endif

" Menu navigation using Tab and Shift+Tab
inoremap <expr> <Tab>   pumvisible() ? "\<C-n>" : "\<Tab>"
inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<S-Tab>"

" Select the hint using Выбор  Enter
inoremap <expr> <cr>    pumvisible() ? asyncomplete#close_popup() . "\<cr>" : "\<cr>"



" ============VIM-LSP BINDING and HOTKEYS

function! s:on_lsp_buffer_enabled() abort
    " enable icons to the left from line numbers
    setlocal signcolumn=yes 
    
    " !!!!: disable omnifunc=lsp#complete, for asyncomplete to work while typing
    " If omnifunc is kept here, asynccomplete won't work
    
    " navi hotkeys:
    nmap <buffer> gd <plug>(lsp-definition)
    nmap <buffer> gr <plug>(lsp-references)
    nmap <buffer> gi <plug>(lsp-implementation)
    nmap <buffer> gt <plug>(lsp-type-definition)
    nmap <buffer> <f2> <plug>(lsp-rename)
    nmap <buffer> [g <plug>(lsp-previous-diagnostic)
    nmap <buffer> ]g <plug>(lsp-next-diagnostic)
    nmap <buffer> K <plug>(lsp-hover)
    nmap <buffer> <Space>ca <plug>(lsp-code-action-float)
    
    " format on save only for specific filetypes
    if index(['go', 'rust', 'python'], &filetype) >= 0
        autocmd BufWritePre <buffer> LspDocumentFormatSync
    endif
endfunction

augroup lsp_install
    autocmd!
    " enable hotkeys when lsp has connected to the file
    autocmd User lsp_buffer_enabled call s:on_lsp_buffer_enabled()
augroup END

" enable erorrs visual
let g:lsp_diagnostics_enabled = 1
let g:lsp_diagnostics_echo_cursor = 1
let g:lsp_diagnostics_highlights_enabled = 1
let g:lsp_diagnostics_signs_enabled = 1

" show code actions menu floating
let g:lsp_code_action_ui = 'float'


" ====== LSP RESTART
function! s:async_lsp_restart() abort
    " stop server
    execute 'LspStopServer'
    
    " wait for 200 ms and reopen the file
    call timer_start(200, {-> execute('edit')})
endfunction

" iregister the command bound to the func
command! LspRestart call s:async_lsp_restart()




" ============MENU COLORS FOR AUTOMPLTE

" Pmenu — menu line: dark grey background, light grey text
highlight Pmenu ctermfg=251 ctermbg=236

" PmenuSel — selected line: white text, blue background
highlight PmenuSel ctermfg=15 ctermbg=33

" PmenuSbar — scrollbar: grey background
highlight PmenuSbar ctermbg=240

" PmenuThumb — scrollbar slider: light grey
highlight PmenuThumb ctermbg=247




" ============INTERACTIVE FILE SEARCH (FZF + RG) 
let g:fzf_layout = { 'window': { 'width': 0.9, 'height': 0.8, 'border': 'rounded' } }


" Hotkeys
nnoremap <Space>fg :Rg<CR>
nnoremap <Space>t :botright terminal<CR>
tnoremap <C-x> <C-\><C-n>:bd!<CR>
function! s:fzf_current_dir() abort
    let l:dir = expand('%:p:h')
    if empty(l:dir) || !isdirectory(l:dir)
        let l:dir = getcwd()
    endif
    execute 'Files ' . fnameescape(l:dir)
endfunction
nnoremap <C-p> :call <SID>fzf_current_dir()<CR>

set hidden
nnoremap <Space>b :Buffers<CR>

" Cheap and simple file jumps
nnoremap <leader>h1 'A
nnoremap <leader>h2 'B
nnoremap <leader>h3 'C
