# eval-notify

`eval-done` fires a desktop notification when a training or evaluation run
finishes. It reads a small TOML config, resolves an available backend, and
keeps the last few metric lines in the notification body.

## Behaviour

- Backend order: value from config, then `notify-send`, then `osascript`,
  then a terminal bell fallback.
- The body starts with a status word (`ok`, `interrupted`, `failed (CODE)`)
  followed by up to `summary_lines` metric lines.
- Metric lines match loss, score, metric, epoch, step or accuracy; when
  nothing matches the last non-empty lines are used instead.
- `--dry-run` prints the payload without touching the desktop.
- `--print-backend` reports the resolved backend and exits.

## Usage

```sh
bin/eval-done --log runs/latest.log --status 0
cat runs/latest.log | bin/eval-done --title "nightly eval" --dry-run
bin/eval-done --config config/eval-notify.toml --print-backend
```

Dry-run output for a short run log:

```
[dry-run:terminal] nightly eval
status: ok
epoch 19 loss 0.398
```

## Config

`config/eval-notify.toml` holds flat sections with string or integer
values. Lines starting with `#` are comments; surrounding quotes are
removed on read. Tilde paths are stored verbatim and not expanded.

## Caveats

- Arrays, nested tables and booleans are ignored by the reader.
- Backend probing depends on `PATH`, so cron jobs should pin `backend`.
- `notify-send` timeouts are rounded to whole seconds.

## Tests

```sh
tests/run-tests.sh
```
