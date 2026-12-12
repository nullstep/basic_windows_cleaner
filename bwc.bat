@echo off
setlocal EnableExtensions
title basic windows cleaner

net session >nul 2>&1

if %errorlevel% neq 0 (
    echo requesting administrator privileges...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo.
echo ██                            ██
echo ████████  ███████      █████      ███████
echo ██    ██  ██   ██      ██     ██  ██
echo ████████  ████████  █████     ██  ███████
echo.
echo             ██                 ██
echo ██  ██  ██      ███████  ████████  ████████  ██  ██  ██     █████
echo ██  ██  ██  ██  ██   ██  ██    ██  ██    ██  ██  ██  ██     ██
echo ██████████  ██  ██   ██  ████████  ████████  ██████████  █████
echo.
echo          ██
echo ███████  ██  ██████   ███████   ███████  ██████   ███████
echo ██       ██  ██ ██    ██   ██   ██   ██  ██ ██    ██
echo ███████  ██  ███████  ████████  ██   ██  ███████  ██
echo.
echo - by nullstep

echo checking initial disk space...

for /f %%A in ('powershell -NoProfile -Command "[System.IO.DriveInfo]::new($env:SystemDrive).AvailableFreeSpace"') do set "FREE_BEFORE=%%A"

if not defined FREE_BEFORE (
    echo unable to measure initial disk space.
    pause
    exit /b 1
)

echo initial free disk space recorded
echo.

:: clean temp user files

echo [1/17] cleaning user temporary files...

call :CleanFolder "%TEMP%"
call :CleanFolder "%LOCALAPPDATA%\Temp"

:: clean windows temp files

echo [2/17] cleaning windows temporary files...

call :CleanFolder "%WINDIR%\Temp"

:: clean chrome cache

echo [3/17] cleaning google chrome cache...

tasklist /fi "imagename eq chrome.exe" | findstr /i "chrome.exe" >nul

if errorlevel 1 (
    for /d %%P in ("%LOCALAPPDATA%\Google\Chrome\User Data\*") do (
        call :CleanFolder "%%P\Cache"
        call :CleanFolder "%%P\Code Cache"
        call :CleanFolder "%%P\GPUCache"
    )
) else (
    echo chrome is running - skipped
)

:: clean edge cache

echo [4/17] cleaning micro$oft edge cache...

tasklist /fi "imagename eq msedge.exe" | findstr /i "msedge.exe" >nul

if errorlevel 1 (
    for /d %%P in ("%LOCALAPPDATA%\Microsoft\Edge\User Data\*") do (
        call :CleanFolder "%%P\Cache"
        call :CleanFolder "%%P\Code Cache"
        call :CleanFolder "%%P\GPUCache"
    )
) else (
    echo edge is running - skipped
)

:: clean firefox cache

echo [5/17] cleaning firefox cache...

tasklist /fi "imagename eq firefox.exe" | findstr /i "firefox.exe" >nul

if errorlevel 1 (
    for /d %%P in ("%APPDATA%\Mozilla\Firefox\Profiles\*") do (
        call :CleanFolder "%%P\cache2"
        call :CleanFolder "%%P\startupCache"
    )
) else (
    echo firefox is running - skipped
)

:: clean directx shader cache

echo [6/17] cleaning directx shader cache...

call :CleanFolder "%LOCALAPPDATA%\D3DSCache"

:: clean windows error reports

echo [7/17] cleaning windows error reports...

call :CleanFolder "%LOCALAPPDATA%\Microsoft\Windows\WER"
call :CleanFolder "%PROGRAMDATA%\Microsoft\Windows\WER\ReportArchive"
call :CleanFolder "%PROGRAMDATA%\Microsoft\Windows\WER\ReportQueue"

:: clean thumbnail cache

echo [8/17] cleaning thumbnail cache...

taskkill /f /im explorer.exe >nul 2>&1

call :CleanFolder "%LOCALAPPDATA%\Microsoft\Windows\Explorer"

start explorer.exe

:: clean windows update cache

echo [9/17] cleaning windows update download cache...

net stop bits /y >nul 2>&1
net stop wuauserv /y >nul 2>&1

call :CleanFolder "%WINDIR%\SoftwareDistribution\Download"

net start wuauserv >nul 2>&1
net start bits >nul 2>&1

:: clean old windows logs

echo [10/17] cleaning old windows log files...

:: cbs logs older than 14 days

if exist "%WINDIR%\Logs\CBS" (
    forfiles /p "%WINDIR%\Logs\CBS" /m CbsPersist_*.log /d -14 /c "cmd /c del /q @path" 2>nul
    forfiles /p "%WINDIR%\Logs\CBS" /m CbsPersist_*.cab /d -14 /c "cmd /c del /q @path" 2>nul
)

:: windows setup logs older than 30 days

if exist "%WINDIR%\Panther" (
    forfiles /p "%WINDIR%\Panther" /m *.log /d -30 /c "cmd /c del /q @path" 2>nul
    forfiles /p "%WINDIR%\Panther" /m *.etl /d -30 /c "cmd /c del /q @path" 2>nul
)

:: clean crash dumps

echo [11/17] cleaning crash dumps...

call :CleanFolder "%LOCALAPPDATA%\CrashDumps"
call :CleanFolder "%WINDIR%\Minidump"

if exist "%WINDIR%\MEMORY.DMP" (
    del /f /q "%WINDIR%\MEMORY.DMP" >nul 2>&1
)

:: clean recent file history

echo [12/17] cleaning recent file history...

call :CleanFolder "%APPDATA%\Microsoft\Windows\Recent"

:: clean temp install files

echo [13/17] cleaning old temporary installer files...

if exist "%TEMP%" (
    forfiles /p "%TEMP%" /m *.msi /d -7 /c "cmd /c del /q @path" 2>nul
    forfiles /p "%TEMP%" /m *.msp /d -7 /c "cmd /c del /q @path" 2>nul
)

if exist "%LOCALAPPDATA%\Temp" (
    forfiles /p "%LOCALAPPDATA%\Temp" /m *.msi /d -7 /c "cmd /c del /q @path" 2>nul
    forfiles /p "%LOCALAPPDATA%\Temp" /m *.msp /d -7 /c "cmd /c del /q @path" 2>nul
)

:: empty bin

echo [14/17] emptying recycle bin...

powershell -NoProfile -Command "Clear-RecycleBin -Force -ErrorAction SilentlyContinue"

:: flush dns cache

echo [15/17] flushing DNS...

ipconfig /flushdns

:: clean windows components

echo [16/17] cleaning windows component store...

echo.
echo this may take several minutes
echo.

Dism.exe /Online /Cleanup-Image /StartComponentCleanup

:: clean windows event logs

echo [17/17] clearing windows event logs...

for /f "delims=" %%L in ('wevtutil el') do (
    wevtutil cl "%%L" >nul 2>&1
)

:Finished

echo.
echo measuring final disk space...

for /f %%A in ('powershell -NoProfile -Command "[System.IO.DriveInfo]::new($env:SystemDrive).AvailableFreeSpace"') do set "FREE_AFTER=%%A"

if not defined FREE_AFTER (
    echo unable to measure final disk space.
    goto Summary
)

:Summary

echo.
echo report...
echo.

echo system drive: %SystemDrive%
echo.

if defined FREE_AFTER (
    powershell -NoProfile -Command ^
    "$before=[decimal]$env:FREE_BEFORE; $after=[decimal]$env:FREE_AFTER; $diff=$after-$before; Write-Host ('free space before : {0:N2} GB' -f ($before/1GB)); Write-Host ('free space after  : {0:N2} GB' -f ($after/1GB)); Write-Host ''; if ($diff -ge 0) { Write-Host ('space reclaimed   : {0:N2} MB ({1:N3} GB)' -f ($diff/1MB),($diff/1GB)) } else { Write-Host ('free space reduced: {0:N2} MB' -f (-$diff/1MB)) }"
) else (
    echo disk space report unavailable
)

echo.
echo done
echo.
echo some files may remain if they were locked or inaccessible
echo.

pause
exit /b

:: folder clean function

:CleanFolder

if not exist "%~1\" exit /b

del /f /s /q "%~1\*" >nul 2>&1

for /d %%D in ("%~1\*") do (
    if exist "%%~fD" rd /s /q "%%~fD" >nul 2>&1
)

exit /b
