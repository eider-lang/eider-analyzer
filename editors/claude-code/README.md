# eider-lsp for Claude Code

Gives Claude Code code intelligence for Eider (`.ei`) files through eider-analyzer:
diagnostics after edits, go to definition, references, hover.

```sh
sh scripts/build.sh                                               # builds target/bin/eider-analyzer
ln -s "$PWD/target/bin/eider-analyzer" ~/.local/bin/              # or any other directory on your PATH
claude plugin marketplace add eider-lang/eider-analyzer           # this repository is the marketplace "eider"
claude plugin install eider-lsp@eider
```

Claude Code starts `eider-analyzer` from your PATH. The link must point into `target/bin`, where the build puts the toolchain's
sources beside the server. Restart Claude Code after installing.
