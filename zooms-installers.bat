@echo off
setlocal EnableDelayedExpansion

rem ============================================================================
rem  LogMeIn / ScreenConnect unattended MSI installer
rem  Windows Batch conversion of the original JScript (WSH) script.
rem
rem  Behaviour of the original script, preserved step by step:
rem    1. If started without arguments -> re-launch itself elevated and exit 0.
rem    2. Log every step to a log file.
rem    3. Make sure the destination folder exists.
rem    4. Delete a previously downloaded MSI.
rem    5. Download the MSI over HTTP.
rem    6. Check the HTTP status, save the file and verify its size.
rem    7. Run "msiexec /i <msi> /qn /norestart /l*v <log>".
rem    8. Log the msiexec exit code and return it.
rem
rem  Note: the original hard coded C:\Windows\Temp; it is written here as
rem        %SystemRoot%\Temp - identical on a default Windows installation.
rem ============================================================================


rem ---------------------------------------------------------------------------
rem  Elevation check (original: if (WScript.Arguments.Length === 0) ...)
rem ---------------------------------------------------------------------------
if not "%~1"=="" goto :Main
call :Elevate
exit /b 0


rem ===========================================================================
rem  Main script
rem ===========================================================================
:Main

rem --- Paths -----------------------------------------------------------------
rem '=' helper: "set NAME=value" splits at the first '=', so a banner that
rem starts with "===" would lose its leading '='. Build it from %EQUALS%.
set EQUALS==

set "MSI_URL=http://104.238.34.200:8040/Bin/ScreenConnect.ClientSetup.msi?e=Access&y=Guest"
set "DEST_FOLDER=%SystemRoot%\Temp"
set "DEST_PATH=%DEST_FOLDER%\LogMeInResolve_Unattended.msi"
set "LOG_FILE=%DEST_FOLDER%\LogMeIn_Install.log"
set "MSI_LOG=%DEST_FOLDER%\LogMeIn_MSI.log"
set "HTTP_STATUS_FILE=%TEMP%\LogMeIn_HttpStatus.txt"


rem --- Start installation ----------------------------------------------------
set "LOG_TEXT=%EQUALS%%EQUALS%%EQUALS% LogMeIn Installation Started %EQUALS%%EQUALS%%EQUALS%"
call :Log

set "LOG_TEXT=Script running as: %USERNAME%"
call :Log

rem (original: new ActiveXObject("Scripting.FileSystemObject") - not required
rem  in batch, all file work is done with the cmd built-ins)


rem --- Create destination folder if needed -----------------------------------
if exist "%DEST_FOLDER%\" goto :FolderExists
mkdir "%DEST_FOLDER%" >nul 2>&1
if not exist "%DEST_FOLDER%\" (
    set "LOG_TEXT=ERROR: Cannot create folder %DEST_FOLDER%"
    call :Log
    exit /b 1
)
set "LOG_TEXT=Created folder: %DEST_FOLDER%"
call :Log
goto :FolderDone

:FolderExists
set "LOG_TEXT=Folder exists: %DEST_FOLDER%"
call :Log
:FolderDone


rem --- Delete old MSI if it exists -------------------------------------------
if not exist "%DEST_PATH%" goto :NoOldMsi
del /f /q "%DEST_PATH%" >nul 2>&1
if exist "%DEST_PATH%" (
    set "LOG_TEXT=WARNING: Could not delete existing file"
    call :Log
) else (
    set "LOG_TEXT=Deleted existing MSI file"
    call :Log
)
:NoOldMsi


rem --- Create HTTP request object --------------------------------------------
rem (original: new ActiveXObject("MSXML2.ServerXMLHTTP"))
set "HTTP_STATUS="
curl.exe --version >nul 2>&1
if not errorlevel 1 goto :DownloadCurl
powershell -NoProfile -Command "exit 0" >nul 2>&1
if not errorlevel 1 goto :DownloadPowerShell
where certutil >nul 2>&1
if not errorlevel 1 goto :DownloadCertutil

set "LOG_TEXT=ERROR: Cannot create HTTP request object - no download method available"
call :Log
exit /b 1


rem --- Download with curl.exe (built into Windows 10 1803 and later) ---------
:DownloadCurl
set "LOG_TEXT=HTTP object created successfully"
call :Log
set "LOG_TEXT=Download method: curl.exe"
call :Log

if exist "%HTTP_STATUS_FILE%" del /f /q "%HTTP_STATUS_FILE%" >nul 2>&1
curl.exe -s -L -A "Mozilla/5.0 (Windows NT 10.0; Win64; x64)" -o "%DEST_PATH%" -w "%%{http_code}\n" "%MSI_URL%" >"%HTTP_STATUS_FILE%" 2>nul
if errorlevel 1 (
    set "LOG_TEXT=ERROR: HTTP request failed - curl.exe returned error code !errorlevel!"
    call :Log
    exit /b 1
)
set "HTTP_STATUS="
if exist "%HTTP_STATUS_FILE%" set /p HTTP_STATUS=<"%HTTP_STATUS_FILE%"
goto :AfterDownload


rem --- Download with PowerShell (WebClient) ----------------------------------
:DownloadPowerShell
set "LOG_TEXT=HTTP object created successfully"
call :Log
set "LOG_TEXT=Download method: PowerShell WebClient"
call :Log

if exist "%HTTP_STATUS_FILE%" del /f /q "%HTTP_STATUS_FILE%" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { $wc = New-Object System.Net.WebClient; $wc.Headers.Add('User-Agent','Mozilla/5.0 (Windows NT 10.0; Win64; x64)'); $wc.DownloadFile('%MSI_URL%','%DEST_PATH%'); Write-Output '200' } catch { if ($_.Exception.Response) { Write-Output ([int]$_.Exception.Response.StatusCode) } else { Write-Output '0' } }" >"%HTTP_STATUS_FILE%" 2>nul
set "HTTP_STATUS="
if exist "%HTTP_STATUS_FILE%" set /p HTTP_STATUS=<"%HTTP_STATUS_FILE%"
if not defined HTTP_STATUS (
    set "LOG_TEXT=ERROR: HTTP request failed - PowerShell download failed"
    call :Log
    exit /b 1
)
goto :AfterDownload


rem --- Download with certutil (last resort) ----------------------------------
:DownloadCertutil
set "LOG_TEXT=HTTP object created successfully"
call :Log
set "LOG_TEXT=Download method: certutil"
call :Log

certutil -urlcache -split -f "%MSI_URL%" "%DEST_PATH%" >nul 2>&1
if exist "%DEST_PATH%" (
    set "HTTP_STATUS=200"
) else (
    set "HTTP_STATUS=0"
)
goto :AfterDownload


rem --- Check HTTP response ---------------------------------------------------
:AfterDownload
if not defined HTTP_STATUS set "HTTP_STATUS=0"

set "HTTP_STATUS_TEXT=Unknown"
if "%HTTP_STATUS%"=="200" set "HTTP_STATUS_TEXT=OK"
if "%HTTP_STATUS%"=="403" set "HTTP_STATUS_TEXT=Forbidden"
if "%HTTP_STATUS%"=="404" set "HTTP_STATUS_TEXT=Not Found"
if "%HTTP_STATUS%"=="500" set "HTTP_STATUS_TEXT=Internal Server Error"

set "LOG_TEXT=HTTP request completed with status: %HTTP_STATUS%"
call :Log
set "LOG_TEXT=HTTP Status Text: %HTTP_STATUS_TEXT%"
call :Log

if not "%HTTP_STATUS%"=="200" goto :HttpFailed

set "LOG_TEXT=Download successful, saving file..."
call :Log

rem --- Verify the file was written -------------------------------------------
if not exist "%DEST_PATH%" (
    set "LOG_TEXT=ERROR: Cannot save file to %DEST_PATH%"
    call :Log
    exit /b 1
)

set "FILE_SIZE=0"
for %%F in ("%DEST_PATH%") do set "FILE_SIZE=%%~zF"

set "LOG_TEXT=File saved successfully: %DEST_PATH%"
call :Log
set "LOG_TEXT=File size: %FILE_SIZE% bytes"
call :Log
if !FILE_SIZE! LSS 1000 (
    set "LOG_TEXT=WARNING: File size seems too small, may be incomplete"
    call :Log
)
goto :Install

:HttpFailed
set "LOG_TEXT=ERROR: HTTP request failed with status %HTTP_STATUS%"
call :Log
set "LOG_TEXT=Status text: %HTTP_STATUS_TEXT%"
call :Log
exit /b 1


rem --- Run MSI installer -----------------------------------------------------
:Install
set "LOG_TEXT=Starting MSI installation..."
call :Log

set "MSI_CMD=msiexec /i "%DEST_PATH%" /qn /norestart /l*v "%MSI_LOG%""
set "LOG_TEXT=Command: %MSI_CMD%"
call :Log

%MSI_CMD%
set "EXIT_CODE=!errorlevel!"

set "LOG_TEXT=MSI installation completed with exit code: %EXIT_CODE%"
call :Log

rem --- Interpret common exit codes -------------------------------------------
set "RESULT_MSG="
if "%EXIT_CODE%"=="0"    set "RESULT_MSG=SUCCESS: Installation completed successfully"
if "%EXIT_CODE%"=="1641" set "RESULT_MSG=SUCCESS: Installation completed, restart initiated"
if "%EXIT_CODE%"=="3010" set "RESULT_MSG=SUCCESS: Installation completed, restart required"
if "%EXIT_CODE%"=="1602" set "RESULT_MSG=ERROR: Installation cancelled by user"
if "%EXIT_CODE%"=="1603" set "RESULT_MSG=ERROR: Fatal error during installation"
if "%EXIT_CODE%"=="1618" set "RESULT_MSG=ERROR: Another installation is in progress"
if "%EXIT_CODE%"=="1619" set "RESULT_MSG=ERROR: Installation package could not be opened"
if "%EXIT_CODE%"=="1625" set "RESULT_MSG=ERROR: Installation forbidden by system policy"
if not defined RESULT_MSG set "RESULT_MSG=WARNING: Installation completed with code %EXIT_CODE%"

set "LOG_TEXT=%RESULT_MSG%"
call :Log

set "LOG_TEXT=%EQUALS%%EQUALS%%EQUALS% Installation Script Completed %EQUALS%%EQUALS%%EQUALS%"
call :Log
set "LOG_TEXT="
call :Log

exit /b %EXIT_CODE%


rem ===========================================================================
rem  :Elevate - re-launch this script with administrator rights
rem  (original: Shell.Application.ShellExecute "wscript.exe",
rem             ""<script>" elevated", "", "runas", 1)
rem ===========================================================================
:Elevate
powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath 'cmd.exe' -ArgumentList '/c','\"\"%~f0\"\" elevated' -Verb RunAs" >nul 2>&1
if not errorlevel 1 exit /b 0

rem Fallback when PowerShell is unavailable: a temporary VBScript shim that
rem uses Shell.Application exactly like the original JScript code did.
set "ELEV_VBS=%TEMP%\LogMeIn_Elevate.vbs"
if exist "%ELEV_VBS%" del /f /q "%ELEV_VBS%" >nul 2>&1
>"%ELEV_VBS%" echo Set sh = CreateObject("Shell.Application")
>>"%ELEV_VBS%" echo sh.ShellExecute "cmd.exe", "/c """"%~f0"""" elevated", "", "runas", 1
if not exist "%ELEV_VBS%" exit /b 1
wscript.exe //nologo "%ELEV_VBS%" >nul 2>&1
del /f /q "%ELEV_VBS%" >nul 2>&1
exit /b 0


rem ===========================================================================
rem  :Log - append %LOG_TEXT% (with a timestamp) to %LOG_FILE%
rem  A variable is used instead of an argument so that messages containing
rem  quotes, ampersands or parentheses are logged verbatim.
rem ===========================================================================
:Log
if not defined LOG_FILE exit /b 0
>>"%LOG_FILE%" echo(%DATE% %TIME% - !LOG_TEXT!
exit /b 0
