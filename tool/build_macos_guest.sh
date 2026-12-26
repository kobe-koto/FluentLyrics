#!/bin/bash
set -euo pipefail

export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
export CI=true
export COCOAPODS_ALLOW_ROOT=1
export COCOAPODS_DISABLE_STATS=true
export GEM_HOME=/work/gems
export PATH="/work/bin:/work/portable-ruby/3.4.5/bin:/work/gems/bin:/work/flutter/bin:/Applications/CMake.app/Contents/bin:$PATH"

cleanup_signing_files() {
  if [ -n "${keychain_path:-}" ]; then
    security delete-keychain "$keychain_path" >/dev/null 2>&1 || true
  fi
  rm -f /work/macos-signing.p12 /work/macos-signing-password /work/macos-keychain-password
}
trap cleanup_signing_files EXIT

cd /work/workspace
git config --global --add safe.directory /work/flutter
git config --global --add safe.directory /work/workspace

uname -sm
xcodebuild -version
xcrun --sdk macosx --show-sdk-version
SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
export SDKROOT
ls -l "$SDKROOT/usr/include/stdio.h"
printf '#include <stdio.h>\n' | clang -isysroot "$SDKROOT" -x c -fsyntax-only -
cmake --version
ninja --version
flutter config --no-analytics
flutter precache --macos
ruby -v
ruby -S gem install cocoapods -v 1.17.0 --no-document --bindir /work/gems/bin -- \
  --with-cflags="-isysroot $SDKROOT" --with-ldflags="-isysroot $SDKROOT"
pod --version
flutter doctor -v
flutter pub get
./tool/macos_prepare_mediaremote_adapter.sh

signing_identity=''
if [ -f /work/macos-signing.p12 ]; then
  macos_cert_password="$(cat /work/macos-signing-password)"
  macos_keychain_password="$(cat /work/macos-keychain-password)"
  keychain_path=/work/macos-build.keychain-db
  security create-keychain -p "$macos_keychain_password" "$keychain_path"
  security set-keychain-settings -lut 21600 "$keychain_path"
  security unlock-keychain -p "$macos_keychain_password" "$keychain_path"
  security import /work/macos-signing.p12 -P "$macos_cert_password" \
    -A -t cert -f pkcs12 -k "$keychain_path" -T /usr/bin/codesign
  security set-key-partition-list -S apple-tool:,apple: \
    -k "$macos_keychain_password" "$keychain_path" >/dev/null
  security list-keychains -d user -s "$keychain_path"
  signing_identity="$(security find-identity -p codesigning "$keychain_path" \
    | awk -F '"' '/^[[:space:]]*[0-9]+\)/{print $2; exit}')"
  if [ -z "$signing_identity" ]; then
    echo 'No code-signing identity found in the imported keychain.' >&2
    security find-identity -p codesigning "$keychain_path" >&2 || true
    exit 1
  fi
  export FLUTTER_XCODE_CODE_SIGN_IDENTITY="$signing_identity"
  export FLUTTER_XCODE_CODE_SIGN_STYLE=Manual
fi

release_version="$(cat /work/release-version)"
version_string="${release_version#v}"
version_name="${version_string%%+*}"
for macos_arch in arm64 x86_64; do
  debug_symbols_dir="$PWD/debug-symbols/macos-${macos_arch}"
  mkdir -p "$debug_symbols_dir" dist
  FLUTTER_XCODE_ARCHS="$macos_arch" \
    FLUTTER_XCODE_ONLY_ACTIVE_ARCH=NO \
    flutter build macos --release --split-debug-info="$debug_symbols_dir"

  app_path='build/macos/Build/Products/Release/Fluent Lyrics.app'
  [ -d "$app_path" ] || {
    echo "macOS $macos_arch app bundle was not produced." >&2
    exit 1
  }
  ditto -c -k --sequesterRsrc --keepParent \
    "$app_path" "dist/fluent_lyrics-${version_name}-macos-${macos_arch}.zip"

  app_contents="$app_path/Contents"
  for binary in "$app_contents/MacOS/Fluent Lyrics" "$app_contents/Frameworks/App.framework/App"; do
    lipo -info "$binary"
    lipo -verify_arch "$macos_arch" "$binary"
  done
  test -s "dist/fluent_lyrics-${version_name}-macos-${macos_arch}.zip"
done
