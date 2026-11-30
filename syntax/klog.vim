if exists('b:current_syntax') | finish | endif

syntax match klogDate     /^\d\{4}[-/]\d\d[-/]\d\d/
syntax match klogShould   /(\s*-\?\d\+h\%(\d\+m\)\?!\s*)/
syntax match klogRange    /\<<\?\d\{1,2}:\d\d\%(am\|pm\)\?>\?\s*-\s*\%(\d\{1,2}:\d\d\%(am\|pm\)\?>\?\|?\+\)/
syntax match klogDuration /\%(^\s\+\)\@<=[-+]\?\%(\d\+h\%(\d\+m\)\?\|\d\+m\)\>/
syntax match klogTag      /#[[:alnum:]_äöüÄÖÜß]\+\%(=\%("[^"]*"\|'[^']*'\|[^[:space:]]*\)\)\?/

highlight default link klogDate     Title
highlight default link klogShould   Special
highlight default link klogRange    Number
highlight default link klogDuration Number
highlight default link klogTag      Identifier

let b:current_syntax = 'klog'
