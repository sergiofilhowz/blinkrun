#!/bin/sh
# curl -fsSL https://sergiofilhowz.github.io/blinkrun/install.sh | sh
# Downloads the program from the latest release, checks its SHA-256 and puts it in ~/.local/bin.
#   BLINKRUN_VERSION=0.2.1   another version than the latest
#   BLINKRUN_BIN=folder      another place than ~/.local/bin
set -eu

fail() { echo "$1" >&2; exit 1; }

has_font() {
    command -v find >/dev/null || return 0
    [ -n "$(find /usr/share/fonts /usr/local/share/fonts "$HOME/.local/share/fonts" "$HOME/.fonts" -name '*.[ot]t[fc]' 2>/dev/null | head -n 1)" ]
}

# All of it is a function, called in the last line: half a download does nothing.
main() {
    name=blinkrun-linux-x86_64.tar.gz
    to=${BLINKRUN_BIN:-$HOME/.local/bin}
    papers=${XDG_DATA_HOME:-$HOME/.local/share}/blinkrun
    from=https://github.com/sergiofilhowz/blinkrun/releases/latest/download
    [ -z "${BLINKRUN_VERSION:-}" ] || from=https://github.com/sergiofilhowz/blinkrun/releases/download/v${BLINKRUN_VERSION#v}
    from=${BLINKRUN_RELEASE:-$from}

    case "$(uname -s) $(uname -m)" in
        "Linux x86_64") ;;
        *) fail "There is no blinkrun for $(uname -s) $(uname -m) yet: Linux on x86-64 only." ;;
    esac
    libc=$(getconf GNU_LIBC_VERSION 2>/dev/null) || fail "blinkrun needs glibc 2.34 or later, which this system doesn't have. Alpine has musl: use a Debian or Ubuntu image."
    minor=${libc#glibc 2.}
    [ "${minor%%.*}" -ge 34 ] || fail "blinkrun needs glibc 2.34 or later, and this is $libc. Ubuntu 22.04, Debian 12 and RHEL 9 have it."
    for tool in curl tar gzip sha256sum; do
        command -v "$tool" >/dev/null || fail "This needs $tool. Install it and try again."
    done

    mkdir -p "$to" "$papers"
    work=$(mktemp -d "$to/.blinkrun.XXXXXX") # beside the target, so that the last step is a rename
    trap 'rm -rf "$work"' EXIT
    trap 'exit 130' INT TERM
    curl -fsSL "$from/$name" -o "$work/$name" || fail "Could not download $from/$name"
    curl -fsSL "$from/SHA256SUMS" -o "$work/all" || fail "Could not download $from/SHA256SUMS"
    grep " $name\$" "$work/all" > "$work/sum" || fail "SHA256SUMS does not list $name"
    (cd "$work" && sha256sum -c sum >/dev/null 2>&1) || fail "The SHA-256 of $name is wrong, so nothing was installed."
    tar xzf "$work/$name" -C "$work"
    version=$("$work/blinkrun" --version) || fail "The program doesn't run on this machine, so nothing was installed."
    mv -f "$work/LICENSE" "$work/THIRD_PARTY_NOTICES.md" "$papers/"
    mv -f "$work/blinkrun" "$to/blinkrun"

    echo "$version is in $to/blinkrun, its licences are in $papers"
    case ":$PATH:" in *":$to:"*) ;; *) echo "Add it to your PATH: export PATH=\"$to:\$PATH\"" ;; esac
    if ! has_font; then
        echo "There are no fonts on this machine, and pages need them: apt-get install fonts-liberation, or dnf install liberation-fonts"
    fi
    echo "In a folder with a playwright.config.ts: blinkrun test"
}

main
