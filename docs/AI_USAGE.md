# AI usage disclosure

This fork was developed with heavy use of an AI coding agent, and that should
not be a secret. If you see this project published somewhere, you are meant to
know that AI was involved.

## What was used

- AI coding agent: **SubQ Savant 1.4 Free**, running in the **OpenCode** agent
  harness.
- It was used for: code changes, shell/kernel debugging sessions, image
  inspection, installer changes, documentation (including this file) and
  commit messages.
- The human maintainer reviewed the changes and ran every test on a physical
  Galaxy Watch SM-R800 (flashing, adb, button tests, battery runs).

## What that means for you

- AI-generated code and text can contain mistakes. Treat everything here as
  reviewed-but-verify, especially anything that flashes your watch.
- The changes in this fork were tested on real hardware where possible, but
  some kernel-side work is untested because it needs a kernel build.
- This disclosure covers this fork. The upstream project
  [Depth118/galaxy-watch-wearos](https://github.com/Depth118/galaxy-watch-wearos)
  is a separate work by its own authors; their process is their business.

## Why disclose it

People using, trusting or contributing to a project deserve to know how its
code was made. Hiding AI use is how projects lose trust.
