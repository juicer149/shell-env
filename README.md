# Shell Environment

This directory contains my personal shell runtime.

It is **not a collection of tweaks**, but a small, modular system
that defines how the interactive shell behaves, renders context,
and integrates tools.

The design goal is long-term stability, low cognitive overhead,
and explicit ownership of responsibilities.

This repository treats the shell as a small interactive system,
not a collection of startup side effects.

---

## Philosophy

- `~/.bashrc` is a **bootstrap**, not an implementation
- All real logic lives in this repository
- Each file owns exactly one concern
- Interactive UI is **event-driven**, not constantly verbose
- Vertical space is cheap, horizontal space is expensive
- Context is shown only when it is relevant

This environment is designed to be:
- predictable
- debuggable
- portable across machines
- understandable months or years later

---

## Structure

```

shell/
├── README.md
├── bash-ui/
│   └── prompt.sh
├── aliases.sh
├── path.sh
├── lang/
│   └── rust.sh
└── tools/
└── direnv.sh

```

### `bash-ui/`

Owns the interactive prompt (PS1).

Implements a **reactive, event-driven terminal UI**:

- Context (user, path) is shown only on meaningful events
- Events include:
  - directory changes
  - terminal resize (SIGWINCH)
  - new tmux panes
  - visual reset (`clear`, Ctrl-L, observed as semantic events)
- Otherwise, only the action anchor (`$`) is shown

Context visibility is based on shell state observation,
not terminal output tricks or forced redraws.

This avoids repetition and reduces visual noise.

### `aliases.sh`

Shell ergonomics and command aliases.

Contains:
- quality-of-life aliases (`ls`, `bat`, `grep`)
- no logic outside alias definitions
- no UI concerns

### `path.sh`

Centralized PATH management.

Rules:
- only prepend directories that exist
- avoid duplicate PATH entries
- keep PATH logic out of `.bashrc`

### `lang/`

Language-specific toolchain initialization.

Each language gets its own file to avoid cross-contamination.

Currently:
- `rust.sh` → Rust toolchain

### `tools/`

Optional integrations with external tools.

These are explicit opt-ins, not assumptions.

Currently:
- `direnv.sh` → direnv integration

---

## Installation / Usage

1. Clone this repository to:

```bash
~/dev/env/shell
```

2. Keep `~/.bashrc` minimal and source only what you need.

Example `~/.bashrc`:

```bash
case $- in
  *i*) ;;
    *) return ;;
esac

shopt -s histappend checkwinsize

ENV_ROOT="$HOME/dev/env"

source "$ENV_ROOT/shell/path.sh"
source "$ENV_ROOT/shell/aliases.sh"
source "$ENV_ROOT/shell/lang/rust.sh"
source "$ENV_ROOT/shell/tools/direnv.sh"
source "$ENV_ROOT/shell/bash-ui/prompt.sh"
```

`.bashrc` is intentionally **not version-controlled**.
This repository is.

---

## Design Notes

* No global overrides unless semantically justified
* No hidden side effects
* No reliance on distro-specific defaults
* tmux, resize events, and shell state are treated explicitly
* The prompt is a **UI system**, not a string

---

## Non-Goals

This environment does **not** aim to:

* be flashy
* be framework-heavy
* support every shell
* be maximally configurable

It aims to be **correct, calm, and durable**.

---

## Maintenance

Changes to this repository should be:

* intentional
* motivated by real friction
* documented via commit messages

If something does not bother you in daily use,
it probably does not need to be changed.
