# Shell Environment

A minimal, modular shell runtime.

This repository defines how the interactive shell behaves:

* environment (PATH, tools)
* ergonomics (aliases)
* UI (prompt)

It is designed as a small system, not a collection of tweaks.

---

## Principles

* One concern per file
* Explicit over implicit
* No hidden side effects
* Terminal is the rendering layer
* Shell owns context and state

---

## Structure

```
shell/
├── bash-ui/        # prompt (UI layer)
├── aliases.sh      # ergonomics
├── path.sh         # PATH management
├── lang/           # language toolchains
└── tools/          # optional integrations
```

---

## Usage

`.bashrc` should only bootstrap:

```bash
source "$ENV_ROOT/shell/path.sh"
source "$ENV_ROOT/shell/aliases.sh"
source "$ENV_ROOT/shell/lang/rust.sh"
source "$ENV_ROOT/shell/tools/direnv.sh"
source "$ENV_ROOT/shell/bash-ui/prompt.sh"
```

---

## Non-goals

* no frameworks
* no plugin systems
* no implicit behavior

---

## Philosophy

Keep it small, explicit, and stable.

---

# bash-ui

Prompt (PS1) as a minimal UI layer.

---

## Model

The prompt renders two things:

```
context → identity + path
state   → action line
```

Example:

```
user@host
~/project
+ $
```

or:

```
$
```

---

## Behavior

Context is shown only when needed:

* directory change
* terminal resize
* new tmux pane
* explicit reset (clear)

Otherwise only the action line is rendered.

---

## State

State is encoded as symbols:

* `+` → active virtual environment

Future states can be composed:

```
+* $
```

---

## Design

* event-driven (not constantly verbose)
* no forced redraws
* no terminal hacks
* pure Bash

---

## Scope

This layer only handles:

* prompt rendering
* state observation
* layout

It does not manage:

* aliases
* tools
* environment

---

## Principle

The prompt is a function:

```
prompt = render(context, state)
```
