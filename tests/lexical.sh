#!/bin/sh
# The lexical stand-in (lsp_standin.ei), which keeps outline, completion and navigation going
# when the compiler has no symbols for a buffer: `eider-lsp --dump-lexical` of each
# tests/lexical/*.ei against the golden <name>.out next to it (BLESS=1 rewrites them).
# fixtures/syntax.ei (linked as tests/lexical/syntax.ei) has every form since
# docs/compiler.md C8.2: no local named `mut`, `for (k, v)` and `|inout x|` bindings, type
# aliases with their targets, `std/fs` found through the toolchain, labels not taken for names.
# fixtures/dotted/lexical.ei (linked as tests/lexical/dotted.ei; "C8.26") has every dotted
# import: a module per group member, aliases, the std namespace (`std.random.below`: the
# module segment and the item), the package's own modules found from its eider.toml.
cd "$(dirname "$0")/.." || exit 1
root=$(pwd)
server=$root/target/bin/eider-lsp
here=$root
. scripts/env.sh
lang=$toolchain
T=$root/target/tests
mkdir -p "$T"
fail=0
# Windows: the server says C:/..., the shell /c/...
native() { cat; }
case $(uname -s) in
  MINGW* | MSYS* | CYGWIN*)
    drive=$(cygpath -m "$root" | cut -c1)
    native() { sed "s|$drive:/|/$(echo "$drive" | tr A-Z a-z)/|g"; } ;;
esac
# what the listing says about the toolchain's own files is left out, but for the modules and which
# of their items a name refers to: a change in std/ must not change these goldens
ours() {
  awk '
    $1 == "file" { lib[nf++] = index($2, "${EIDER_LANG}/") == 1; print; next }
    $1 == "sym" {
      split($5, at, ":")
      if (lib[at[1]] && $3 != "module") { to[$2] = "std " $4; next }
      to[$2] = ns; $2 = ns++
      if ($8 != "-") $8 = to[$8]
      print; next
    }
    $1 == "ref" || $1 == "type" { split($2, at, ":"); if (lib[at[1]]) next }
    $1 == "ref" { $4 = to[$4] }
    { print }'
}
for f in tests/lexical/*.ei; do
  name=$(basename "$f" .ei)
  EIDER_ROOT=$lang "$server" --dump-lexical "$f" 2>&1 | native | sed -e "s|$root/|\${ROOT}/|g" -e "s|$lang/|\${EIDER_LANG}/|g" | ours > "$T/lexical_$name.got"
  [ -n "$BLESS" ] && cp "$T/lexical_$name.got" "tests/lexical/$name.out"
  if cmp -s "$T/lexical_$name.got" "tests/lexical/$name.out"; then
    echo "ok   lexical $name ($(grep -c '^sym' "$T/lexical_$name.got") symbols)"
  else
    echo "FAIL lexical $name"
    diff "tests/lexical/$name.out" "$T/lexical_$name.got" | head -20
    fail=1
  fi
done
exit $fail
