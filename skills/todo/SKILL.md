---
name: todo
description: Track multi-step work with a task list that shows in the Copilot CLI footer. Use for any task with three or more steps, when the user gives a list of tasks, or right after new instructions. Skip it for a single trivial task or a purely conversational request.
allowed-tools: shell(todo:*)
---

# Task list

Keep the plan in the `todo` command, not in prose. The footer shows the count and the
task in progress, so the user sees where you are.

## Rules

- Create the list first: one task per step, with a short imperative subject.
- Mark a task in progress **before** you start it. Exactly one task is in progress.
- Mark a task done **as soon as** it is finished. Never batch completions.
- Never mark a task done if tests fail, the work is partial or an error is unresolved.
  Keep it in progress, and add a new task for the blocker.
- Pass `--form` with a present-continuous label, such as "writing tests". The footer
  shows it while the task is in progress.
- Use `--after` or `todo block` for a real dependency. `todo` refuses a cycle.
- When the work is finished, leave the list as it is. The user clears it.

## Commands

```bash
todo add "Write tests" "Fix CI" "Update docs"    # several tasks at once
todo add "Deploy" --after 2                      # a task that waits on task 2
todo start 1 --form "writing tests"              # mark in progress
todo done 1                                      # mark done
todo block 3 --on 2                              # 3 now waits on 2
todo rm 4                                        # tombstone a task
todo list                                        # show the list
todo clear                                       # empty the list
```

Each command that changes the list prints it, so you do not need a `todo list` after it.

The list belongs to the project: the git root of the current directory. A second agent
in the same checkout shares it, so use one agent per checkout.
