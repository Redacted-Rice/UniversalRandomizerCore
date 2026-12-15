@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"

REM Run tests, coverage, static analysis, or StyLua with Lua 5.2 (matches Luaj in URJava).
REM Usage: run.bat [-t|-c|-s|-f|-F] [extra args...]
REM   -t  run tests with busted (default); extra args go to busted (e.g. -r unit, spec paths)
REM   -c  run busted with coverage (luacov)
REM   -s  run luacheck static analysis (non-zero exit on any warning)
REM   -f  apply StyLua formatting (randomizer, spec, example.lua)
REM   -F  verify StyLua formatting (formatCheck)
REM StyLua: install-dev.bat, build\stylua\, PATH, or STYLUA. Same flags as run.sh.

set "MODE=test"
set "ARGS="

:parse_args
if "%~1"=="" goto after_parse
if /i "%~1"=="-t" (
	set "MODE=test"
	shift
	goto parse_args
)
if /i "%~1"=="-c" (
	set "MODE=coverage"
	shift
	goto parse_args
)
if /i "%~1"=="-s" (
	set "MODE=static"
	shift
	goto parse_args
)
if /i "%~1"=="-f" (
	set "MODE=format_apply"
	shift
	goto parse_args
)
if /i "%~1"=="-F" (
	set "MODE=format_check"
	shift
	goto parse_args
)
set "ARGS=!ARGS! %1"
shift
goto parse_args

:after_parse
if /i "!MODE!"=="format_apply" goto run_format_apply
if /i "!MODE!"=="format_check" goto run_format_check

:setup_lua_env
if not defined LUA52_ROOT set "LUA52_ROOT=C:\Lua52"
if exist "!LUA52_ROOT!\bin\lua52.exe" (
	set "PATH=!LUA52_ROOT!\bin;!LUA52_ROOT!\lib;!PATH!"
)

where lua52 >nul 2>&1
if errorlevel 1 (
	where "lua5.2.exe" >nul 2>&1
	if errorlevel 1 (
		echo lua5.2 not found. Install Lua 5.2 and add lua52 to PATH. 1>&2
		exit /b 1
	)
)

for /f "delims=" %%P in ('luarocks path --lua-version^=5.2 --local --lr-path') do set "LR_LUA_PATH=%%P"
for /f "delims=" %%P in ('luarocks path --lua-version^=5.2 --local --lr-cpath') do set "LR_LUA_CPATH=%%P"
for /f "delims=" %%P in ('luarocks path --lua-version^=5.2 --local --lr-bin') do set "LR_BIN=%%P"

set "LUA_PATH=!LR_LUA_PATH!;.\?.lua;.\?\init.lua"
set "LUA_CPATH=!LR_LUA_CPATH!;.\?.dll"
set "PATH=!LR_BIN!;!PATH!"

if /i "!MODE!"=="static" goto run_static
if /i "!MODE!"=="coverage" goto run_coverage
goto run_tests

:run_format_apply
call :resolve_stylua_bin
if errorlevel 1 exit /b 1
call "!STYLUA_BIN!" --config-path "%~dp0.stylua.toml" randomizer spec example.lua
exit /b %ERRORLEVEL%

:run_format_check
call :resolve_stylua_bin
if errorlevel 1 exit /b 1
call "!STYLUA_BIN!" --check --config-path "%~dp0.stylua.toml" randomizer spec example.lua
exit /b %ERRORLEVEL%

:resolve_stylua_bin
if not defined STYLUA_VERSION set "STYLUA_VERSION=2.6.0"
if defined STYLUA (
	set "STYLUA_BIN=!STYLUA!"
	goto stylua_bin_ok
)
where stylua >nul 2>&1
if not errorlevel 1 (
	set "STYLUA_BIN=stylua"
	goto stylua_bin_ok
)
set "STYLUA_BIN=%~dp0build\stylua\!STYLUA_VERSION!\stylua.exe"
if exist "!STYLUA_BIN!" goto stylua_bin_ok
echo StyLua not found. Run install-dev.bat or set STYLUA. 1>&2
exit /b 1
:stylua_bin_ok
exit /b 0

:run_static
where luacheck >nul 2>&1
if errorlevel 1 (
	echo luacheck not found. Run install-dev.bat or see README. 1>&2
	exit /b 1
)
set "LUACHECK_TARGET=randomizer spec example.lua"
if not "!ARGS!"=="" set "LUACHECK_TARGET=!ARGS!"
luacheck !LUACHECK_TARGET!
exit /b !ERRORLEVEL!

:run_coverage
where busted >nul 2>&1
if errorlevel 1 (
	echo busted not found. Run install-dev.bat or see README. 1>&2
	exit /b 1
)
call busted --coverage !ARGS!
exit /b %ERRORLEVEL%

:run_tests
where busted >nul 2>&1
if errorlevel 1 (
	echo busted not found. Run install-dev.bat or see README. 1>&2
	exit /b 1
)
call busted !ARGS!
exit /b %ERRORLEVEL%