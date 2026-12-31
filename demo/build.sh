#!/bin/sh
# Builds the app in this folder into its dist/.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
out=$here/dist
export PATH="$HOME/.blood/bin:$PATH"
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
echo "serve with: node $here/serve.mjs"
