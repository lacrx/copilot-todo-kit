# Copilot CLI todo kit

This kit gives GitHub Copilot CLI a task list for multi-step work. The current task shows in the footer:

```text
todo 2/5 > writing tests
```

It has three parts:

- **`todo`**, a small command that keeps one task list per project in a JSON file.
- **A `todo` skill** that tells the agent when and how to use the list.
- **`todo-statusline`**, a Copilot CLI status line script that reads the list and prints the footer.

It is a starting point, not a finished product. See [Finish it](#finish-it) for what is still unverified.

It is the companion to [copilot-orchestration-kit](https://github.com/lacrx/copilot-orchestration-kit) and [copilot-report-kit](https://github.com/lacrx/copilot-report-kit).

## Install

You need Python 3 and Copilot CLI.

```bash
git clone https://github.com/lacrx/copilot-todo-kit.git
cd copilot-todo-kit
./install.sh
```

Restart Copilot CLI. Remove the kit with `./install.sh --uninstall`. Your task lists stay.

The installer changes these paths:

| Path | Change |
|---|---|
| `~/.copilot/skills/todo` | Symlink into this checkout |
| `~/.local/bin/todo`, `todo-statusline` | Symlinks into this checkout |
| `~/.copilot/settings.json` | Sets `statusLine` to run `todo-statusline`. Other keys stay |

If `settings.json` has comments, the installer prints the snippet for you to add by hand.

## How it works

1. The agent runs `todo add`, `todo start` and `todo done` as it works.
2. `todo` writes the list to `~/.copilot/todos/<project>-<hash>.json`. The project is the git root of the current directory.
3. Copilot CLI runs `todo-statusline` on each refresh and pipes session JSON to it. The script reads `cwd` from that JSON, finds the same file and prints one line.

The status line prints nothing when the list is empty. It never writes to stderr and always exits 0.

## Commands

```bash
todo add "Write tests" "Fix CI"          # add tasks
todo add "Deploy" --after 2              # a task that waits on task 2
todo start 1 --form "writing tests"      # mark in progress, with a footer label
todo done 1                              # mark done
todo block 3 --on 2                      # add a dependency; cycles are refused
todo rm 4                                # tombstone
todo list [--all] [--json]               # show the list
todo clear                               # empty the list
todo line                                # the footer text
todo path                                # the file in use
```

Status runs pending, then in progress, then completed. Deleted is a tombstone. Only one task is in progress at a time: `todo start` moves the previous one back to pending.

## Settings

| Variable | Default | Effect |
|---|---|---|
| `TODO_DIR` | `~/.copilot/todos` | Where the lists live |
| `TODO_FILE` | none | Use this one file for every project |
| `TODO_STATUSLINE_PREFIX` | none | A command whose output goes above the todo line |
| `COPILOT_HOME` | `~/.copilot` | Copilot CLI config folder |
| `BIN_DIR` | `~/.local/bin` | Where the scripts are linked |

To keep an existing status line, wrap it. Set `statusLine.command` to this:

```text
TODO_STATUSLINE_PREFIX=~/.copilot/my-statusline.sh ~/.local/bin/todo-statusline
```

Copilot CLI 1.0.52 and later accept a plain shell command there.

## Finish it

This section is for the agent that finishes the kit. Work through each task, then run the tests.

1. **Check the status line setting.** Run `copilot --version`. Check `statusLine` in the [config reference](https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-config-dir-reference). Older builds read `config.json`, not `settings.json`. They also need `"experimental": true` and `"experimental_flags": ["STATUS_LINE"]`. Make the installer handle the installed version.
2. **Check the footer refresh.** Ask Copilot for a three-step task. Watch whether the footer changes after each `todo` call, or only after the reply. If it lags, try `statusLine.refreshInterval`. Record the result in this README.
3. **Check the payload.** Point `statusLine.command` at `tee /tmp/payload.json`. Confirm that `cwd` is present. If it is not, find the field that is, and update `todo-statusline`.
4. **Check `allowed-tools`.** Confirm that `shell(todo:*)` in the skill front matter is the right syntax. Confirm that it lets `todo` run without a prompt. Change it if not.
5. **Check skill pickup.** Run `/skills` and confirm that `todo` is listed. Give a multi-step task without naming the skill, and confirm that the agent uses it.
6. **Consider the built-in todo tool.** Copilot CLI has its own SQL-based todo tool. The agent may use it instead of `todo`. If so, add this line to `~/.copilot/copilot-instructions.md`: "Use the `todo` command for task lists, not the built-in todo tool."
7. **Optional: a Windows port.** The scripts are Python. `statusLine.command` on Windows needs a `.cmd` wrapper that calls `python`.

Done when `python3 -m unittest discover -s tests` passes and the footer shows `todo 1/3 > ...` during a real session.

## Test

```bash
python3 -m unittest discover -s tests
```

## License

MIT
