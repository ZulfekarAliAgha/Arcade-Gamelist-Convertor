@echo off
mode con: cols=85 lines=45
setlocal EnableExtensions EnableDelayedExpansion
title Arcade Gamelist Convertor v0.79 [Convertor]
color 0F

:: ===================================================================
::                   _____ _____ __    _____ __    __
::                  |__   |  |  |  |  |  _  |  |  |  |
::                  |   __|  |  |  |__|     |  |__|  |
::                  |_____|_____|_____|__|__|_____|__|
::
:: PROJECT: Arcade Gamelist Convertor
:: VERSION: v0.79 by Zulali 12/12/2026
:: ===================================================================

:: Auto-elevate to Administrator
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

:: Runs the DAT, JSON and CSV converters.
:: Compatible with Windows PowerShell 5.1.

set "DIR=%~dp0"
set "RESULT=%TEMP%\REBEL_RESULT_%RANDOM%_%RANDOM%.tmp"
set "REBEL_RESULT_FILE=%RESULT%"

set "DAT_FOUND=0"
set "JSON_FOUND=0"
set "CSV_FOUND=0"
set "TOTAL_FOUND=0"

set "FILES_CONVERTED=0"
set "TITLES_CONVERTED=0"
set "FAILED_FILES=0"

type nul > "%RESULT%"

for %%F in ("%DIR%*.dat") do if exist "%%~fF" set /a DAT_FOUND+=1
for %%F in ("%DIR%*.json") do if exist "%%~fF" set /a JSON_FOUND+=1
for %%F in ("%DIR%*.csv") do if exist "%%~fF" set /a CSV_FOUND+=1

set /a TOTAL_FOUND=DAT_FOUND+JSON_FOUND+CSV_FOUND

call :HEADER

echo.
echo   Folder: %DIR%
echo.

echo   DAT Files Found: !DAT_FOUND!
echo   Files
if !DAT_FOUND! EQU 0 (
    echo   No DAT files found.
) else (
    for %%F in ("%DIR%*.dat") do if exist "%%~fF" echo   %%~nxF
)

echo.
echo   JSON Files Found: !JSON_FOUND!
echo   Files
if !JSON_FOUND! EQU 0 (
    echo   No JSON files found.
) else (
    for %%F in ("%DIR%*.json") do if exist "%%~fF" echo   %%~nxF
)

echo.
echo   CSV Files Found: !CSV_FOUND!
echo   Files
if !CSV_FOUND! EQU 0 (
    echo   No CSV files found.
) else (
    for %%F in ("%DIR%*.csv") do if exist "%%~fF" echo   %%~nxF
)

echo.
echo   Total Files Found: !TOTAL_FOUND!
echo.
echo ===================================================================

for /f %%A in ('"prompt $H &echo on &for %%B in (1) do rem"') do set "BS=%%A"

if !TOTAL_FOUND! EQU 0 (
    echo   No files available for conversion.
    del "%RESULT%" >nul 2>&1
    echo.
    <nul set /p "=%BS%  Press any key to continue . . . "
    call :READ_KEY
    echo.
    exit /b 0
)

set /p "CHOICE=%BS%  Do you want to start conversion? (Y/N): "

if /i not "!CHOICE!"=="Y" (
    del "%RESULT%" >nul 2>&1
    exit /b 0
)

:: Capture the prompt line so each progress message replaces it.
for /f %%R in ('powershell.exe -NoLogo -NoProfile -Command "[Console]::CursorTop - 1"') do set "REBEL_STATUS_ROW=%%R"

if !DAT_FOUND! GTR 0 (
    call :STATUS "  Processing DAT files... Please wait."
    if exist "%DIR%DAT2XML.ps1" (
        powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%DIR%DAT2XML.ps1"
    )
)

if !JSON_FOUND! GTR 0 (
    call :STATUS "  Processing JSON files... Please wait."
    if exist "%DIR%JSON2XML.ps1" (
        powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%DIR%JSON2XML.ps1"
    )
)

if !CSV_FOUND! GTR 0 (
    call :STATUS "  Processing CSV files... Please wait."
    if exist "%DIR%CSV2XML.ps1" (
        powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%DIR%CSV2XML.ps1"
    )
)

call :STATUS "  Conversion finished."

cls
call :HEADER

echo.
echo   Folder: %DIR%
echo.

echo   DAT Files Found: !DAT_FOUND!
echo   Files                              New Files               Titles
call :SHOWRESULT DAT dat

echo.
echo   JSON Files Found: !JSON_FOUND!
echo   Files                              New Files               Titles
call :SHOWRESULT JSON json

echo.
echo   CSV Files Found: !CSV_FOUND!
echo   Files                              New Files               Titles
call :SHOWRESULT CSV csv

echo.
echo   Total Files Found: !TOTAL_FOUND!
echo   Total Files Converted: !FILES_CONVERTED!
echo   Total Titles Converted: !TITLES_CONVERTED!
echo   Total Failed Files: !FAILED_FILES!
echo.

if !FAILED_FILES! EQU 0 (
    echo   Conversion completed successfully.
) else (
    echo   Conversion completed with errors.
)

echo.
echo ===================================================================
del "%RESULT%" >nul 2>&1
<nul set /p "=%BS%  Press any key to exit . . . "
call :READ_KEY
echo.
exit /b 0

:: ----------------------------------------------------------------------------
:: SUBROUTINES
:: ----------------------------------------------------------------------------

:HEADER
echo ===================================================================
echo                   _____ _____ __    _____ __    __
echo                  ^|__   ^|  ^|  ^|  ^|  ^|  _  ^|  ^|  ^|  ^|
echo                  ^|   __^|  ^|  ^|  ^|__^|     ^|  ^|__^|  ^|
echo                  ^|_____^|_____^|_____^|__^|__^|_____^|__^|
echo.
echo         Arcade Gamelist Convertor v0.79 by Zulali 12/12/2026
echo.
echo ===================================================================
echo                          GAMELIST CONVERTOR
echo ===================================================================
exit /b


:STATUS
set "REBEL_STATUS_TEXT=%~1"
powershell.exe -NoLogo -NoProfile -Command "$r=[int]$env:REBEL_STATUS_ROW; $w=[Console]::WindowWidth; if($r -ge 0 -and $w -gt 1){[Console]::SetCursorPosition(0,$r); [Console]::Write($env:REBEL_STATUS_TEXT.PadRight($w-1))}"
exit /b


:SHOWRESULT
set "EXT=%~2"
for %%F in ("%DIR%*.%EXT%") do if exist "%%~fF" call :SHOWONE "%~1" "%%~nxF" "%%~nF%EXT%.xml"
exit /b


:SHOWONE
set "STATUS=FAILED"
set "COUNT=0"

for /f "usebackq tokens=1-5 delims=|" %%A in ("%RESULT%") do (
    if /i "%%A"=="%~1" if /i "%%B"=="%~2" (
        set "STATUS=%%E"
        set "COUNT=%%D"
    )
)

set "NAME1=%~2"
if not "!NAME1:~33,1!"=="" set "NAME1=!NAME1:~0,30!..."
set "PAD1=!NAME1!                                   "
set "PAD1=!PAD1:~0,35!"

set "NAME2=%~3"
if not "!NAME2:~22,1!"=="" set "NAME2=!NAME2:~0,19!..."
set "PAD2=!NAME2!                        "
set "PAD2=!PAD2:~0,24!"

if /i "!STATUS!"=="SUCCESS" (
    set "PAD3=      !COUNT!"
    set "PAD3=!PAD3:~-6!"
    echo   !PAD1!!PAD2!!PAD3!
    set /a FILES_CONVERTED+=1
    set /a TITLES_CONVERTED+=COUNT
) else (
    echo   !PAD1!!PAD2!FAILED
    set /a FAILED_FILES+=1
)
exit /b


:READ_KEY
set "KEY="
for /f "usebackq delims=" %%K in (`powershell.exe -NoProfile -Command "$ign=@(16,160,161,17,162,163,18,164,165); do { $k=[System.Console]::ReadKey($true) } while ($ign -contains [int]$k.Key); if ($k.Key -eq 27) { 'ESC' } else { $k.KeyChar }" 2^>nul`) do (
    set "KEY=%%K"
)
exit /b
