#!/usr/bin/env bash
# ./run.sh [-t|-c|-s|-f|-F] [args for busted/luacheck...]
# Windows: use run.bat
set -euo pipefail
cd "$(dirname "$0")"

MODE="test"
ARGS=()
while [[ $# -gt 0 ]]; do
	case "$1" in
		-t) MODE="test"; shift ;;
		-c) MODE="coverage"; shift ;;
		-s) MODE="static"; shift ;;
		-f) MODE="format_apply"; shift ;;
		-F) MODE="format_check"; shift ;;
		*) ARGS+=("$1"); shift ;;
	esac
done

stylua_bin() {
	local v="${STYLUA_VERSION:-2.6.0}" root="$(pwd)" bundled="${root}/build/stylua/${v}/stylua"
	if [[ -n "${STYLUA:-}" && -f "${STYLUA}" ]]; then
		echo "${STYLUA}"
	elif command -v stylua >/dev/null 2>&1; then
		command -v stylua
	elif [[ -f "${bundled}" ]]; then
		echo "${bundled}"
	elif [[ -f "${bundled}.exe" ]]; then
		echo "${bundled}.exe"
	else
		echo "StyLua not found. Run ./install-dev.sh or install-dev.bat" >&2
		exit 1
	fi
}

if [[ "${MODE}" == "format_apply" ]]; then
	exec "$(stylua_bin)" --config-path .stylua.toml randomizer spec example.lua
fi
if [[ "${MODE}" == "format_check" ]]; then
	exec "$(stylua_bin)" --check --config-path .stylua.toml randomizer spec example.lua
fi

if [[ -n "${LUA52_ROOT:-}" && -d "${LUA52_ROOT}/bin" ]]; then
	export PATH="${LUA52_ROOT}/bin:${LUA52_ROOT}/lib:${PATH}"
fi
command -v luarocks >/dev/null || {
	echo "Run ./install-dev.sh or install-dev.bat first." >&2
	exit 1
}
eval "$(luarocks path --lua-version=5.2)"
export LUA_PATH="${LUA_PATH:-};./?.lua;./?/init.lua"
export LUA_CPATH="${LUA_CPATH:-};./?.dll"

case "${MODE}" in
	static)
		command -v luacheck >/dev/null || exit 1
		if [[ ${#ARGS[@]} -eq 0 ]]; then exec luacheck .; else exec luacheck "${ARGS[@]}"; fi
		;;
	coverage)
		command -v busted >/dev/null || exit 1
		if [[ ${#ARGS[@]} -eq 0 ]]; then exec busted --coverage; else exec busted --coverage "${ARGS[@]}"; fi
		;;
	test)
		command -v busted >/dev/null || exit 1
		if [[ ${#ARGS[@]} -eq 0 ]]; then exec busted; else exec busted "${ARGS[@]}"; fi
		;;
esac