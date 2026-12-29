# corebug-scout

A small, reproducible lab for finding and verifying real GNU Coreutils bugs on Linux, with patches and GitHub Actions checks.

**Author:** Vaibhav (legal name)  
**GitHub:** https://github.com/thisisforlearn  
**Hugging Face:** https://huggingface.co/neko-i-am-a-cat  
**GitLab:** https://gitlab.com/neko-meow

## What this project is

`corebug-scout` documents 3 recent, real GNU Coreutils bugs, reproduces them on Linux, and verifies both sides:

- the bug is **present** on a known-buggy baseline (`coreutils v9.13`)
- the bug is **fixed** after applying the upstream patch

GitHub Actions builds the buggy and patched versions and runs the repro scripts so the result is visible in CI.

## The 3 bug cases

| # | Tool | Bug | Upstream fix | Case doc |
|---|---|---|---|---|
| 1 | `cat` | Data loss when stdout is a regular file with a shared file offset and input is a pipe (splice path) | coreutils/coreutils#573 / commit `36ebb9cb87` | [docs/bugs/cat-shared-offset.md](docs/bugs/cat-shared-offset.md) |
| 2 | `sleep` | `sleep --` (option delimiter with no operand) was not diagnosed as missing operand | commit `be28f8572d` | [docs/bugs/sleep-missing-operand.md](docs/bugs/sleep-missing-operand.md) |
| 3 | `coreutils` (multicall) | `coreutils --list <extra>` accepted extra operands instead of failing | coreutils/coreutils#549 / #570 / commit `fe71ff3d6f` | [docs/bugs/coreutils-list-extra-operand.md](docs/bugs/coreutils-list-extra-operand.md) |

## How verification works

Each repro script supports:

```sh
./repro/<case>.sh --expect buggy  --bin <path-to-buggy-build-src>
./repro/<case>.sh --expect fixed  --bin <path-to-fixed-build-src>
```

- `--expect buggy` exits **0** only when the buggy behavior is observed (the bug is confirmed).
- `--expect fixed` exits **0** only when the correct/fixed behavior is observed.

This means CI does not "pass by accident": it proves the bug exists on the baseline and is gone after the patch.

## Run locally (Linux)

Prereqs: `git`, `autoconf`, `automake`, `autopoint`/gettext, `bison`, `gperf`, `gcc`, `make`, `python3`.

```sh
# build buggy baseline (v9.13)
./scripts/build-coreutils.sh --version v9.13 --out build-buggy

# build fixed (v9.13 + patches)
./scripts/build-coreutils.sh --version v9.13 --out build-fixed --apply-patches

# run a repro
./repro/sleep-missing-operand.sh --expect buggy --bin "$PWD/build-buggy/src"
./repro/sleep-missing-operand.sh --expect fixed --bin "$PWD/build-fixed/src"
```

## GitHub Actions

The workflow [`.github/workflows/verify-bugs.yml`](.github/workflows/verify-bugs.yml) runs a matrix over `buggy` and `fixed` builds on `ubuntu-latest`. It:

1. checks out this repo
2. clones GNU coreutils at `v9.13`
3. applies case patches for the `fixed` matrix leg
4. builds coreutils
5. runs every repro with the expected mode

A green workflow means the bugs were reproduced on the buggy build and the fixes were verified on the patched build.

## Official source locations

The official places where the code is available are:

1. GitHub: https://github.com/thisisforlearn/corebug-scout
2. GitLab: https://gitlab.com/neko-meow/corebug-scout [note: the most up to date one will be GitHub]
3. Email request at the following email (sorted by priority)
   - a. nekomeowpurr@proton.me
   - b. nekosite@proton.me (backup)

## Commit / contribution rule

The code can be committed by using the official project links that are in this README:

through:

1. GitHub.com
2. by e-mail

Priority (are given):

- a. nekomeowpurr@proton.me
- b. nekosite@proton.me (backup)

And if you want to give some suggestion for the project then you can email by suggestion.

## License

GNU GENERAL PUBLIC LICENSE
Version 3, 29 June 2007

Copyright (c) 2026 Vaibhav (corebug-scout)

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

Full license text: [LICENSE](LICENSE)  
GPL-3.0: https://www.gnu.org/licenses/gpl-3.0.en.html
