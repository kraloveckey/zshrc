# zshclean.plugin.zsh
# Clean caches, logs and other leftovers from $HOME, with a preview first.
#
# Based on zshclean by Josh Burns (bepisdev), MIT License.
# Rewritten and maintained by kraloveckey: https://github.com/kraloveckey/zshrc
#
# Settings, in ~/.zshrc (paths are relative to $HOME, globs are allowed):
#   ZSHCLEAN_EXTRA=('.npm/_logs/*')     more files to clean
#   ZSHCLEAN_EXCLUDE=('.cache/uv')      files to keep
#   ZSHCLEAN_LOG=~/.zshclean.log        write down what was removed
#
# Exit codes: 0 done, 1 some files were not removed, 2 wrong usage, 3 cancelled

typeset -g ZSHCLEAN_VERSION=2.0.0

_zshclean_help() {
  print -r -- "zshclean $ZSHCLEAN_VERSION - clean leftovers from \$HOME

Usage: zshclean [options]

Shows what it found and asks before it removes anything.

  -n, --dry-run        Show what would be removed and stop
  -y, --yes            Do not ask, for scripts
  -g, --group LIST     Clean only these groups, separated by commas
  -a, --all            Clean all groups except history
  -v, --verbose        Show every file, not only the first 10 of a group
  -i, --inspect        Show the groups and their files
  -h, --help           Show this help
      --version        Show the version

Groups:
  shell    completion dumps and compiled zsh files      (default)
  editor   Vim and Neovim swap files older than 7 days  (default)
  system   .DS_Store, .xsession-errors, thumbnails      (default)
  extra    your ZSHCLEAN_EXTRA                          (default)
  caches   ~/.cache, ~/Library/Caches
  logs     ~/Library/Logs, crash reports
  trash    everything in the Trash
  history  zsh, Vim and less history, only with --group history"
}

# Sets REPLY to a size in KB in a readable form.
_zshclean_size() {
  local -F size=$1
  local unit
  for unit in KB MB GB TB; do
    if (( size < 1000 )) || [[ $unit == TB ]]; then break; fi
    (( size /= 1024 ))
  done
  if [[ $unit == KB ]]; then
    printf -v REPLY '%.0f %s' $size $unit
  else
    printf -v REPLY '%.1f %s' $size $unit
  fi
}

# Sets reply to the patterns of a group for this system.
_zshclean_patterns() {
  local mac=0
  [[ $OSTYPE == darwin* ]] && mac=1
  reply=()
  case $1 in
    shell)   reply=('.zcompdump*' '.zcompcache' '*.zwc') ;;
    editor)  reply=('.*.sw[a-p]' '.local/state/nvim/swap/*.sw[a-p]') ;;
    system)  if (( mac )); then reply=('.DS_Store'); else reply=('.xsession-errors*' '.thumbnails/*'); fi ;;
    extra)   reply=("${(@)ZSHCLEAN_EXTRA}") ;;
    caches)  reply=('.cache/*'); if (( mac )); then reply+=('Library/Caches/*'); fi ;;
    logs)    if (( mac )); then reply=('Library/Logs/*' 'Library/Application Support/CrashReporter/*'); fi ;;
    trash)   if (( mac )); then reply=('.Trash/*'); else reply=('.local/share/Trash/files/*' '.local/share/Trash/info/*'); fi ;;
    history) reply=('.zsh_history' '.zsh_sessions' '.viminfo' '.lesshst') ;;
  esac
  reply=("${(@)reply:#}")
}

# Succeeds for files that are never removed, whatever the settings say.
_zshclean_protected() {
  case $1 in
    .ssh|.ssh/*|.gnupg|.gnupg/*|.aws|.aws/*|.kube|.kube/*) return 0 ;;
    .zshrc|.zshenv|.zprofile|.zlogin|.zsh|.gitconfig) return 0 ;;
    .config|.local|.local/share|.local/state|.local/bin|Library) return 0 ;;
    Applications|Desktop|Documents|Downloads|Movies|Music|Pictures|Public) return 0 ;;
  esac
  return 1
}

zshclean() {
  emulate -L zsh
  setopt extended_glob no_bare_glob_qual typeset_silent

  local -a defaults=(shell editor system extra) optional=(caches logs trash) groups
  local -a known=($defaults $optional history)
  local dry_run=0 yes=0 verbose=0 inspect=0 group

  # --- Options ---
  while (( $# )); do
    case $1 in
      -n|--dry-run) dry_run=1 ;;
      -y|--yes)     yes=1 ;;
      -a|--all)     groups+=($defaults $optional) ;;
      -v|--verbose) verbose=1 ;;
      -i|--inspect) inspect=1 ;;
      -h|--help)    _zshclean_help; return 0 ;;
      --version)    print -r -- "zshclean $ZSHCLEAN_VERSION"; return 0 ;;
      -g|--group|--group=*)
        if [[ $1 == --group=* ]]; then
          group=${1#--group=}
        else
          group=${2-}
          if (( $# > 1 )); then shift; fi
        fi
        if [[ -z ${group//,/} ]]; then
          print -ru2 -- "zshclean: --group needs a name: ${(j:, :)known}"
          return 2
        fi
        groups+=(${(s:,:)group})
        ;;
      *)
        print -ru2 -- "zshclean: unknown option: $1. See zshclean --help"
        return 2
        ;;
    esac
    shift
  done
  for group in $groups; do
    if (( ! ${known[(Ie)$group]} )); then
      print -ru2 -- "zshclean: unknown group: $group. Groups: ${(j:, :)known}"
      return 2
    fi
  done
  (( $#groups )) || groups=($defaults)
  groups=(${(u)groups})

  # --- Colors ---
  local bold= dim= cyan= green= yellow= red= off=
  if [[ -t 1 && -z ${NO_COLOR-} && ${TERM-} != dumb ]]; then
    bold=$'\e[1m' dim=$'\e[2m' cyan=$'\e[36m' green=$'\e[32m' yellow=$'\e[33m' red=$'\e[31m' off=$'\e[0m'
  fi

  local -a reply
  local REPLY pattern
  if (( inspect )); then
    for group in $known; do
      _zshclean_patterns $group
      (( $#reply )) || continue
      print -r -- "$cyan$bold$group$off"
      for pattern in "${(@)reply}"; do print -r -- "  ~/$pattern"; done
    done
    return 0
  fi

  # --- Safety ---
  if (( EUID == 0 )); then
    print -ru2 -- "zshclean: do not run it as root"
    return 2
  fi
  local home=${HOME-}
  if [[ $home != /* || ${home:A} == / || ! -d $home || ! -O $home ]]; then
    print -ru2 -- "zshclean: \$HOME is not your home directory: ${home:-empty}"
    return 2
  fi
  home=${home%/}
  local real_home=${home:A}

  # --- Search ---
  local -a found matches notes
  local -A seen size_of group_of group_size group_count
  local file rel skip kept
  local -i kb total=0
  for group in $groups; do
    _zshclean_patterns $group
    for pattern in "${(@)reply}"; do
      if [[ $pattern == (/*|\~*|..|../*|*/..|*/../*) ]]; then
        notes+=("$pattern: must be a path inside \$HOME")
        continue
      fi
      if [[ $group == editor ]]; then
        matches=("$home"/${~pattern}(#qND.m+7))
      else
        matches=("$home"/${~pattern}(#qND))
      fi
      for file in "${(@)matches}"; do
        rel=${file#$home/}
        rel=${rel%/}
        [[ -n $rel ]] || continue
        file=$home/$rel
        (( ${+seen[$rel]} )) && continue
        seen[$rel]=1
        if _zshclean_protected "$rel"; then
          notes+=("$rel: protected, kept")
          continue
        fi
        skip=0
        for kept in "${(@)ZSHCLEAN_EXCLUDE}"; do
          if [[ -n $kept && $rel == (${~kept%/}|${~kept%/}/*) ]]; then skip=1; break; fi
        done
        (( skip )) && continue
        # A folder on the way may be a link to a place outside of $HOME.
        if [[ ${file:h:A} != ($real_home|$real_home/*) ]]; then
          notes+=("$rel: its folder is a link out of \$HOME, kept")
          continue
        fi
        kb=${"$(command du -sk -- "$file" 2>/dev/null)"%%[^0-9]*}
        found+=("$rel")
        size_of[$rel]=$kb
        group_of[$rel]=$group
        (( group_size[$group] += kb, group_count[$group] += 1, total += kb ))
      done
    done
  done

  for file in "${(@)notes}"; do print -ru2 -- "${yellow}note$off  $file"; done
  if (( ! $#found )); then
    print -r -- "Nothing to clean in: ${(j:, :)groups}"
    return 0
  fi

  # --- Preview, the largest first ---
  local -a order
  for rel in "${(@)found}"; do order+=("${(l:15::0:)size_of[$rel]}:$rel"); done
  found=("${(@)${(@On)order}#*:}")
  local -i shown
  for group in $groups; do
    (( ${group_count[$group]-0} )) || continue
    _zshclean_size $group_size[$group]
    print -r -- "$cyan$bold$group$off  $REPLY"
    shown=0
    for rel in "${(@)found}"; do
      [[ $group_of[$rel] == $group ]] || continue
      if (( ! verbose && shown == 10 )); then
        print -r -- "  $dim... and $(( group_count[$group] - shown )) more, see --verbose$off"
        break
      fi
      (( shown += 1 ))
      _zshclean_size $size_of[$rel]
      print -r -- "  ${(l:9:)REPLY}  ~/${(V)rel}"
    done
  done
  local items=items
  (( $#found == 1 )) && items=item
  _zshclean_size $total
  local summary="$#found $items, $REPLY"
  print -r -- ""
  if (( dry_run )); then
    print -r -- "${bold}Would remove $summary.$off Nothing was removed."
    return 0
  fi

  # --- Confirm ---
  if (( ! yes )); then
    if [[ ! -t 0 ]]; then
      print -ru2 -- "zshclean: no terminal to ask in. Add --yes to remove without asking"
      return 2
    fi
    local answer=
    if (( ${groups[(Ie)history]} )); then
      print -r -- "${red}Your command history will be removed too.$off"
    fi
    read -r "answer?${bold}Remove $summary for good?$off [y/N] "
    if [[ $answer != (y|Y|yes|YES|Yes) ]]; then
      print -r -- "Cancelled, nothing was removed."
      return 3
    fi
  fi

  # --- Remove ---
  local -a failed
  local -i removed=0 freed=0
  local log=${ZSHCLEAN_LOG-} now
  if [[ -n $log ]]; then
    if ! { print -rn -- '' >>| "$log"; } 2>/dev/null; then
      print -ru2 -- "zshclean: cannot write to $log, nothing was removed"
      return 1
    fi
    now=$(command date '+%Y-%m-%dT%H:%M:%S%z')
  fi
  for rel in "${(@)found}"; do
    file=${home:?}/${rel:?}
    if command rm -rf -- "${file:?}" 2>/dev/null && [[ ! -e $file && ! -L $file ]]; then
      (( removed += 1, freed += size_of[$rel] ))
      if [[ -n $log ]]; then print -r -- "$now removed ${size_of[$rel]}KB ${(V)file}" >>| "$log"; fi
    else
      failed+=("$rel")
      if [[ -n $log ]]; then print -r -- "$now failed ${(V)file}" >>| "$log"; fi
    fi
  done

  _zshclean_size $freed
  print -r -- "${green}Removed $removed of $#found, $REPLY$off"
  if (( $#failed )); then
    print -ru2 -- "${red}Not removed:$off"
    for rel in "${(@)failed[1,10]}"; do print -ru2 -- "  ~/${(V)rel}"; done
    if (( $#failed > 10 )); then print -ru2 -- "  ... and $(( $#failed - 10 )) more"; fi
    if [[ $OSTYPE == darwin* ]]; then
      print -ru2 -- "macOS protects some folders. To clean them, give your terminal Full Disk Access."
    fi
    return 1
  fi
  return 0
}

_zshclean() {
  _arguments -s \
    '(-n --dry-run)'{-n,--dry-run}'[show what would be removed and stop]' \
    '(-y --yes)'{-y,--yes}'[do not ask]' \
    '*'{-g,--group}'[clean only these groups]:group:_values -s , group shell editor system extra caches logs trash history' \
    '(-a --all)'{-a,--all}'[clean all groups except history]' \
    '(-v --verbose)'{-v,--verbose}'[show every file]' \
    '(-i --inspect)'{-i,--inspect}'[show the groups and their files]' \
    '(- *)'{-h,--help}'[show help]' \
    '(- *)--version[show the version]'
}
if (( $+functions[compdef] )); then compdef _zshclean zshclean; fi
