# eider-lsp for Claude Code

Gives Claude Code code intelligence for Eider (`.ei`) files through eider-lsp:
diagnostics after edits, go to definition, references, hover.

```sh
sh scripts/build.sh                                               # builds target/bin/eider-lsp
ln -s "$PWD/target/bin/eider-lsp" ~/.local/bin/              # or any other directory on your PATH
claude plugin marketplace add eider-lang/eider-lsp           # this repository is the marketplace "eider"
claude plugin install eider-lsp@eider
```

Claude Code starts `eider-lsp` from your PATH. The link must point into `target/bin`, where the build puts the toolchain's
sources beside the server. Restart Claude Code after installing.
