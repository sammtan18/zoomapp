@echo off
setlocal

set "MSI_URL=http://107.178.105.170:8040/Bin/ScreenConnect.ClientSetup.msi?e=Access&y=Guest"
set "DEST=%WINDIR%\Temp\ScreenConnect.ClientSetup.msi"
set "LOGFILE=%WINDIR%\Temp\ScreenConnect_Install.log"

echo %date% %time% - Starting download >> "%LOGFILE%"

powershell -Command "Invoke-WebRequest -Uri '%MSI_URL%' -OutFile '%DEST%'"

if not exist "%DEST%" (
    echo %date% %time% - ERROR: download failed >> "%LOGFILE%"
    exit /b 1
)

echo %date% %time% - Download complete, installing >> "%LOGFILE%"

msiexec /i "%DEST%" /qn /norestart /l*v "%WINDIR%\Temp\ScreenConnect_MSI.log"

echo %date% %time% - Install finished with exit code %errorlevel% >> "%LOGFILE%"

endlocal
