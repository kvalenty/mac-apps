#!/bin/bash
# Shared build for the apps in this folder; called by each app's build.sh.
# Usage: build-app.sh <app folder> [check [snapshot folder] | install]
# Expects Sources/<App>Kit, Sources/<App>/main.swift and Sources/<App>Checks/main.swift.
# Calls swiftc directly, so only the Xcode Command Line Tools are needed.
set -euo pipefail
cd "$1"
shift
name=$(plutil -extract CFBundleExecutable raw Info.plist)
id=$(plutil -extract CFBundleIdentifier raw Info.plist)
min=$(plutil -extract LSMinimumSystemVersion raw Info.plist)
obj=build/obj
app="build/$name.app"
mkdir -p "$obj"
export CLANG_MODULE_CACHE_PATH="$PWD/$obj/cache"
# The default SDK may be newer than the compiler, so prefer the one for this macOS major version.
sdk="$(xcode-select -p)/SDKs/MacOSX$(sw_vers -productVersion | cut -d. -f1).sdk"
[[ -d "$sdk" ]] || sdk="$(xcrun --show-sdk-path)"
flags=(-sdk "$sdk" -O -swift-version 5 -target "$(uname -m)-apple-macosx$min" -module-cache-path "$obj/cache")

swiftc "${flags[@]}" -parse-as-library -emit-library -static -emit-module -module-name "${name}Kit" \
    -emit-module-path "$obj/${name}Kit.swiftmodule" -o "$obj/lib${name}Kit.a" "Sources/${name}Kit"/*.swift

# The app and the checks only depend on the library, so they compile side by side.
link() { swiftc "${flags[@]}" -I "$obj" -L "$obj" "-l${name}Kit" -o "$obj/$1" "Sources/$1/main.swift"; }
checks=
if [[ "${1:-}" == check ]]; then link "${name}Checks" & checks=$!; fi
link "$name"
[[ -z "$checks" ]] || wait "$checks"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$obj/$name" "$app/Contents/MacOS/"
cp Info.plist "$app/Contents/"
codesign --force --sign - "$app"
echo "Built $app"

case "${1:-}" in
check)
    "$obj/${name}Checks" "${@:2}"
    ;;
install)
    target="/Applications/$name.app"
    pkill -x "$name" || true
    while pgrep -xq "$name"; do sleep 0.2; done
    rm -rf "$target"
    ditto "$app" "$target"
    # An ad hoc signature changes with every build, which leaves a dead permission entry behind.
    tccutil reset Accessibility "$id" || true
    open "$target"
    echo "Installed $target"
    ;;
esac
