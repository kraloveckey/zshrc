# zshclean

**zshclean** cleans caches, logs and other leftovers from your `$HOME`, on macOS and Linux. It shows what it found and how much space it takes, and asks before it removes anything.

```text
$ zshclean --group shell,caches
shell  144 KB
      72 KB  ~/.zcompdump
      72 KB  ~/.zcompdump-mac-5.9.zwc
caches  1.5 MB
     1.4 MB  ~/.cache/uv
      76 KB  ~/.cache/pip

Remove 4 items, 1.6 MB for good? [y/N]
```

## Installation

```sh
git clone https://github.com/kraloveckey/zshrc.git
mkdir -p ~/.zsh/plugins
cp -R zshrc/plugins/zshclean ~/.zsh/plugins/
```

Then add this to your `.zshrc`, after `compinit` if you want completion with Tab:

```zsh
source "$HOME/.zsh/plugins/zshclean/zshclean.plugin.zsh"
```

## Usage

| Command | What it does |
|---|---|
| `zshclean` | Show the default groups and ask before removing them |
| `zshclean --dry-run` | Show what would be removed and stop |
| `zshclean --all` | Clean all groups except `history` |
| `zshclean --group caches,logs` | Clean only these groups |
| `zshclean --yes` | Do not ask, for scripts |
| `zshclean --verbose` | Show every file, not only the first 10 of a group |
| `zshclean --inspect` | Show the groups and their files |
| `zshclean --help` | Show all options |

## Groups

| Group | What it cleans | By default |
|---|---|---|
| `shell` | Completion dumps and compiled zsh files | yes |
| `editor` | Vim and Neovim swap files older than 7 days | yes |
| `system` | `.DS_Store` on macOS, `.xsession-errors` and thumbnails on Linux | yes |
| `extra` | Your own files from `ZSHCLEAN_EXTRA` | yes |
| `caches` | `~/.cache` and, on macOS, `~/Library/Caches` | with `--all` |
| `logs` | `~/Library/Logs` and crash reports, on macOS | with `--all` |
| `trash` | Everything in the Trash | with `--all` |
| `history` | History of zsh, Vim and less | only with `--group history` |

> [!WARNING]
> Files are removed for good, not moved to the Trash. Close your apps before you clean `caches`, and use `--dry-run` first.

## Settings

Set these in your `.zshrc`. Paths are relative to `$HOME`, and globs are allowed.

```zsh
ZSHCLEAN_EXTRA=('.npm/_logs/*')              # more files to clean
ZSHCLEAN_EXCLUDE=('.cache/uv' '.cache/pip')  # files to keep
ZSHCLEAN_LOG=~/.zshclean.log                 # write down what was removed
```

## Safety

- It removes nothing without your answer or `--yes`. An unknown option stops it.
- It works only inside `$HOME`, does not follow links out of it, and refuses to run as root.
- It never removes `.ssh`, `.gnupg`, `.aws`, `.kube`, your zsh settings, or whole folders like `Documents`, whatever `ZSHCLEAN_EXTRA` says.
- On macOS some folders are protected by the system. It lists what it could not remove.

| Exit code | Meaning |
|---|---|
| 0 | Done, or nothing to clean |
| 1 | Some files were not removed |
| 2 | Wrong usage, or not safe to run |
| 3 | You answered no |

## Tests

```sh
zsh plugins/zshclean/tests/zshclean.test.zsh
```

The tests run in a temporary folder and do not touch your `$HOME`.

## License

[MIT](LICENSE). Based on zshclean by Josh Burns (bepisdev), whose repository is no longer available. Rewritten and maintained by [kraloveckey](https://github.com/kraloveckey).
