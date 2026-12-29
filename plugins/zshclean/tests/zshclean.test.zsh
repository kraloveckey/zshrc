#!/usr/bin/env zsh
# Tests for zshclean. Each one gets a new temporary home and never touches yours.
# Run: zsh tests/zshclean.test.zsh

emulate zsh
setopt extended_glob

plugin=${0:A:h:h}/zshclean.plugin.zsh
root=$(mktemp -d) || exit 1
root=${root:A}
typeset -i passed=0 failed=0 number=0

# Makes a new home in $home and a folder outside of it in $outside.
fresh() {
  (( number += 1 ))
  home=${root:?}/$number/home outside=${root:?}/$number/outside
  mkdir -p "$home" "$outside" && cd "$home" || exit 1
  mkdir -p .cache/app .cache/keep Library/{Caches/app,Logs/app} .Trash/dir \
    .local/share/Trash/files .local/state/nvim/swap .ssh Documents
  local file
  for file in .cache/app/file .cache/keep/file ".Trash/with space" .local/share/Trash/files/old \
    .zsh_history .zshrc .ssh/id .zcompdump-host .zshrc.zwc \
    .local/state/nvim/swap/{new,old}.swp "$outside/precious"; do
    print data > "$file"
  done
  touch -t 202001010000 .local/state/nvim/swap/old.swp
}

# run [setting ...] -- [option ...]: sets out and code
run() {
  local -a settings
  while [[ $1 != -- ]]; do settings+=("$1"); shift; done
  shift
  out=$(HOME=$home zsh -fc 'source "$1"; eval "$2"; shift 2; zshclean "$@"' \
    zsh "$plugin" "${(F)settings}" "$@" </dev/null 2>&1)
  code=$?
}

check() {
  if eval "$2"; then
    (( passed += 1 )); print -r -- "ok    $1"
  else
    (( failed += 1 )); print -r -- "FAIL  $1 (exit $code)"; print -r -- "$out" | sed 's/^/      /'
  fi
}

fresh; run -- --dry-run --all
check 'dry run removes nothing' '(( code == 0 )) && [[ -e .zcompdump-host && -e .cache/app/file ]]'
fresh; run --
check 'no terminal and no --yes: refuses' '(( code == 2 )) && [[ -e .zcompdump-host ]]'
fresh; run -- --help
check 'help removes nothing' '(( code == 0 )) && [[ -e .zcompdump-host && $out == *Usage:* ]]'
fresh; run -- --yes --wrong
check 'an unknown option removes nothing' '(( code == 2 )) && [[ -e .zcompdump-host ]]'
fresh; run -- --yes --group nope
check 'an unknown group removes nothing' '(( code == 2 )) && [[ -e .zcompdump-host ]]'
fresh; run -- --yes --group
check '--group without a name' '(( code == 2 )) && [[ -e .zcompdump-host ]]'

fresh; run -- --yes
check 'default groups are cleaned' '(( code == 0 )) && [[ ! -e .zcompdump-host && ! -e .zshrc.zwc ]]'
check 'caches, Trash and history stay' '[[ -e .cache/app/file && -e .zsh_history && -e ".Trash/with space" ]]'
check 'only old swap files are removed' '[[ ! -e .local/state/nvim/swap/old.swp && -e .local/state/nvim/swap/new.swp ]]'

fresh; run -- --yes --all
check '--all cleans caches, keeps history' '(( code == 0 )) && [[ ! -e .cache/app && -d .cache && -e .zsh_history ]]'
check 'personal files stay' '[[ -e .zshrc && -e .ssh/id && -d Documents ]]'
fresh; run -- --yes --group=history
check 'history only when asked' '[[ ! -e .zsh_history && -e .zcompdump-host ]]'
fresh; run OSTYPE=darwin27 -- --yes -g trash,logs
check 'macOS Trash and logs' '(( code == 0 )) && [[ ! -e ".Trash/with space" && ! -e .Trash/dir && ! -e Library/Logs/app && -d .Trash ]]'
fresh; run OSTYPE=linux-gnu -- --yes -g trash
check 'Linux Trash' '[[ ! -e .local/share/Trash/files/old && -e ".Trash/with space" ]]'

fresh; run 'ZSHCLEAN_EXCLUDE=(.cache/keep)' -- --yes -g caches
check 'ZSHCLEAN_EXCLUDE is kept' '[[ -e .cache/keep/file && ! -e .cache/app ]]'
fresh; print data > extra.tmp; run "ZSHCLEAN_EXTRA=('*.tmp')" -- --yes
check 'ZSHCLEAN_EXTRA is cleaned' '[[ ! -e extra.tmp ]]'
fresh; run "ZSHCLEAN_EXTRA=(Documents .ssh '.ssh/*' ../outside/precious ${(q)outside}/precious '.cache/../../outside/*')" -- --yes -g extra
check 'protected and outside files stay' '[[ -d Documents && -e .ssh/id && -e $outside/precious ]]'

fresh; mv .cache old-cache; ln -s "$outside" .cache; run -- --yes -g caches
check 'a linked folder is not followed' '[[ -e $outside/precious && -L .cache ]]'
fresh; ln -s "$outside" .cache/link; run -- --yes -g caches
check 'a link is removed, not its target' '[[ -e $outside/precious && ! -L .cache/link ]]'

fresh; run "ZSHCLEAN_LOG=${(q)outside}/log" -- --yes
check 'the log lists removed files' '[[ "$(<$outside/log)" == *removed*.zcompdump-host* ]]'
fresh; run "ZSHCLEAN_LOG=${(q)outside}/none/log" -- --yes
check 'no log, no cleaning' '(( code == 1 )) && [[ -e .zcompdump-host ]]'

fresh; run HOME=/ -- --yes --dry-run
check 'HOME=/ is refused' '(( code == 2 ))'
fresh; run HOME= -- --yes --dry-run
check 'an empty HOME is refused' '(( code == 2 ))'
fresh; run 'setopt ksh_arrays sh_word_split' 'alias rm=false du=false' -- --yes
check 'your shell options do not matter' '(( code == 0 )) && [[ ! -e .zcompdump-host ]]'

(( number += 1 )); home=${root:?}/$number/home; mkdir -p "$home"; cd "$home"; run -- --yes --all
check 'nothing to clean' '(( code == 0 )) && [[ $out == Nothing* ]]'

cd /
command rm -rf -- "${root:?}"
print -r -- ""
print -r -- "$passed passed, $failed failed"
(( failed == 0 ))
