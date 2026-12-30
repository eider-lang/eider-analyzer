# eider-analyzer

**A language server for [Eider](https://github.com/eider-lang/eider-lang), for any editor that speaks LSP (3.17, over stdio).**

[Install](#get-started) · [Editors](#editor-setup) · [Everything it answers](docs/reference.md) · [Development](docs/development.md)

> [!WARNING]
> **Alpha.** It changes with Eider's minor versions: an eider-analyzer works only with a toolchain of the same MAJOR.MINOR. There are no
> binaries to download and no VS Code extension yet, so you build it from source and point your editor at it.

- **The compiler's own answers.** The Eider compiler is built in, so diagnostics, positions and types are exactly the compiler's.
- **Fixes, not only errors.** The compiler's edits are quick fixes, and a `match` that misses cases can get its missing arms.
- **Find your way.** Go to definition, references, hover, outline, folding, and a symbol search over every `.ei` file of the workspace.
- **Safe renames.** A rename covers every file that uses the name and is refused when it would bring new errors. Renaming a file
  updates its importers.
- **Hints where you write.** Completion, signature help, the types of `let` bindings, parameter names, and the capabilities each call needs.
- **Run and debug from the code.** Lenses on tests and on `main` tell the editor how to run them, or debug them with `lldb-dap`.
- **It keeps going while you type.** Outline, completion and navigation work in a file that doesn't parse at the moment.

## Get started

You need [Eider](https://github.com/eider-lang/eider-lang#get-started) 0.12 and clang 17 or newer.

```sh
git clone https://github.com/eider-lang/eider-analyzer.git
cd eider-analyzer
sh scripts/build.sh
target/bin/eider-analyzer --version    # eider-analyzer 0.12.0 (eider 0.12.0)
```

The server reads the toolchain's `core/` and `std/` while it runs. The build links them beside the binary, so leave it in `target/bin`,
or set `EIDER_ROOT` to the toolchain it was built with.

## Editor setup

**Neovim 0.11 or newer**, with the built-in client. Put your own path in `cmd`:

```lua
vim.filetype.add({ extension = { ei = "eider" } })
vim.lsp.config("eider_analyzer", {
  cmd = { vim.fn.expand("~/eider-analyzer/target/bin/eider-analyzer") },
  filetypes = { "eider" },
  root_markers = { "eider.toml", ".git" },
})
vim.lsp.enable("eider_analyzer")
```

With LazyVim this can sit in any plugin spec file next to its nvim-lspconfig setup: LazyVim configures only the servers in its
`opts.servers`, and its LSP keymaps and completion capabilities apply to every client.

**Helix:** a `[language-server.eider-analyzer]` with `command` set to the binary and `environment = { EIDER_ROOT = "..." }`.

**VS Code** needs a small extension that starts the binary as a language client.

**Claude Code:** this repository is a plugin marketplace; see [editors/claude-code](editors/claude-code/README.md).

**Other editors:** run the binary as a stdio language server for `*.ei` files.

The debug lenses need a few lines in the editor: [the handlers for VS Code and Neovim](docs/reference.md#debugging). For syntax
highlighting without a server there is [tree-sitter-eider](https://github.com/eider-lang/tree-sitter-eider).

## Examples

In the editor, this program

```rust
fn main() uses io {
    let x: i32 = "a"
    print(x)
}
```

gets the compiler's diagnostic on line 2:

```text
E0401 expected i32, found str
```

Without an editor, `--dump` prints what the server knows about a file. For this one, `demo.ei`:

```rust
fn double(n: i32) -> i32 { n * 2 }

fn main() uses io {
    let four = double(2)
    print(four)
}
```

```sh
target/bin/eider-analyzer --dump demo.ei | grep double
```

```text
sym 1 function double 0:1:4-1:10 0:1:1-1:35 in - | fn double(n: i32) -> i32
```

## More

| Page | Contents |
|---|---|
| [docs/reference.md](docs/reference.md#features) | every LSP request it answers, and with what |
| [The workspace index](docs/reference.md#the-workspace-index) | which files are searched, and when they are read again |
| [Renaming a file](docs/reference.md#renaming-a-file) | what is edited, and when a rename is refused |
| [Debugging](docs/reference.md#debugging) | the lenses, the launch configuration, and the handlers for editors |

## Limits

- **Not renamed:** import aliases, directories of modules, and symbols across packages that are not analysed together.
- **No hint on a declaration** for what its `uses` is inferred to be: the hints are on calls.
- **No debug adapter of its own:** `lldb-dap` and gdb read the debug information as it is.
- The exact wording, and what else a request leaves out, is in [Not provided](docs/reference.md#not-provided).

## Development

```sh
sh tests/run.sh                                      # build, then the tests
EIDER_TOOLCHAIN=../eider-lang sh scripts/build.sh    # with an eider-lang checkout
```

The build, the dependencies, versions, the layout and the tests are described in [docs/development.md](docs/development.md).

## License

Copyright 2026 klxdev. Licensed under the [Apache License, Version 2.0](LICENSE).
