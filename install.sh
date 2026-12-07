#!/bin/sh
# Installs the cairn command-line tool.
#
#   curl -fsSL https://get.cairnpilot.com | sh
#
# It downloads the release for this system, checks that the list of checksums
# was signed by Cairn Pilot, checks the file against that list, and only then
# installs it. Nothing is installed if a check fails.
#
# Settings (environment):
#   CAIRN_VERSION      a version such as 0.2.0; default: the latest release
#   CAIRN_INSTALL_DIR  where to put the tool; default: /usr/local/bin if you can
#                      write there, otherwise ~/.local/bin
set -eu

REPO="https://github.com/cairnops/cairn-cli/releases"

# The public half of the Cairn Pilot release signing key. The private half is
# in Google Cloud KMS and cannot be exported.
PUBKEY='-----BEGIN PUBLIC KEY-----
MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEy57asi8QXzrqRl93OJ/o0HBJrj5g
cKivKEPRx3Zxgh4oejQMtQ2r+hssaCpvTqySuL3LzLqgSJ8LYZa35r3RzA==
-----END PUBLIC KEY-----'

say() { printf '%s\n' "$*"; }
fail() { printf 'cairn installer: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || fail "this needs '$1', which is not installed"; }

main() {
  need curl; need tar; need openssl; need uname; need mktemp

  case "$(uname -s)" in
    Darwin) os=darwin; os_name=macOS ;;
    Linux) os=linux; os_name=Linux ;;
    *) fail "this system ($(uname -s)) is not supported; macOS and Linux are" ;;
  esac
  case "$(uname -m)" in
    arm64 | aarch64) arch=arm64 ;;
    x86_64 | amd64) arch=amd64 ;;
    *) fail "this processor ($(uname -m)) is not supported; arm64 and x86_64 are" ;;
  esac

  if [ -n "${CAIRN_VERSION:-}" ]; then
    case "$CAIRN_VERSION" in
      *[!0-9A-Za-z.+-]* | '') fail "CAIRN_VERSION '$CAIRN_VERSION' is not a version" ;;
    esac
    base="$REPO/download/v${CAIRN_VERSION#v}"
  else
    base="$REPO/latest/download"
  fi

  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT INT TERM

  say "Cairn installer"
  say "  System:      $os_name, $arch"

  fetch "$base/checksums.txt" "$tmp/checksums.txt"
  fetch "$base/checksums.txt.sig" "$tmp/checksums.txt.sig"

  printf '%s\n' "$PUBKEY" >"$tmp/release.pem"
  if ! openssl dgst -sha256 -verify "$tmp/release.pem" -signature "$tmp/checksums.txt.sig" "$tmp/checksums.txt" >/dev/null 2>&1; then
    fail "the list of checksums is not signed by Cairn Pilot. Nothing was installed. Please tell support@cairnpilot.com"
  fi

  # One line of the signed list names the archive for this system.
  line="$(grep -E "^[0-9a-f]{64}  cairn_[0-9A-Za-z.+-]+_${os}_${arch}\.tar\.gz\$" "$tmp/checksums.txt" || true)"
  [ -n "$line" ] || fail "this release has no file for $os_name, $arch"
  [ "$(printf '%s\n' "$line" | wc -l | tr -d ' ')" = 1 ] || fail "the list of checksums names more than one file for this system"
  want="${line%% *}"
  file="${line##* }"
  version="${file#cairn_}"; version="${version%%_*}"

  say "  Version:     v$version"
  say "  Downloading  $file"
  fetch "$base/$file" "$tmp/$file"

  if command -v sha256sum >/dev/null 2>&1; then
    got="$(sha256sum "$tmp/$file" | cut -d' ' -f1)"
  elif command -v shasum >/dev/null 2>&1; then
    got="$(shasum -a 256 "$tmp/$file" | cut -d' ' -f1)"
  else
    got="$(openssl dgst -sha256 -r "$tmp/$file" | cut -d' ' -f1)"
  fi
  [ "$got" = "$want" ] || fail "the downloaded file does not match its checksum. Nothing was installed"
  say "  Checksum     ok"
  say "  Signature    ok (signed by Cairn Pilot)"

  mkdir "$tmp/out"
  tar -xzf "$tmp/$file" -C "$tmp/out" cairn
  [ -f "$tmp/out/cairn" ] || fail "the archive holds no cairn tool"
  chmod 755 "$tmp/out/cairn"

  dir="${CAIRN_INSTALL_DIR:-}"
  if [ -z "$dir" ]; then
    if [ -d /usr/local/bin ] && [ -w /usr/local/bin ]; then dir=/usr/local/bin; else dir="$HOME/.local/bin"; fi
  fi
  mkdir -p "$dir" || fail "cannot create $dir"
  # Move into place in one step, so a running cairn is never half written.
  if ! cp "$tmp/out/cairn" "$dir/.cairn.new" || ! mv -f "$dir/.cairn.new" "$dir/cairn"; then
    fail "cannot write to $dir; set CAIRN_INSTALL_DIR to a directory you can write to"
  fi
  say "  Installed    $dir/cairn"

  case ":$PATH:" in
    *":$dir:"*) ;;
    *) say ""; say "  $dir is not on your PATH. Add it, for example:"; say "    echo 'export PATH=\"$dir:\$PATH\"' >> ~/.profile && . ~/.profile" ;;
  esac
  say ""
  say "Next: cairn setup"
}

fetch() {
  curl -fsSL --proto '=https' --tlsv1.2 --retry 3 --max-time 300 -o "$2" "$1" || fail "could not download $1"
}

# The whole script is read before anything runs, so a download that stops half
# way cannot run a part of it.
main "$@"
