# .zshrc

<h4 align="center">Hello there! Here you will find zsh configuration and practical aliases, functions, settings, integrations 🐁</h4>

<h4 align="center">
  <a href="https://github.com/kraloveckey/zshrc"><img src=".assets/zsh.png" width=300 height=250 alt=".zshrc"></a> <br> <br> <p align="center"> » <b><code><a href="https://github.com/kraloveckey/zshrc/issues">All suggestions are welcome</a></code></b> « <br><br></p>
</h4>


> [!NOTE]
> Over time, you realize that you spend half your time in the terminal typing the same thing over and over. A couple of small functions in `~/.zshrc` can save you hours. These functions are usually unique to each person, but maybe this list will open your eyes to something new.
> 
> You can also find useful settings (`History`, `zshclean`, `Battery`, `Python env`, `Git`, `Command time`, `Terminal Interface`, `Environment Variables`, `Greeting`, `fzf / zoxide`) and integrations (`battery`, `macos`, `zsh-autosuggestions`, `zshclean`, `zsh-syntax-highlighting`, `zsh-completions`).
>
> `battery` and `zshclean` are included in this repository, in [plugins](plugins). `zshclean` is a rewritten version with a preview, a confirmation and tests.
>
> For an autocomplete list in the style of Fig, there is [figxit](https://github.com/en3sis/figxit), see Optional tools below. Another option is [zest](https://github.com/rostik32/zest).

**Installation:**

```shell
git clone https://github.com/kraloveckey/zshrc.git
mkdir -p ~/.zsh/plugins
cp -R zshrc/plugins/battery zshrc/plugins/zshclean ~/.zsh/plugins/

for repo in zshzoo/macos zsh-users/zsh-completions zsh-users/zsh-autosuggestions zsh-users/zsh-syntax-highlighting; do
  git clone --depth 1 "https://github.com/$repo.git" ~/.zsh/plugins/"${repo##*/}"
done
```

Then copy the two blocks below to `~/.zshrc` and `~/.zsh/dotfile.zsh` and open a new tab. Plugins you don't install are skipped.

**.zshrc**:

```shell
# -----------------------
# ZSH setup
# -----------------------
#
# Install Zsh:
#
# macOS:
#   brew install zsh
#
# Linux (Debian/Ubuntu):
#   sudo apt update && sudo apt install zsh
#
# Set as default shell:
#   chsh -s $(which zsh)
#
# Plugins are loaded from ~/.zsh/dotfile.zsh, without a plugin manager.
#
# -----------------------

# ~~~~~~~~~~~~~~~ Integrations ~~~~~~~~~~~~~~~

[[ -f "$HOME/.zsh/dotfile.zsh" ]] && builtin source "$HOME/.zsh/dotfile.zsh"

# ~~~~~~~~~~~~~~~ History ~~~~~~~~~~~~~~~

HISTFILE=${ZDOTDIR:-$HOME}/.zsh_history
HISTSIZE=100000
SAVEHIST=100000

setopt HIST_IGNORE_SPACE  # Don't save when prefixed with space
setopt HIST_IGNORE_DUPS   # Don't save duplicate lines
setopt SHARE_HISTORY      # Share history between sessions
setopt EXTENDED_HISTORY

# ~~~~~~~~~~~~~~~ zshclean ~~~~~~~~~~~~~~~

# Only for the zshclean plugin, skip this block if you don't use it:
# https://github.com/kraloveckey/zshrc/tree/main/plugins/zshclean
#
# Files that zshclean keeps, relative to $HOME
ZSHCLEAN_EXCLUDE=(
  '.cache/uv'
  '.cache/pip'
)

# ~~~~~~~~~~~~~~~ Battery ~~~~~~~~~~~~~~~

BATTERY_CHARGING="⚡️"
BATTERY_SHOW_WATTS=true

battery_segment() {
  setopt localoptions extendedglob
  (( $+functions[battery_pct_prompt] )) || return
  local b="$(battery_pct_prompt)" c=cyan

  b=${b//$'\e'\[[0-9;]#m/}
  b=${b//\%[FK]\{[^\}]#\}/}
  b=${b//\%[\{\}fkBb]/}
  b=${${b#\[}%\]}
  b=${b//\%\%/%}
  [[ -n $b ]] || return

  b=${b/ [—–-] ##⚡/ ⚡}
  if [[ $b != *⚡* && $b == (#b)[^0-9]#([0-9]##)%* ]]; then
    if   (( match[1] > 50 )); then c=green
    elif (( match[1] > 20 )); then c=yellow
    else c=red
    fi
  fi

  print -r -- "–[%F{$c}${b//\%/ %%}%F{blue}]"
}

# ~~~~~~~~~~~~~~~ Python env ~~~~~~~~~~~~~~~

export VIRTUAL_ENV_DISABLE_PROMPT=1

env_segment() {
  local name
  if [[ -n $VIRTUAL_ENV ]]; then
    name=$VIRTUAL_ENV_PROMPT
    name=${${name#\(}%\)*}
    [[ -n $name ]] || name=${VIRTUAL_ENV:t}
    [[ $name == (.venv|venv) ]] && name=${VIRTUAL_ENV:h:t}
  elif [[ -n $CONDA_DEFAULT_ENV ]]; then
    name=${CONDA_DEFAULT_ENV:t}
  fi
  [[ -n $name ]] && print -r -- "–(%F{yellow}env: %F{magenta}${name//\%/%%}%F{blue})"
}

# ~~~~~~~~~~~~~~~ Git ~~~~~~~~~~~~~~~

# Branch, or the commit if there is none, and * for uncommitted changes
git_segment() {
  local out branch dirty
  out=$(command git --no-optional-locks status --porcelain=v2 --branch 2>/dev/null) || return
  local -a lines=("${(@f)out}")
  branch=${${(M)lines:#\# branch.head *}#\# branch.head }
  if [[ $branch == '(detached)' ]]; then
    branch=${${(M)lines:#\# branch.oid *}#\# branch.oid }
    branch=${branch[1,7]}
  fi
  [[ -n ${(M)lines:#[^\#]*} ]] && dirty='%F{red}*'
  print -r -- "–(%F{yellow}git: %F{green}${branch//\%/%%}$dirty%F{blue})"
}

# ~~~~~~~~~~~~~~~ Command time ~~~~~~~~~~~~~~~

# Shows how long the last command took, from 5 seconds
TOOK_MIN=5

zmodload zsh/datetime
autoload -Uz add-zsh-hook

took_start() { TOOK_START=$EPOCHSECONDS }
took_stop() {
  TOOK_LAST=$(( ${TOOK_START:+EPOCHSECONDS - TOOK_START} + 0 ))
  TOOK_START=
}
add-zsh-hook preexec took_start
add-zsh-hook precmd took_stop

took_segment() {
  (( TOOK_LAST >= TOOK_MIN )) || return
  local -i s=$TOOK_LAST
  local out="$(( s % 60 ))s"
  (( s >= 60 )) && out="$(( s / 60 % 60 ))m $out"
  (( s >= 3600 )) && out="$(( s / 3600 ))h $out"
  print -r -- "–(%F{yellow}took: %F{cyan}$out%F{blue})"
}

# ~~~~~~~~~~~~~~~ Terminal Interface ~~~~~~~~~~~~~~~

# Prints the first line that fits the window, from the full one to the shortest.
# Over SSH user@host is orange and never hidden.
prompt_top() {
  local battery=$(battery_segment) tail="%F{blue}]$(git_segment)$(env_segment)"
  local took=$(took_segment) short='%(3~|…/%2~|%~)' line plain
  local host='(%F{green}%n@%m%F{blue})'
  local compact="┌──${battery:+${battery#–}-}[" least='┌──['
  if [[ -n $SSH_CONNECTION ]]; then
    host='(%F{214}%n@%m%F{blue})'
    compact="┌──$host$battery-[" least="┌──$host-["
  fi
  for line in \
    "┌──$host$battery-[%F{cyan}%d$tail$took" \
    "┌──$host$battery-[%F{cyan}%~$tail$took" \
    "┌──$host$battery-[%F{cyan}$short$tail$took" \
    "$compact%F{cyan}$short$tail$took" \
    "$compact%F{cyan}%1~$tail$took" \
    "$least%F{cyan}%1~$tail$took" \
    "$least%F{cyan}%1~$tail"
  do
    plain=${(%)${(S)line//\%F\{*\}/}}
    (( ${(m)#plain} <= COLUMNS )) && break
  done
  print -r -- "%F{blue}$line"
}

# The # is red when the last command failed, orange after Ctrl+C
setopt prompt_subst
PROMPT=$'%B$(prompt_top)\n└─%(130?.%F{214}.%(?.%F{green}.%F{red}))#%b%f '
RPROMPT=''

# ~~~~~~~~~~~~~~~ Environment Variables ~~~~~~~~~~~~~~~

export LANG="en_US.UTF-8"
export CLICOLOR=1
export LSCOLORS=GxFxCxDxBxegedabagaced
export EDITOR=nano
# VS Code if it is installed, nano if not
[[ -d "/Applications/Visual Studio Code.app" ]] && export VISUAL="/Applications/Visual\ Studio\ Code.app/Contents/Resources/app/bin/code --wait"
typeset -U path PATH
export PATH="$PATH:$HOME/.local/bin"

# ~~~~~~~~~~~~~~~ Colors ~~~~~~~~~~~~~~~

NOCOLOR='\033[0m'
RED='\033[0;31m'
GREEN='\033[0;32m'
ORANGE='\033[0;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
LIGHTGRAY='\033[0;37m'
DARKGRAY='\033[1;30m'
LIGHTRED='\033[1;31m'
LIGHTGREEN='\033[1;32m'
YELLOW='\033[1;33m'
LIGHTBLUE='\033[1;34m'
LIGHTPURPLE='\033[1;35m'
LIGHTCYAN='\033[1;36m'
WHITE='\033[1;37m'

alias whichpill='echo -e "You take the ${BLUE}blue pill${NOCOLOR} – the story ends, you wake up in bed and believe whatever you want to believe. You take the ${RED}red pill${NOCOLOR} – you stay in Wonderland, and I show you how deep the rabbit hole goes. Remember: all I’m offering is the ${YELLOW}truth${NOCOLOR}. Nothing more."';

# ~~~~~~~~~~~~~~~ Aliases / Functions ~~~~~~~~~~~~~~~

# ls: Colorized directory listing
alias ls='ls --color=auto'

# la: List all files (long format, human-readable, sorted by time), includes hidden files, newest last
alias la='ls -lathr'

# ll: Detailed file listing, long format with human-readable sizes
alias ll='ls -lah'

# mkey: Generate SSH key (Ed25519, or RSA 4096-bit for old servers)
# Usage: mkey ~/.ssh/id_custom / mkey ~/.ssh/id_custom rsa
mkey() {
  if [[ -z $1 || ${2:-ed25519} != (ed25519|rsa) ]]; then
    echo "Usage: mkey FILE [rsa]"
    return 1
  fi
  local -a type=(-t ed25519)
  [[ $2 == rsa ]] && type=(-t rsa -b 4096)
  ssh-keygen $type -a 100 -C "${1:t}" -f "$1"
}

# rusts: Full TCP port scan with rustscan + nmap scripts
# Usage: rusts 192.168.1.1
rusts() {
    sudo rustscan --ulimit=5000 --range=1-65535 -a "$1" -- -A -sC
}

# mkcd: Create directory (with parents) and cd into it immediately
mkcd() {
  mkdir -p "$1" && cd "$1"
}

# hist: Search your Command History
hist() {
  history 1 | grep -i "$1"
}

# h: Show last commands
h() {
  fc -l -n -${1:-$1}
}

# ff: Fast recursive file finder (name search)
# ff .pdf    → finds all PDFs anywhere below current dir
ff() {
  find . -type f -iname "*$1*" 2>/dev/null
}

# fd: Find directories by name
fd() {
  find . -type d -iname "*$1*" 2>/dev/null
}

# serve: Quick Python HTTP server (Python 3), only for this computer
# Usage: serve / serve 9000 / serve 8000 0.0.0.0 (open to the network)
serve() {
  local port=${1:-8000} host=${2:-127.0.0.1}
  echo "Serving on http://$host:$port"
  python3 -m http.server "$port" --bind "$host"
}

# path: Pretty-print your $PATH
path() {
  echo "$PATH" | tr ":" "\n"
}

# mans: Search within a Man page
# Usage: mans tar extract  -> Shows 'tar' man page entries near 'extract'
mans() {
  man "$1" | grep -iC 5 "$2"
}

# colors: Display 256-color terminal test palette
colors() {
  for i in $(seq 0 255); do
    printf '\e[48;5;%dm%3d ' "$i" "$i"
    [ $(( (i+3) % 18 )) -eq 0 ] && printf '\e[0m\n'
  done
  printf '\e[0m\n'
}

# tre: A "Better" Tree
tre() {
  tree -aC -I '.git|node_modules|vendor|__pycache__' --dirsfirst "$@" | less -FRNX
}

# ports What's listening?
ports() {
  lsof -iTCP -sTCP:LISTEN -P -n
  # ss -tuln
}

# git-undo: The "Panic Button"
git-undo() {
  git reset --soft HEAD~1
}

# gcap: Git "Commit All and Push"
# Usage: gcap "Fixed the header padding and updated README"
gcap() {
  git add . && git commit -m "$*" && git push
}

# extract-ip: Pull IPs from any text
# Usage: extract-ip access.log
extract-ip() {
  grep -oE "\b([0-9]{1,3}\.){3}[0-9]{1,3}\b" "$1" | sort -u
}

# top-size: Find the space hogs
top-size() {
  du -hs * | sort -rh | head -10
}

# dirsize: Check the size of the directory
dirsize() {
  du -sh "$1"
}

# up: Go up a few levels
up() {
  local n=${1:-1}
  local d=""
  for ((i=1;i<=n;i++)); do
    d+="../"
  done
  cd "$d" || return
}

# psg: Find a process
psg() {
  ps aux | grep -i "$1" | grep -v grep
}

# extract: Universal archive extraction
extract() {
  if [ -f "$1" ]; then
    case "$1" in
      *.tar.bz2) tar xjf "$1" ;;
      *.tar.gz) tar xzf "$1" ;;
      *.bz2) bunzip2 "$1" ;;
      *.rar) unrar x "$1" ;;
      *.gz) gunzip "$1" ;;
      *.tar) tar xf "$1" ;;
      *.tbz2) tar xjf "$1" ;;
      *.tgz) tar xzf "$1" ;;
      *.tar.xz|*.txz) tar xJf "$1" ;;
      *.zip) unzip "$1" ;;
      *.7z) 7z x "$1" ;;
      *) echo "unknown archive" ;;
    esac
  fi
}

# wh: Quick weather check via wttr.in
# Usage: wh / wh London / wh New York
wh() {
  curl -s "https://wttr.in/${(j:+:)${=*}}"
}

# myip: Check your public IP address
myip() {
  curl -s https://ifconfig.io
}

# ipinfo: Find a domain's IP address
ipinfo() {
  dig +short "$1"
}

# cls: Complete terminal cleaning
cls() {
  clear && printf '\e[3J'
}

# ttyshare: Share terminal session (read-only, public). Useful for demos or remote debugging
alias ttyshare='tty-share --public --readonly'

# ttykill: Kill all tty-share sessions. Finds and terminates running tty-share processes
alias ttykill='pkill -f tty-share'

# ar3: Add static route via utun3 interface (VPN tunnel)
# Usage: ar3 10.10.10.10
ar3() {
    sudo route add -host "$1" -interface utun3
}

# ar4: Add static route via utun4 interface (VPN tunnel)
# Usage: ar4 10.10.10.10
ar4() {
    sudo route add -host "$1" -interface utun4
}

# trash: Delete files for good (rm -rf) after a confirmation, not to the Trash
trash() {
  ls -FCsd -- "$@"
  printf 'Delete? [y/N] '
  read ans
  if [ "$ans" = "y" ]; then
    command rm -rf -- "$@"
  fi
}

# dnsc: Flush DNS cache (macOS). Useful when DNS records change or resolution is broken
alias dnsc='sudo dscacheutil -flushcache;sudo killall -HUP mDNSResponder'

# update-stuff: Command-line interface for updating macOS (brew install mas)
alias update-stuff='echo "Updating Homebrew..." && brew update && brew upgrade && brew upgrade --cask --greedy && brew cleanup && echo "Updating App Store apps..." && mas upgrade && echo "Update finished!"'

# enable-touchid-sudo: Enable Touch ID authentication for sudo in macOS (Sonoma or later, survives system updates)
enable-touchid-sudo() {
  sed 's/^#auth/auth/' /etc/pam.d/sudo_local.template | sudo tee /etc/pam.d/sudo_local
}

# ~~~~~~~~~~~~~~~ Greeting ~~~~~~~~~~~~~~~

# greeting: Logo and system status in a new tab (macOS only)
# "ext" sends one request to ifconfig.io per tab, remove it if you don't need your public IP here
greeting() {
  zmodload zsh/datetime

  local boot=$(sysctl -n kern.boottime)
  boot=${${boot#*sec = }%%,*}
  local -i up=$(( EPOCHSECONDS - boot ))
  local cpu_load=${${(s: :)"$(sysctl -n vm.loadavg)"}[2]}
  local mem=${"$(memory_pressure -Q 2>/dev/null)"##*: }
  local disk=$(df -H /System/Volumes/Data | awk 'NR==2 {print $4 " / " $2}')
  local ip=$(ifconfig 2>/dev/null | awk '/^[a-z]/ {u = /^en/} u && $1 == "inet" && $2 !~ /^169\.254/ {printf "%s%s", s, $2; s = " "}')
  local vpn=$(ifconfig 2>/dev/null | awk '/^[a-z]/ {u = /^(utun|ipsec|ppp)/} u && $1 == "inet" {printf "%s%s", s, $2; s = " "}')
  local dns=$(scutil --dns 2>/dev/null | awk '/^resolver #2/ {exit} /nameserver\[/ {printf "%s%s", s, $3; s = " "}')
  local ext=$(curl -4 -s --max-time 1 https://ifconfig.io 2>/dev/null)
  [[ $ext == <->.<->.<->.<-> ]] || ext=''

  local -a art=(
    '      ⢀⣠⡴⠖⠛⠛⠛⠛⠲⢦⣄'
    '    ⢀⣴⢛⣁⣠⣤⣤⣤⣤⣤⣤⣄⣈⡻⣦⡀'
    '  ⢀⣤⡞⠁⠉⠉        ⠉⠙⠛⠷⣤⡀'
    '⢀⡴⠋⡿                ⣦⠙⢦⡀'
    '⣾⠁⢸⡇    ⣿      ⣿    ⢹⡄⠈⣷'
    '⢿ ⢸⡇    ⣿      ⣿    ⢸⠃ ⡿'
    '⠈⢷⣄⠳               ⢀⡿⣠⠞⠁'
    '  ⠉⠳⣦⣤⣀⡀        ⢀⡀⢀⡾⠛⠁'
    '    ⠈⠻⣭⡙⠛⠛⠓⠒⠒⠚⠛⠛⢋⣵⠟⠁'
    '      ⠈⠙⠲⠦⣤⣤⣤⣤⠴⠞⠋'
  )
  local -a label=(os cpu up load ram disk ip ext dns vpn)
  local -a value=(
    "macOS $(sw_vers -productVersion)"
    "$(sysctl -n machdep.cpu.brand_string)"
    "$(( up / 86400 ))d $(( up % 86400 / 3600 ))h $(( up % 3600 / 60 ))m"
    "$cpu_load"
    "${mem:-?} free"
    "$disk free"
    "${ip:-offline}"
    "${ext:-n/a}"
    "${dns:-none}"
    "${vpn:-off}"
  )

  local -i i x t n k room cols=${COLUMNS:-80}
  local -a side
  local -a quote=('Hello there, Neo...' 'The Matrix has you...' 'Follow the white rabbit...')
  local -a parts
  local cell v
  if   (( cols >= 72 )); then room=16
  elif (( cols >= 50 )); then room=$(( cols - 32 ))
  else room=$(( cols - 6 ))
  fi
  (( room < 5 )) && return

  for (( n = 1; n <= $#label; n++ )); do
    (( cols >= 72 )) && room=$(( n <= 5 ? 16 : cols - 56 ))
    v=$value[n]
    if [[ $label[n] == (ip|dns|vpn) ]]; then
      parts=(${=v}) k=$#parts
      while (( k > 1 && $#v > room )); do
        (( k-- ))
        v="${(j: :)parts[1,k]} +$(( $#parts - k ))"
      done
    fi
    cell=${(%):-"%F{cyan}${(r:4:)label[n]}%f %${room}>…>${v//\%/%%}%>>"}
    if (( cols >= 72 )); then
      if (( n <= 5 )); then
        x=$(( 19 - $#v )); (( x < 3 )) && x=3
        side[n*2]=$cell${(l:x:)}
      else
        side[(n-5)*2]+=$cell
      fi
    else
      side[n]=$cell
    fi
  done

  print
  if (( cols < 50 )); then
    print -rl -- ${side:#}
    print
    return
  fi

  local row ch line
  for (( i = 1; i <= $#art; i++ )); do
    row=${(r:24:)art[i]} line=''
    for (( x = 0; x < 24; x++ )); do
      ch=$row[x+1]
      if [[ $ch != ' ' ]]; then
        t=$(( (i - 1) * 2 + x ))
        ch=$'\e'"[38;2;$(( 100 + 35 * t / 34 ));$(( 145 - 20 * t / 34 ));$(( 223 + 10 * t / 34 ))m$ch"
      fi
      line+=$ch
    done
    print -r -- "$line"$'\e[0m  '"${side[i]}"
  done
  print
  if (( cols >= 76 )); then
    print -P -- "%F{green}${(r:26:)quote[1]}${(r:24:)quote[2]}${quote[3]}%f"
  else
    print -P -- "%F{green}${(F)quote}%f"
  fi
  print
}

[[ $OSTYPE == darwin* && -o interactive && $SHLVL -eq 1 ]] && greeting

# ~~~~~~~~~~~~~~~ fzf / zoxide ~~~~~~~~~~~~~~~

# Keep it at the end of the file, only the figxit line goes after it
(( $+commands[fzf] )) && source <(fzf --zsh)
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"
```

---

**dotfile.zsh** (save it as `~/.zsh/dotfile.zsh`, plugins go to `~/.zsh/plugins/`):

```shell
# dotfile.zsh

### battery – https://github.com/kraloveckey/zshrc/tree/main/plugins/battery
if [ -d "$HOME/.zsh/plugins/battery" ]; then

source "$HOME/.zsh/plugins/battery/battery.plugin.zsh"
fi

### macos – https://github.com/zshzoo/macos
if [ -d "$HOME/.zsh/plugins/macos" ]; then

source "$HOME/.zsh/plugins/macos/macos.zsh"
fi

### zsh-completions – https://github.com/zsh-users/zsh-completions
if [ -d "$HOME/.zsh/plugins/zsh-completions" ]; then

source "$HOME/.zsh/plugins/zsh-completions/zsh-completions.plugin.zsh"
autoload -Uz compinit; compinit;
fi

### zsh-autosuggestions – https://github.com/zsh-users/zsh-autosuggestions
if [ -d "$HOME/.zsh/plugins/zsh-autosuggestions" ]; then

source "$HOME/.zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
fi

### zshclean – https://github.com/kraloveckey/zshrc/tree/main/plugins/zshclean
if [ -d "$HOME/.zsh/plugins/zshclean" ]; then

source "$HOME/.zsh/plugins/zshclean/zshclean.plugin.zsh"
fi

### zsh-syntax-highlighting – https://github.com/zsh-users/zsh-syntax-highlighting
if [ -d "$HOME/.zsh/plugins/zsh-syntax-highlighting" ]; then

source "$HOME/.zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
ZSH_HIGHLIGHT_STYLES[path]='fg=cyan'
ZSH_HIGHLIGHT_STYLES[path_prefix]='fg=cyan'
ZSH_HIGHLIGHT_STYLES[precommand]='fg=green'
ZSH_HIGHLIGHT_STYLES[autodirectory]='fg=green'
ZSH_HIGHLIGHT_STYLES[suffix-alias]='fg=green'
fi
```

---

**Optional tools:**

The config works without them and turns on `fzf` and `zoxide` by itself when they are installed.

| Tool | What it adds |
|---|---|
| [fzf](https://github.com/junegunn/fzf) (0.48 or later) | `Ctrl+R` searches the history, `Ctrl+T` inserts a file |
| [zoxide](https://github.com/ajeetdsouza/zoxide) | `z zshrc` goes to a folder you visited before, by a part of its name. `zi` shows a list to choose from |
| [figxit](https://github.com/en3sis/figxit) (beta) | A list of subcommands, options and files under the prompt while you type |

```zsh
brew install fzf zoxide

# Let zoxide know your folders right away
zoxide add ~/projects/*(/)
```

<p align="center">
  <img src=".assets/fzf-zoxide.png" alt="Going to folders with z and searching the history with Ctrl+R">
</p>

Figxit has its own installer, read it before you run it. It adds one line to the end of `~/.zshrc`:

```zsh
curl -fsSL https://github.com/en3sis/figxit/releases/download/preview/get.sh -o /tmp/figxit.sh
less /tmp/figxit.sh
sh /tmp/figxit.sh
```

By default Enter inserts the selected row and runs the line at once. To only insert it:

```zsh
figxit config set enter insert
```

Figxit also keeps its own copy of your command history on your computer. To turn that off, run `figxit config set history off`.

<p align="center">
  <img src=".assets/figxit.png" alt="List of git subcommands from figxit under the prompt">
</p>

**Greeting in a new tab:**

<p align="center">
  <img src=".assets/greeting.png" alt="Greeting in a new tab">
</p>

**Prompt:**

<p align="center">
  <img src=".assets/status.png" alt="Command time, failed command, Ctrl+C and SSH in the prompt">
</p>

- **git:** the current branch, with `*` for uncommitted changes.
- **env:** the active Python or Conda environment.
- **took:** how long the last command ran, from 5 seconds. Change it with `TOOK_MIN`.
- **#** is green, red when the last command failed, or orange after Ctrl+C.
- **user@host** is orange over SSH, so you don't mix up a server with your own computer.

When the line doesn't fit the window, the prompt gets shorter step by step: `~` instead of the home folder, only the last two folders, no user name (except over SSH), only the current folder, no battery.

<p align="center">
  <img src=".assets/prompt.png" alt="Prompt in windows of different width">
</p>

| State | Battery color |
|---|---|
| Charging or plugged in | cyan |
| On battery, above 50 % | green |
| On battery, 21–50 % | yellow |
| On battery, 20 % or less | red |

**Commands:**

| Files and folders | What it does |
|---|---|
| `ls`, `la`, `ll` | List files in color, with hidden files sorted by time, with details |
| `mkcd a/b/c` | Create a folder with its parents and go into it |
| `up 2` | Go up by this number of folders |
| `ff report`, `fd docs` | Find files or folders by a part of the name |
| `tre` | Show a tree without `.git` and `node_modules` (needs `tree`) |
| `extract file.tar.xz` | Unpack an archive of any common type (`.rar` needs `unrar`, `.7z` needs `7z`) |
| `top-size`, `dirsize docs` | Show the 10 largest items here, or the size of one folder |
| `trash file` | Delete for good after a confirmation, not to the Trash |

| Network and security | What it does |
|---|---|
| `mkey ~/.ssh/id_custom` | Create an Ed25519 SSH key, add `rsa` for old servers |
| `rusts 192.168.1.1` | Scan all TCP ports (needs `rustscan` and `nmap`) |
| `ports` | Show what is listening on your computer |
| `serve 8000` | Share the current folder over HTTP, only for this computer |
| `myip`, `ipinfo example.com` | Show your public IP, or the IP of a domain |
| `extract-ip access.log` | Print all unique IPv4 addresses from a file |
| `ar3 10.10.10.10`, `ar4 10.10.10.10` | Route a host through `utun3` or `utun4` (macOS) |
| `ttyshare`, `ttykill` | Share the terminal by a public read-only link, or stop sharing (needs `tty-share`) |
| `dnsc` | Clear the DNS cache (macOS) |

| Git, history and system | What it does |
|---|---|
| `gcap "message"` | Add all changes, commit and push |
| `git-undo` | Undo the last commit and keep its changes |
| `hist ssh`, `h 20` | Search the history, or show the last commands |
| `mans tar extract` | Search inside a man page |
| `psg nginx` | Find a process |
| `path`, `colors` | Print `$PATH` line by line, or all 256 colors |
| `cls` | Clear the screen and the scrollback |
| `wh London` | Show the weather |
| `greeting`, `whichpill` | Show the greeting again, or choose a pill |
| `update-stuff` | Update Homebrew and App Store apps (macOS, needs `mas`) |
| `enable-touchid-sudo` | Use Touch ID for `sudo` (macOS Sonoma or later) |

**Examples of functions:**

<p align="center">
  <img src=".assets/examples.png" alt="Examples of functions">
</p>

**Weather report with `wh`:**

<h1 align="center">
  <a href="https://github.com/kraloveckey/zshrc"><img src=".assets/wh.png" alt="Weather report with wh"></a>
</h1>