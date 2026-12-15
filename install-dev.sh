#!/usr/bin/env bash
# ./install-dev.sh [--with-system-deps] - busted, luacov, luacheck, StyLua -> build/stylua/
set -euo pipefail
cd "$(dirname "$0")"
REPO_ROOT="$(pwd)"

for arg in "$@"; do
	[[ "${arg}" == "--with-system-deps" ]] || continue
	command -v apt-get >/dev/null || continue
	sudo apt-get update
	sudo apt-get install -y lua5.2 liblua5.2-dev luarocks unzip curl
done

[[ -n "${LUA52_ROOT:-}" && -d "${LUA52_ROOT}/bin" ]] &&
	export PATH="${LUA52_ROOT}/bin:${LUA52_ROOT}/lib:${PATH}"

command -v luarocks >/dev/null || {
	echo "luarocks not found. Use: $0 --with-system-deps (Debian/Ubuntu) or install Lua 5.2 + luarocks." >&2
	exit 1
}

for rock in busted luacov luacheck; do
	luarocks install --lua-version=5.2 --local "${rock}"
done

LR_BIN="$(luarocks path --lua-version=5.2 --local --lr-bin)"
export PATH="${LR_BIN}:${PATH}"
command -v busted >/dev/null || {
	echo "busted not on PATH after luarocks install (PATH=${LR_BIN})" >&2
	exit 1
}
command -v luacheck >/dev/null || {
	echo "luacheck not on PATH after luarocks install" >&2
	exit 1
}

v="${STYLUA_VERSION:-2.6.0}"
dir="${REPO_ROOT}/build/stylua/${v}"
bin="${dir}/stylua"
mkdir -p "${dir}"
if [[ ! -f "${bin}" ]]; then
	if [[ "$(uname -s)" == "Darwin" && "$(uname -m)" == "arm64" ]]; then
		zip="stylua-macos-aarch64.zip"
	elif [[ "$(uname -s)" == "Darwin" ]]; then
		zip="stylua-macos-x86_64.zip"
	elif [[ "$(uname -m)" == "aarch64" ]]; then
		zip="stylua-linux-aarch64.zip"
	else
		zip="stylua-linux-x86_64.zip"
	fi
	url="https://github.com/JohnnyMorganz/StyLua/releases/download/v${v}/${zip}"
	curl -fsSL "${url}" -o "${dir}/../download-${v}.zip"
	unzip -o -q "${dir}/../download-${v}.zip" -d "${dir}"
	chmod +x "${bin}"
fi

echo "OK - run ./run.sh -t or ./run.sh -F"