#!/bin/sh
# Builds the app in this folder into its dist/.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
out=$here/dist
export PATH="$HOME/.blood/bin:$PATH"
command -v bun >/dev/null || { echo "build: Bun is required, see https://bun.sh" >&2; exit 1; }
prefix=$(brew --prefix 2>/dev/null || echo /opt/homebrew)
export BLOOD_CC="${BLOOD_CC:-$prefix/opt/llvm/bin/clang}"
export BLOOD_WASM_LD="${BLOOD_WASM_LD:-$prefix/opt/lld/bin/wasm-ld}"
cd "$root"

# The browser host must match the compiler, so it comes from the same release tag.
version=$(blood --version | awk 'NR==1 { print $2 }')
src=${BLOOD_SRC:-}
if [ -z "$src" ]; then
    src=$root/target/blood-$version
    if [ ! -f "$src/pkg/ui/web/js/host.js" ]; then
        rm -rf "$src"
        git -c advice.detachedHead=false clone --quiet --depth 1 --branch "v$version" \
            --filter=blob:none --sparse https://github.com/anomalyco/blood "$src"
        git -C "$src" sparse-checkout set pkg/ui
    fi
fi

rm -rf "$out"
mkdir -p "$out"
package=$(awk -F'"' '/name:/ { print $2; exit }' "$here/package.blood")
blood build "$package" --emit cdylib --target wasm32-unknown-unknown --opt z --lto full -o "$out/surface.wasm"
for f in abi.js trap.js host.js window.js render.js editor.js; do
    cp "$src/pkg/ui/web/js/$f" "$out/$f"
done
cp "$src/pkg/ui/linux/shaders.wgsl.inc" "$out/ui.wgsl"
cp "$here/index.html" "$out/index.html"
bun build "$root/lib/web/theme.ts" --target browser --outfile "$out/theme.js"

# `ui.web` has no theme API, so hook the copied host: CSS variables and the font family.
hook() {
    awk -v from="$2" -v to="$3" -v import="$4" '
        BEGIN { print import }
        { i = index($0, from) }
        i { $0 = substr($0, 1, i - 1) to substr($0, i + length(from)); n++ }
        { print }
        END { exit n != 1 }
    ' "$out/$1" > "$out/$1.tmp" || { echo "build: $1 changed; update the theme hook in build.sh" >&2; exit 1; }
    mv "$out/$1.tmp" "$out/$1"
}
frame="if (!ok) throw Error('Surface rejected frame')"
hook window.js "$frame" \
    "$frame; if (syncTheme(e, handle)) callExport(() => e.step_surface(handle, nowNs, 0, 0, 0, 0, headerPtr, HEADER_WORDS))" \
    "import { syncTheme } from './theme.js'"
font="(FACES[face] ?? FACES[0])"
hook render.js "ink.font = $font" "ink.font = themedFont$font" "import { themedFont } from './theme.js'"
echo "serve with: node $here/serve.ts"
