# pfwd-registry

A small bash registry for local port forwards. One JSON file, duplicate checks
on `local`/`proto`, and a compact table for copy/paste.

## Why
Keeping forwards in shell history gets messy fast. This tracks the intent in a
file that can be read, diffed, and removed without scanning running processes.

## Behavior
- `add` stores name, local port, remote host, remote port, and proto.
- A `local`/`proto` pair must be unique; `tcp` and `udp` do not collide.
- `list` prints a fixed-width table and `no forwards` on an empty registry.
- `remove` deletes by name and exits non-zero when the name is missing.
- `check` reports `free` or `conflict` for a proposed local port.
- Names are lowercase slugs: letters, digits, `_`, and `-`.

## Usage
```sh
bin/pfwd --registry ./ports.json add --name pg --local 15432 --remote-port 5432
bin/pfwd --registry ./ports.json list
bin/pfwd --registry ./ports.json check --local 15432
bin/pfwd --registry ./ports.json remove --name pg
```

Example table:

```
NAME         LOCAL  PROTO  REMOTE
pg           15432  tcp    127.0.0.1:5432
```

## Config
`config/pfwd.yml` is a sample. Point `PFWD_CONFIG` at a copy to set the default
registry path and proto. `--registry` still wins for one-off runs.

## Edge cases
- Ports must be integers in 1..65535.
- The registry is rewritten in place; keep a backup if it matters.
- Concurrent writers are not locked, so serialize updates in scripts.

## Tests
```sh
./tests/run_tests.sh
```
