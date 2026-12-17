#!/bin/bash
set -xeu
cd "$(dirname "$0")"

: "${TARGET_TRIPLET:="$(uname -m)-linux-gnu"}"
TARGET_ARCH="${TARGET_TRIPLET%%-*}"
DEPSDIR=../deps
source ./deps.sh

download_dep () {
    local tarname url hashsum base path ordered candidates u last opts
    tarname=$1; url=$2; hashsum=$3

    # A tarball on a GNU mirror is tried on every mirror in turn, the one named
    # in 'url' first; anything else only has the single URL
    candidates=$url
    for base in $gnu_mirrors; do
        if [[ "$url" == "$base"* ]]; then
            path=${url#"$base"}
            ordered=$base
            for u in $gnu_mirrors; do
                if [ "$u" != "$base" ]; then
                    ordered="$ordered $u"
                fi
            done
            candidates=""
            for u in $ordered; do
                candidates="$candidates $u$path"
            done
        fi
    done

    if [ ! -e "$tarname" ]; then
        last=${candidates##* }
        for u in $candidates; do
            # only give up on a stalled download while another mirror is left to try
            opts=""
            if [ "$u" != "$last" ]; then
                opts="--speed-limit 1000 --speed-time 60"
            fi
            if curl -f --connect-timeout 20 $opts \
                    -o "$tarname.downloading" "$u" &&
                    echo "$hashsum *$tarname.downloading" | sha256sum -c; then
                mv "$tarname.downloading" "$tarname"
                break
            fi
        done
    fi
    echo "$hashsum *$tarname" | sha256sum -c
}

mkdir -p "$DEPSDIR"

if [ "$TARGET_ARCH" = "x86_64" ]; then
    echo "$vscode_cli_x64_version" > "$DEPSDIR/vscode-version.txt"
    vscode_cli_filename="$vscode_cli_x64_filename"
    vscode_cli_url="$vscode_cli_x64_url"
    vscode_cli_sha256="$vscode_cli_x64_sha256"
    vscode_server_filename="$vscode_server_x64_filename"
    vscode_server_url="$vscode_server_x64_url"
    vscode_server_sha256="$vscode_server_x64_sha256"
elif [ "$TARGET_ARCH" = "aarch64" ]; then
    echo "$vscode_cli_arm64_version" > "$DEPSDIR/vscode-version.txt"
    vscode_cli_filename="$vscode_cli_arm64_filename"
    vscode_cli_url="$vscode_cli_arm64_url"
    vscode_cli_sha256="$vscode_cli_arm64_sha256"
    vscode_server_filename="$vscode_server_arm64_filename"
    vscode_server_url="$vscode_server_arm64_url"
    vscode_server_sha256="$vscode_server_arm64_sha256"
elif [ "$TARGET_ARCH" = "arm" ]; then
    echo "$vscode_cli_armhf_version" > "$DEPSDIR/vscode-version.txt"
    vscode_cli_filename="$vscode_cli_armhf_filename"
    vscode_cli_url="$vscode_cli_armhf_url"
    vscode_cli_sha256="$vscode_cli_armhf_sha256"
    vscode_server_filename="$vscode_server_armhf_filename"
    vscode_server_url="$vscode_server_armhf_url"
    vscode_server_sha256="$vscode_server_armhf_sha256"
else
    echo "Unsupported CPU architecture $TARGET_ARCH" >&2
    exit 1
fi

for dep in binutils gcc glibc gmp linux mpc mpfr vscode_cli vscode_server; do
    dep_filename="${dep}_filename"
    dep_url="${dep}_url"
    dep_sha256="${dep}_sha256"
    download_dep "$DEPSDIR/${!dep_filename}" "${!dep_url}" "${!dep_sha256}"
done
