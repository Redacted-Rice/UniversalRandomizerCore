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
	local v="${STYLUA_VERSION:-2.6.0}"
	local root bundled
	root="$(pwd)"
	bundled="${root}/build/stylua/${v}/stylua"
	if [[ -n "${STYLUA:-}" && -f "${STYLUA}" ]]; then
		echo "${STYLUA}"
		return 0
	fi
	if command -v stylua >/dev/null 2>&1; then
		command -v stylua
		return 0
	fi
	if [[ -f "${bundled}" ]]; then
		echo "${bundled}"
		return 0
	fi
	if [[ -f "${bundled}.exe" ]]; then
		echo "${bundled}.exe"
		return 0
	fi
	echo "StyLua not found. Run ./install-dev.sh or install-dev.bat" >&2
	return 1
}

if [[ "${MODE}" == "format_apply" || "${MODE}" == "format_check" ]]; then
	STYLUA_BIN="$(stylua_bin)" || exit 1
	if [[ "${MODE}" == "format_apply" ]]; then
		exec "${STYLUA_BIN}" --config-path .stylua.toml randomizer spec example.lua
	fi
	exec "${STYLUA_BIN}" --check --config-path .stylua.toml randomizer spec example.lua
fi

if [[ -n "${LUA52_ROOT:-}" && -d "${LUA52_ROOT}/bin" ]]; then
	export PATH="${LUA52_ROOT}/bin:${LUA52_ROOT}/lib:${PATH}"
fi
command -v luarocks >/dev/null || {
	echo "Run ./install-dev.sh or install-dev.bat first." >&2
	exit 1
}
LR_LUA_PATH="$(luarocks path --lua-version=5.2 --local --lr-path)"
LR_LUA_CPATH="$(luarocks path --lua-version=5.2 --local --lr-cpath)"
LR_BIN="$(luarocks path --lua-version=5.2 --local --lr-bin)"
export LUA_PATH="${LR_LUA_PATH};./?.lua;./?/init.lua"
export LUA_CPATH="${LR_LUA_CPATH};./?.dll"
export PATH="${LR_BIN}:${PATH}"

case "${MODE}" in
	static)
		command -v luacheck >/dev/null || {
			echo "luacheck not found. Run ./install-dev.sh or install-dev.bat." >&2
			exit 1
		}
		# Luacheck exits 1 on warnings, 2 on errors; set -e fails CI/local -s on any warning.
		if [[ ${#ARGS[@]} -eq 0 ]]; then
			exec luacheck randomizer spec example.lua
		else
			exec luacheck "${ARGS[@]}"
		fi
		;;
	coverage)
		command -v busted >/dev/null || {
			echo "busted not found. Run ./install-dev.sh or install-dev.bat." >&2
			exit 1
		}
		if [[ ${#ARGS[@]} -eq 0 ]]; then exec busted --coverage; else exec busted --coverage "${ARGS[@]}"; fi
		;;
	test)
		command -v busted >/dev/null || {
			echo "busted not found. Run ./install-dev.sh or install-dev.bat." >&2
			exit 1
		}
		if [[ ${#ARGS[@]} -eq 0 ]]; then exec busted; else exec busted "${ARGS[@]}"; fi
		;;
esac