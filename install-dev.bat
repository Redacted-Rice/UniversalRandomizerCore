@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"

REM Install dev tools: busted, luacov, luacheck (LuaRocks) + StyLua (build\stylua\).
REM Prerequisite: lua52 + luarocks on PATH; curl for StyLua download.
REM Optional: set LUA52_ROOT (default C:\Lua52) if Lua is not already on PATH.

if not defined STYLUA_VERSION set "STYLUA_VERSION=2.6.0"
if not defined LUA52_ROOT set "LUA52_ROOT=C:\Lua52"
if exist "!LUA52_ROOT!\bin\lua52.exe" set "PATH=!LUA52_ROOT!\bin;!LUA52_ROOT!\lib;!PATH!"

where luarocks >nul 2>&1 || (echo luarocks not found. 1>&2 & exit /b 1)

for %%R in (busted luacov luacheck) do (
	call luarocks install --lua-version=5.2 --local %%R
	if errorlevel 1 exit /b %ERRORLEVEL%
)

for /f "delims=" %%P in ('luarocks path --lua-version^=5.2 --local --lr-bin') do set "LR_BIN=%%P"
set "PATH=!LR_BIN!;!PATH!"
where busted >nul 2>&1 || (
	echo busted not on PATH after luarocks install ^(PATH=!LR_BIN!^) 1>&2
	exit /b 1
)
where luacheck >nul 2>&1 || (
	echo luacheck not on PATH after luarocks install 1>&2
	exit /b 1
)

set "STYLUA_BIN=%~dp0build\stylua\!STYLUA_VERSION!\stylua.exe"
if not exist "!STYLUA_BIN!" (
	if not exist "%~dp0build\stylua\!STYLUA_VERSION!" mkdir "%~dp0build\stylua\!STYLUA_VERSION!"
	curl -fsSL "https://github.com/JohnnyMorganz/StyLua/releases/download/v!STYLUA_VERSION!/stylua-windows-x86_64.zip" -o "%~dp0build\stylua\download-!STYLUA_VERSION!.zip"
	tar -xf "%~dp0build\stylua\download-!STYLUA_VERSION!.zip" -C "%~dp0build\stylua\!STYLUA_VERSION!"
)

echo OK - run run.bat -t or run.bat -F
exit /b 0