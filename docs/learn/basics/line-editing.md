---
title: Line editing in the q terminal
description: How to add line editing, command history and completion to an interactive q session on Linux and macOS with rlwrap.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: [kdb+, q, rlwrap, line editing, history, completion, q terminal, repl]
---

# Line editing in the q terminal

_This page explains how to get line editing, command history and completion in an interactive q session by running q under `rlwrap`._

The q console reads each line as the terminal delivers it, and has no line editor of its own. On Linux and macOS, the arrow keys therefore print escape sequences such as `^[[A` instead of moving the cursor or recalling earlier lines. The usual remedy is [`rlwrap`](https://github.com/hanslub42/rlwrap), a small wrapper that adds the GNU Readline line editor and a persistent history to any command-line program.

!!! note "Windows console behavior"

    On Windows, the native console provides line editing and history for q. Refer to [Keyboard shortcuts in Windows](https://support.microsoft.com/en-us/windows/keyboard-shortcuts-in-windows-dcc61a57-8ff0-cffe-9796-cb9706c75eec).

## Install rlwrap

Run `rlwrap -v` to check whether `rlwrap` is installed. If it is not, install it with your package manager:

```bash
brew install rlwrap          # macOS, with Homebrew
sudo apt install rlwrap      # Debian and Ubuntu
sudo dnf install rlwrap      # Red Hat Enterprise Linux and Rocky Linux, from EPEL
```

## Run q under rlwrap

Start q through `rlwrap`:

```bash
rlwrap q
```

Any q options and script follow as usual, for example `rlwrap q myscript.q -p 5000`. To make it the default, add an alias to your shell profile:

```bash
alias q="rlwrap -r q"
```

The `-r` option puts every word that appears in the session's input and output on the completion list, so names you have already typed or seen complete with **Tab**.

## Edit a line

`rlwrap` provides single-line editing with the standard Readline key bindings:

- **Delete character before cursor**: `Backspace` (`Ctrl+H`)
- **Delete character after cursor**: `Delete`
- **Move cursor**: `Left`/`Right` and `Home`/`End` (`Ctrl+A`/`Ctrl+E`)
- **Move cursor by word**: `Alt+B`/`Alt+F`
- **Delete previous word**: `Ctrl+W`
- **Delete to beginning or end of line**: `Ctrl+U`/`Ctrl+K`

!!! tip "Mac key equivalents"

    - `Control` maps to `Ctrl`.
    - `Option` maps to `Alt`. In Terminal and iTerm2, enable **Use Option as Meta key** for the `Alt` bindings.
    - The `Delete` (`⌫`) key deletes the character before the cursor (backspace behavior).
    - Forward delete might require `Fn` + `Delete` (`⌫`), depending on keyboard and terminal.
    - Press `Fn` + `Left`/`Right` for `Home`/`End`.

!!! warning "`Ctrl+D` on an empty line ends the session"

    `Ctrl+D` on an empty line sends end-of-file to q, which exits as if you had entered `\\`.

## Use the command history

`rlwrap` keeps a persistent command history across sessions. For `q`, it reads `~/.q_history` at startup and writes to it on exit.

- Navigate history using `Up`/`Down`.
- Search history with `Ctrl+R`.

    - Enter your search text.
    - Use `Backspace` to erase.
    - Cancel with `Ctrl+G`.

The history keeps the last 300 lines by default. Set a different size with `-s`, for example `rlwrap -s 10000 q`, or a different file with `-H`.

## Complete q names

To complete q keywords and system names with **Tab**, give `rlwrap` a file of words, one per line, with `-f`:

```bash
rlwrap -f words.txt q
```

You can build such a file from a q session, for example from the names in the `.q` and `.Q` namespaces:

```bash
q -q <<< '`:words.txt 0: string (1_key `.q), ` sv/:`.Q,/:1_key `.Q; exit 0'
```

Combine `-f` with `-r` to complete both the listed words and the names that appear during the session.

## Next steps

- Learn the wider terminal workflow in [how to use the q terminal](use-the-q-terminal.md).
- Explore available system commands in [system commands](../../basics/syscmds.md).

:fontawesome-solid-globe:
[Unwrapping rlwrap](https://kx.com/blog/unwrapping-rlwrap/)
