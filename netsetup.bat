@echo off
chcp 936 >nul
setlocal enabledelayedexpansion
title Network Setup Tool

:: Check admin rights
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting administrator privileges...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

:MENU
call :GET_CURRENT_IP
call :GET_DHCP_STATUS

cls
echo ============================================
echo         Network Setup Tool
echo ============================================
echo.
echo  Current Status: %dhcp_status%
echo  IP Address:     %current_ip%
echo  Adapter:        %current_adapter%
echo.
echo --------------------------------------------
echo.
echo  [1] DHCP - Auto Obtain IP
echo  [2] Static IP from config.ini
echo  [3] Show Current Network Config
echo  [4] Exit
echo.
echo ============================================
echo.

set /p choice=Select option [1-4]: 

if "%choice%"=="1" goto DHCP
if "%choice%"=="2" goto STATIC
if "%choice%"=="3" goto SHOW
if "%choice%"=="4" goto EXIT

echo Invalid selection, please try again...
timeout /t 2 >nul
goto MENU

:: ============================================
:: Get current IP address
:: ============================================
:GET_CURRENT_IP
set "current_ip=Not connected"
set "current_adapter=Unknown"

:: Get active adapter name
for /f "skip=1 tokens=*" %%a in ('wmic nic where "NetConnectionStatus=2" get NetConnectionID /value 2^>nul') do (
    if "!current_adapter!"=="Unknown" (
        for /f "tokens=2 delims==" %%b in ("%%a") do (
            for /f "tokens=*" %%c in ("%%b") do (
                set "current_adapter=%%c"
            )
        )
    )
)

:: Get IP address from ipconfig - skip APIPA addresses (169.254.x.x)
for /f "tokens=*" %%a in ('ipconfig ^| findstr /i "IPv4"') do (
    for /f "tokens=2 delims=:" %%b in ("%%a") do (
        for /f "tokens=*" %%c in ("%%b") do (
            set "temp_ip=%%c"
            :: Check if it's not an APIPA address
            echo !temp_ip! | findstr /b " 169.254." >nul
            if errorlevel 1 (
                set "current_ip=%%c"
                goto :eof
            )
        )
    )
)
goto :eof

:: ============================================
:: Get DHCP status for the active adapter
:: ============================================
:GET_DHCP_STATUS
set "dhcp_status=Unknown"

:: Check if adapter was found
if "%current_adapter%"=="Unknown" (
    set "dhcp_status=No Adapter"
    goto :eof
)

:: Use PowerShell to check DHCP status for IP-enabled adapters
:: Skip APIPA (169.254.x.x), check the first real IP-enabled adapter
for /f "tokens=*" %%a in ('powershell -NoProfile -Command "Get-CimInstance Win32_NetworkAdapterConfiguration | Where-Object {$_.IPEnabled -and $_.IPAddress -notmatch '169\.254\.'} | Select-Object -First 1 -ExpandProperty DHCPEnabled" 2^>nul') do (
    if "%%a"=="True" (
        set "dhcp_status=DHCP (Auto)"
    ) else (
        set "dhcp_status=Static (Manual)"
    )
)

goto :eof

:DHCP
cls
echo ============================================
echo         DHCP - Auto Obtain IP
echo ============================================
echo.

:: Get active network adapter
set "adapter="
for /f "skip=1 tokens=*" %%a in ('wmic nic where "NetConnectionStatus=2" get NetConnectionID /value 2^>nul') do (
    if not defined adapter (
        for /f "tokens=2 delims==" %%b in ("%%a") do (
            for /f "tokens=*" %%c in ("%%b") do set "adapter=%%c"
        )
    )
)

if not defined adapter (
    echo No active network adapter found!
    pause
    goto MENU
)

echo Active adapter: %adapter%
echo.
echo Configuring DHCP...

:: Set DHCP
netsh interface ip set address name="%adapter%" source=dhcp >nul 2>&1
if %errorlevel% neq 0 (
    echo Failed to set IP address!
    pause
    goto MENU
)

:: Set DNS to auto
netsh interface ip set dns name="%adapter%" source=dhcp >nul 2>&1
netsh interface ip add dns name="%adapter%" addr=none index=2 >nul 2>&1

echo IP address set to DHCP
echo DNS set to DHCP
echo.
echo Refreshing network config...

:: Release and renew IP
ipconfig /release >nul 2>&1
ipconfig /renew >nul 2>&1
ipconfig /flushdns >nul 2>&1

echo Network config refreshed
echo.

:: Show current config
echo Current Network Config:
echo --------------------------------------------
ipconfig | findstr /i "IPv4 Subnet Default"
echo.

:: Check network connectivity
call :CHECK_NETWORK

pause
goto MENU

:STATIC
cls
echo ============================================
echo         Static IP Configuration
echo ============================================
echo.

:: Check if config file exists
if not exist "%~dp0config.ini" (
    echo Error: config.ini not found!
    echo Please ensure config.ini is in the same directory.
    pause
    goto MENU
)

echo Reading config file...
echo.

:: Read config file
set "IP="
set "Mask="
set "Gateway="
set "DNS1="
set "DNS2="
set "Target="

for /f "usebackq tokens=1,2 delims==" %%a in ("%~dp0config.ini") do (
    if /i "%%a"=="IP" set "IP=%%b"
    if /i "%%a"=="Mask" set "Mask=%%b"
    if /i "%%a"=="Gateway" set "Gateway=%%b"
    if /i "%%a"=="DNS1" set "DNS1=%%b"
    if /i "%%a"=="DNS2" set "DNS2=%%b"
    if /i "%%a"=="Target" set "Target=%%b"
)

:: Check required parameters
if not defined IP (
    echo Error: IP address missing in config!
    pause
    goto MENU
)
if not defined Mask (
    echo Error: Subnet mask missing in config!
    pause
    goto MENU
)
if not defined Gateway (
    echo Error: Gateway missing in config!
    pause
    goto MENU
)

echo Config loaded:
echo   IP:        %IP%
echo   Mask:      %Mask%
echo   Gateway:   %Gateway%
echo   DNS1:      %DNS1%
echo   DNS2:      %DNS2%
echo   Target:    %Target%
echo.

:: Get active adapter
set "adapter="
for /f "skip=1 tokens=*" %%a in ('wmic nic where "NetConnectionStatus=2" get NetConnectionID /value 2^>nul') do (
    if not defined adapter (
        for /f "tokens=2 delims==" %%b in ("%%a") do (
            for /f "tokens=*" %%c in ("%%b") do set "adapter=%%c"
        )
    )
)

if not defined adapter (
    echo No active network adapter found!
    pause
    goto MENU
)

echo Active adapter: %adapter%
echo.
echo Applying static IP config...

:: Set static IP
netsh interface ip set address name="%adapter%" source=static addr=%IP% mask=%Mask% gateway=%Gateway% gwmetric=1 >nul 2>&1
if %errorlevel% neq 0 (
    echo Failed to set IP address!
    pause
    goto MENU
)

:: Set DNS
if defined DNS1 (
    netsh interface ip set dns name="%adapter%" source=static addr=%DNS1% register=primary >nul 2>&1
    echo Primary DNS set: %DNS1%
)

if defined DNS2 (
    netsh interface ip add dns name="%adapter%" addr=%DNS2% index=2 >nul 2>&1
    echo Secondary DNS set: %DNS2%
)

echo.
echo Static IP config applied
echo.
echo Flushing DNS cache...
ipconfig /flushdns >nul 2>&1

echo.
echo Current Network Config:
echo --------------------------------------------
ipconfig | findstr /i "IPv4 Subnet Default"
echo.

:: Check network connectivity
call :CHECK_NETWORK

pause
goto MENU

:CHECK_NETWORK
echo ============================================
echo         Network Connectivity Check
echo ============================================
echo.

if not defined Target (
    set "Target=223.5.5.5"
)

echo Pinging %Target%...
echo.

ping -n 4 -w 1000 %Target% >nul 2>&1
if %errorlevel% equ 0 (
    echo [OK] Network connection successful!
    echo.
    ping -n 2 -w 1000 %Target% | findstr /i "time"
) else (
    echo [X] Network connection failed!
    echo Please check:
    echo   1. Network cable connection
    echo   2. IP configuration
    echo   3. Target address reachable
)
echo.
goto :eof

:SHOW
cls
echo ============================================
echo         Current Network Configuration
echo ============================================
echo.
ipconfig /all
echo.
pause
goto MENU

:EXIT
exit /b
