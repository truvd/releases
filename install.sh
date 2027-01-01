#!/bin/sh
# Installs truvd for Mac and Linux, or updates it:
#   curl -fsSL https://truvd.com/install.sh | sh
# TRUVD_VERSION=0.1.0 chooses a version, and TRUVD_DIR a folder.
set -eu

main() {
	case "$(uname -s)" in
	Darwin) system=mac ;;
	Linux) system=linux ;;
	*) fail "this is for Mac and Linux. On Windows, use install.ps1" ;;
	esac
	case "$(uname -m)" in
	arm64 | aarch64) kind=arm64 ;;
	x86_64 | amd64) kind=amd64 ;;
	*) fail "there is no truvd for $(uname -m)" ;;
	esac
	# A terminal that runs as Intel on a newer Mac still gets the right one.
	if [ "$system" = mac ] && [ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" = 1 ]; then kind=arm64; fi

	releases=https://github.com/truvd/releases/releases
	version=${TRUVD_VERSION:-}
	from=${TRUVD_FROM:-}
	if [ -z "$version$from" ]; then
		# Looked up once, so both files below are of the same version, also while a new one comes out.
		version=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$releases/latest") || fail "the newest version could not be found"
		version=${version##*/}
	fi
	from=${from:-$releases/download/v${version#v}}
	to=${TRUVD_DIR:-$HOME/.local/bin}
	file=truvd-$system-$kind.tar.gz

	work=$(mktemp -d)
	trap 'rm -rf "$work"' EXIT
	echo "Downloading truvd"
	curl -fsSL -o "$work/$file" "$from/$file" || fail "the download did not work: $from/$file"
	curl -fsSL -o "$work/checksums.txt" "$from/checksums.txt" || fail "the checksums could not be downloaded"

	want=$(awk -v file="$file" '$2 == file { print $1 }' "$work/checksums.txt")
	if command -v sha256sum >/dev/null; then have=$(sha256sum "$work/$file"); else have=$(shasum -a 256 "$work/$file"); fi
	if [ -z "$want" ] || [ "$want" != "${have%% *}" ]; then fail "the download is damaged, so nothing was installed. Try again"; fi

	tar -xzf "$work/$file" -C "$work"
	if [ -d "$to/truvd" ]; then fail "a folder called truvd is in $to, so nothing was installed. Choose another folder with TRUVD_DIR"; fi
	mkdir -p "$to" && [ -w "$to" ] || fail "you can't write to $to, so nothing was installed. Choose another folder with TRUVD_DIR"
	# Moved into place, so a truvd that is running is not disturbed.
	cp "$work/truvd" "$to/.truvd.new"
	chmod 755 "$to/.truvd.new"
	mv -f "$to/.truvd.new" "$to/truvd"
	echo "Installed $("$to/truvd" --version) in $to"
	case ":$PATH:" in
	*":$to:"*) echo 'Start with "truvd project init --example" in your project.' ;;
	*) printf 'Your terminal does not look in that folder yet. Add this line to ~/.zshrc or ~/.bashrc and open a new terminal:\n  export PATH="%s:$PATH"\n' "$to" ;;
	esac
}

fail() {
	echo "truvd: $1" >&2
	exit 1
}

main # last, so half a download does nothing
