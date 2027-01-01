# eider-lsp: reference

What the server answers, request by request. Installing it and setting up an editor are in the [README](../README.md).

It speaks LSP 3.17 over stdio and gets its knowledge of a program from the Eider compiler
itself (`compiler/ide.ei`'s `ide.analyze`), so diagnostics, positions and types are exactly
the compiler's.

## Features

| LSP | What you get |
|---|---|
| `publishDiagnostics` | the compiler's diagnostic (code, message, `help:` line), for the open file and for an imported module the error is in; E0112 "no `main`" only for the package's main file (eider.toml `main`) |
| `codeAction` (quickfix) | the compiler's machine-applicable fix as an edit (also for lints) |
| `eider/expand` (custom) | the specializations of reflective bodies for the symbol at a position: `[{name, text}]`, the text as Eider source under a comment naming the call that asked for it (`eiderc expand`) |
| `documentSymbol` | hierarchical: types with their fields/variants and methods, variants with their fields, functions (with their loop labels, `outer: for`), constants, traits, tests |
| `definition`, `references` | every name the checker resolved: locals, parameters, items, fields, methods, variants, module aliases, across modules; an import's last path segment and its alias (`sys` of `import core.sys`, `fs` and `files` of `import std.{fs as files}`) and the module segment of a namespace use (`bytes` of `std.bytes.eq`) go to the module's file |
| `hover` | the symbol's signature or type, what it is and where, and the checker's type at the cursor; a type alias shows its target (`type Handler = fn(Request) -> Response`); a module its dotted name (`module std.bytes`), a package namespace (`std` of `import std`) what it is; prelude items the checker records no reference for (`From` in `impl From[E] for T`) and built-in types (`Ref`, `List`, `Map`, ...) get their declaration or a short description |
| `formatting` | `eiderc fmt`'s canonical layout (the compiler's `fmt.ei`) as one edit over the whole buffer; `[]` when it is already formatted, `null` when the buffer does not lex; needs no analysis |
| `rename`, `prepareRename` | a function, method, type, variant, field, constant, trait, parameter, local or label, from its declaration or any use, in every file the compiler resolved a use in; refused (with the reason, as a `RequestFailed` error) for a module (rename its file: see `workspace/willRenameFiles`), a test, `self`, a name that is not an identifier or is a keyword, a symbol or a use outside the workspace (the toolchain's `core`/`std`), and when analysing the program again with the edits applied reports more errors of a kind than before (a name already taken in the scope). Nothing is applied by the server: the answer is a `WorkspaceEdit` (`changes`) |
| `signatureHelp` | (triggers `(` and `,`) the signature of the function, method, variant or record constructor being called, the parameters (a method's `self` left out) and the one the cursor is in: by position, or the parameter a named argument names; `null` outside a call |
| `inlayHint` | the type of a `let`/`let mut` binding written without one (`: Point`, the checker's type of the binding) and the parameter name in front of each positional argument (`by:`; not for an argument that is the parameter's own name, nor a named argument) of a call to a function, method, variant or record constructor; and the capabilities a call needs from its caller (` uses io, net` after the call's closing parenthesis; the compiler's `caps`, so capability parameters and `uses R` are resolved; a call that needs none has no hint). `initializationOptions.capabilityHints: false` turns the capability hints off |
| `workspace/symbol` | the types, variants, functions, methods, constants and traits whose name contains the query as a subsequence, ignoring case; whole-name, prefix and substring matches first, at most 200. Searched: the open documents' analyses (the modules they import included, the toolchain's not) and the workspace index, which has every `.ei` file under the workspace folders, open or not (see [The workspace index](#the-workspace-index)) |
| `codeLens` | on each `test` block, `Run test` (the command `eider.runTest` with the document's URI and the test's name; the client runs `eiderc test <file> --filter <name>`) and `Debug test`; on `fn main`, `Debug`. The debug lenses are the command `eider.debug` with one argument that says what to build and what to run (see [Debugging](#debugging)) |
| `workspace/executeCommand` | `eider.debugConfig`: the launch configuration for `lldb-dap` (DAP) of the program or test a debug lens names |
| `workspace/willRenameFiles` | for a renamed or moved `.ei` file, the `WorkspaceEdit` that keeps its importers compiling: the module path in each dotted import of it (`import app.util`, `import app.util as u`, a member of a group), the qualifier of each use when the last segment changes and the import has no `as` (`util.double(2)`), and `entry`/`main` in eider.toml when they name the file (see [Renaming a file](#renaming-a-file)) |
| `codeAction` (quickfix) | besides the compiler's fixes, for a non-exhaustive `match` (E0101): "Add the missing arm `Tri(_, _)`", the arm for the value the message names, before the match's closing brace; and, when the help lists more unhandled values, "Add all N missing arms", one arm per value (the message's first, then the help's in order). The compiler lists at most 13 values; when there are more the title is "Add the 13 listed missing arms" and applying the fix again adds the next ones |
| `foldingRange` | multi-line items (from their full spans) and runs of import statements (a group across lines, `import std.{` ... `}`, included) |
| `semanticTokens/full` | namespace (import aliases, path segments naming a module), type, enumMember (variants), property (fields), function, method, parameter, variable (locals, constants with `readonly`), interface (traits); `declaration` on definitions |
| `completion` | names in scope at the cursor (locals before it, items, aliases and package namespaces, the prelude's types, variants and traits: Option, Ordering, Less, Copy, From, Default, ...; keywords); after `.`: the module's items that can be used here, or the fields and methods of the receiver's type, or the built-in methods of List/String/str/Map/Option/Result/Ref/Box/Mutex/Chan/Task, then the operation-trait methods (`copy`, `compare`, `to_string`, ...) and `take`/`replace`; after a type name also `default` and `from`; module paths: after `import ` the packages (`std`, `core`, the package's own name, its eider.toml dependencies; in no package, the modules beside the file), after `import a.` and in a group's `{ }` the modules and directories of modules of `a` (std and core in the toolchain, a dependency through eider.lock); in code, after a namespace `std.` its modules and after `std.time.` the module's public items |

### The workspace index

`workspace/symbol` and file renames need to know every Eider file of the workspace, not
only the open ones. The index (`lsp_index.ei`) holds the symbols of every `.ei` file under
the workspace folders of `initialize`; for an open document outside every folder, also
under its package root (the nearest directory with `eider.toml`). Directories named
`target` or `node_modules` and entries whose name starts with `.` (`.git`, `.vendor`) are
skipped, and files over 2 MiB are listed without symbols.

A file's symbols come from a lexical scan of its text (`lsp_standin.ei`), with no analysis,
so indexing costs one read and one pass per file. The index is built by the first request
that needs it. It is refreshed when the client reports a change (`didSave`,
`workspace/didChangeWatchedFiles`, `workspace/didCreateFiles`, `didRenameFiles`,
`didDeleteFiles`): the directories are listed again and only files whose size or
modification time changed are scanned. The server asks the client to watch `**/*.ei`
(`client/registerCapability`) when the client supports dynamic registration of
`didChangeWatchedFiles`. With a client that sends no file events, a request walks the
directories again when the last walk is two seconds old (or twenty times its own duration,
on a slow disk). An open document is never read from the index: its symbols come from the
analysis of the buffer.

### Renaming a file

A module is named by its file, so a rename changes what importers must write. The server
advertises `workspace.fileOperations.willRename` for `**/*.ei`; a client that supports it
(VS Code; Neovim with a file-operations plugin such as nvim-lsp-file-operations) sends
`workspace/willRenameFiles` before the rename and applies the edit it gets back.

The edit is all or nothing. Whether an import names the file is decided the way the
compiler resolves it, with the text of open documents in place of the disk's. When the
last segment changes and the import has no `as`, the uses `old.name` become `new.name`;
if the importer also uses the old or the new name for something else (a local named
`util`), the uses stay and the import becomes `import app.tools as util`, which is the same
program. The answer is `null` (and the server's log says why) when an importer cannot be
rewritten with certainty: a quoted import of the file (`import "util.ei"`), a new name that
is not an identifier, a package's default entry module (`<package>.ei` with no `entry`
line in eider.toml), a move out of the package, and a move of a file whose own imports are
relative to its directory (a file in no package, or one with a quoted import). Renaming a
directory is not handled: the request is sent for files only.

### Debugging

A program built with `-g` has DWARF debug information that names the `.ei` files, lines,
variables and types, so lldb and gdb debug it directly (eider-lang's
`docs/site/guide/debugging.md`). There is no Eider debug adapter and none is needed: the
client builds a debug binary and starts `lldb-dap` on it. The server supplies both steps.

A debug lens is the client command `eider.debug` with one argument:

```json
{
  "kind": "test",
  "uri": "file:///work/shop/app.ei",
  "file": "/work/shop/app.ei",
  "test": "total doubles",
  "cwd": "/work/shop",
  "dir": "/work/shop/target/debug",
  "build": ["eiderc", "build", "--test", "-g", "--no-opt", "/work/shop/app.ei", "-o", "/work/shop/target/debug/app-test"],
  "program": "/work/shop/target/debug/app-test",
  "args": [],
  "env": { "EIDER_TEST_FILTER": "total doubles" }
}
```

`kind` is `test` or `program` (the lens on `fn main`: no `test`, an empty `env`, no
`--test`, and the program is `target/debug/<file stem>`). `cwd` is the package root. The
client creates `dir` (eiderc does not create the output's directory), runs `build` (replace
`eiderc` with `eider eiderc` or the toolchain's path if it is not on the PATH), then asks
for the launch configuration with `workspace/executeCommand`, command `eider.debugConfig`
and the same object as its one argument (only `uri` and `test` are read):

```json
{
  "name": "Debug test \"total doubles\"",
  "type": "lldb-dap",
  "request": "launch",
  "program": "/work/shop/target/debug/app-test",
  "args": [],
  "cwd": "/work/shop",
  "env": ["EIDER_TEST_FILTER=total doubles"],
  "preRunCommands": ["command script import /path/to/toolchain/debug/eider_lldb.py"]
}
```

`preRunCommands` loads the toolchain's lldb printers (String, List, Map and enums print as
written); it is left out when the toolchain has no `debug/eider_lldb.py`. The test binary
runs the tests whose name contains `EIDER_TEST_FILTER`, so a test whose name is part of
another's runs with it.

VS Code (in the extension that starts the server; the `lldb-dap` extension provides the
debugger type):

```ts
vscode.commands.registerCommand("eider.debug", async (target) => {
  await fs.promises.mkdir(target.dir, { recursive: true });
  await run(target.build, { cwd: target.cwd });   // your process helper; stop if it fails
  const config = await client.sendRequest("workspace/executeCommand", {
    command: "eider.debugConfig",
    arguments: [target],
  });
  await vscode.debug.startDebugging(vscode.workspace.workspaceFolders?.[0], config);
});
```

Neovim with nvim-dap (an adapter named `lldb-dap`: `dap.adapters["lldb-dap"] = { type =
"executable", command = "lldb-dap" }`):

```lua
vim.lsp.commands["eider.debug"] = function(command, ctx)
  local target = command.arguments[1]
  vim.fn.mkdir(target.dir, "p")
  vim.system(target.build, { cwd = target.cwd }, vim.schedule_wrap(function(out)
    if out.code ~= 0 then return vim.notify(out.stderr, vim.log.levels.ERROR) end
    local client = vim.lsp.get_client_by_id(ctx.client_id)
    client:request("workspace/executeCommand",
      { command = "eider.debugConfig", arguments = { target } },
      function(_, config) require("dap").run(config) end)
  end))
end
```

Code lenses are shown with `vim.lsp.codelens.refresh()` and run with
`vim.lsp.codelens.run()`. With another adapter (gdb's DAP mode, CodeLLDB), take `program`,
`args`, `cwd` and `env` from the target and write the configuration that adapter expects;
gdb's printers are `debug/eider_gdb.py`.

### Not provided

- **Renaming an import alias**, renaming a directory of modules, and renaming a symbol
  across packages that are not analysed together: the references the compiler gives are
  per analysis.
- **What a function's `uses` is inferred to be** as a hint on the declaration: the hints
  are on calls.
- **A debug adapter of its own**: lldb-dap and gdb read the debug information as it is.

Documents are kept in memory (full sync; ranged changes are applied too) and passed to the
compiler as overlays. Analysis is debounced: a burst of edits is analysed once, when the
input queue is empty, or when a request needs it. While a buffer doesn't lex or parse, the
compiler has no symbols to give, so a lexical scan of its tokens (lsp_standin.ei) keeps
outline, completion and navigation going. Positions are converted between Eider's columns
(Unicode scalars) and LSP's UTF-16 code units using the document text. Malformed input
(bad headers, bad JSON, wrong types) gets a JSON-RPC error or a log line on stderr, never a
crash; stdout carries only the protocol.

The package root of a file is the nearest directory with an `eider.toml`.

