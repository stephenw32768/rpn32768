# AGENTS.md

Guidance for coding agents working in `rpn32768`, a dependency-free command-line RPN calculator written in Ruby.

## Repository Layout

- `src/sh/rpn` — POSIX shell wrapper installed to `PREFIX/bin/rpn`. Wraps interactive invocations (no arguments) in `rlwrap -C rpn32768` when available, storing history under `${XDG_STATE_HOME:-$HOME/.local/state}/rpn32768`, and runs `ruby -I "$install_dir" "$install_dir"/rpn32768.rb`.
- `src/ruby/rpn32768.rb` — CLI entry point. Handles one-shot CLI arguments, piped/stdin expressions (`parse_file`), and the interactive `rpn>` REPL (`interactive`). Strips `#` comments.
- `src/ruby/librpn32768.rb` — Core `RPN32768` module containing `Stack`, `StackUnderflowException`, and `Evaluator` (token `Sequence`, `Help` loader, alias definitions, numeric parsing, and operation dispatch).
- `src/ruby/librpn32768/exceptions.rb` — `RPNException`, `ParseException`, and `OperandOutOfRangeException`.
- `src/ruby/librpn32768/operations.rb` — `Operation` base classes (`StackOperation`, `SecondaryStackOperation`, `HeapOperation`), all built-in operator classes, and `Alias`.
- `rpn32768help.txt` — Operator help text loaded lazily by `Evaluator#help` from `Dir.pwd` or `$LOAD_PATH`.
- `test/evaluator_test.rb` — `Test::Unit::TestCase` test suite (`EvaluatorTest`).
- `Rakefile` — `test` and `install[PREFIX]` tasks.

## Commands

Run commands from the repository root so `Evaluator#help` can find `./rpn32768help.txt`.

- **Run tests:** `rake test` (or `ruby test/evaluator_test.rb`)
- **Run CLI without installing:** `ruby -I src/ruby src/ruby/rpn32768.rb <expression...>`
- **Install:** `rake install[PREFIX]` (rewrites `install_dir=` in `src/sh/rpn` into `PREFIX/bin/rpn`, and copies `src/ruby/*` plus `rpn32768help.txt` into `PREFIX/share/ruby/rpn32768`)
- **Bundle single-file executable:** `rake bundle` (writes `./rpn`) or `rake 'bundle[PATH]'` (combines the Ruby sources, optional `rlwrap` re-exec, and `rpn32768help.txt` via `__END__`/`DATA`)

No external gems or Bundler are used. `rake bundle` is an optional packaging step. Target Ruby >= 2.0 compatibility (standard Debian stable Ruby; avoid unnecessary newer-only syntax or external dependencies).

## Architecture & Conventions

### Adding or Modifying Operations

1. **Implement the class** in `src/ruby/librpn32768/operations.rb` as a subclass of:
   - `StackOperation` (access main stack via `s`)
   - `SecondaryStackOperation` (access `s` and `secondary`)
   - `HeapOperation` (access `s`, `heap`, `HEAP_SIZE = 65536`, and `check_address`)
2. **Auto-discovery:** `Evaluator#initialize` scans `ObjectSpace.each_object(Class)` for subclasses of the three base classes above that define a public `perform` method, registering every string in `names` automatically. There is no separate registry to update.
3. **Naming & stack order:**
   - `Evaluator#eval` lowercases tokens (`arg.chomp.downcase`), so entries in `names` must be lowercase.
   - `s.pop` returns the top (right-hand) operand first; pop the divisor/exponent/shift count before the left-hand operand.
   - `Stack#pop` raises `StackUnderflowException` when empty instead of returning `nil`.
   - Watch integer division in Ruby (e.g., use float literals like `9.0` / `5.0` when floating-point output is intended, as in `ftoc` and `ctof`).
4. **Help documentation:** Add or update the operator's block in `rpn32768help.txt`:
   - Entries are separated by blank lines.
   - The first line must be `<canonical_op_name> <short description>`, followed by the full description and examples.
   - `<canonical_op_name>` must exactly match a registered operator name in `@operations`; otherwise `help full` raises `NoMethodError` (`nil.names`).
   - Do not put comments or stray prefixes before an entry's first line.
5. **Tests:** Add unit tests in `test/evaluator_test.rb` covering normal behavior and edge cases (including integer vs. float inputs where relevant).

### Output Contract

- Operations that produce output (e.g., `.`, `.b`, `.x`, `.o`, `.s`, `help`) `yield` values to the block passed to `Evaluator#eval`.
- In `interactive` mode (`src/ruby/rpn32768.rb`), yielded `String` values ending in `"\n"` are printed with `puts(x)`; all other yielded values are printed with `print("#{x} ")` followed by a newline at end of input. Line-oriented output like `help` must end each yielded line with `"\n"`.

### Style & Scope

- Use 2-space indentation.
- Preserve the SPDX-License-Identifier and copyright header (`Copyright (c) 2007-2027 Stephen Williams`) on existing files and include them on new Ruby source/test files. Keep the ending year in the copyright header up to date when making changes in a new year.
- When committing changes as an agent, include a `Co-authored-by:` trailer in the commit message.
- If adding new files under `src/ruby/`, ensure `Rakefile`'s `install` task still copies them (`FileUtils.copy_entry('src/ruby', install_dir)` copies recursively).
- Keep changes focused on the task; existing `#noinspection` comments in `librpn32768.rb` and `operations.rb` are intentional RubyMine/IDEA annotations.
- Note that `Evaluator` is not thread-safe and `show_help` does not currently downcase its `help <op>` lookup argument.
- Note that `src/ruby/librpn32768.rb` has `StackUnderflowException#initialize(msg = 'stack underflow', stack)` (optional argument before required). Avoid changing existing public signatures unless requested.

## Verification

After making changes, run `rake test` from the repository root and report the result. When editing help text or CLI behavior, verify `help`, `help full`, and `help <op>` as well.
