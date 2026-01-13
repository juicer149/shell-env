# bash-ui

Event-driven shell UI primitives for Bash.

This repository provides a **reactive, state-aware prompt system**
implemented in pure Bash.

This is **not** a theme, a dotfile collection, or a prompt string.
It is a minimal TUI system with explicit semantics and lifecycle.

---

## What this is

- A **shell UI layer**
- Event-driven, not continuously rendered
- Context is shown only when something *meaningful* happens
- Zero dependencies beyond Bash and POSIX tools
- Designed to be embedded into larger environment systems

---

## Core model

The prompt observes shell state and reacts to events:

- `PWD` change        → navigation
- `SIGWINCH`          → layout invalidation
- explicit redraw     → visual reset

It therefore has two visual modes:

```

$

```

or:

```

user@host
~/path
$

```

Context is **sticky but transient**:
- it appears when useful
- it disappears when redundant

This reduces visual repetition and cognitive load.

---

## Design principles

- **UI is data, not decoration**
- **Vertical space is cheap**
- **Horizontal space is expensive**
- **Context should be earned, not spammed**
- **State is explicit and observable**

---

## Architecture

- `prompt.sh` owns:
  - prompt state
  - event observation
  - layout decisions
- No global shell mutation beyond:
  - `PS1`
  - `PROMPT_COMMAND`
  - one signal handler (`SIGWINCH`)
- No aliasing or overrides by default

The file is safe to source multiple times.

---

## Integration

This repository is intended to be consumed by
a higher-level environment bootstrap system.

Typical usage:

```bash
source /path/to/bash-ui/prompt.sh
````

No installation logic is performed here.
That responsibility belongs to the calling environment.

---

## Non-goals

* No plugin system
* No theme engine
* No git / venv / clock indicators
* No framework abstractions

Those may be layered **above**, but never inside this core.

---

## Status

Stable core.
Expected to evolve slowly and deliberately.
EOF
