@echo off
rem Builds an installable setup.exe from a finished Windows release.
rem Run build_windows.bat first, then this.
setlocal
cd /d "%~dp0"

set "ISCC=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
if not exist "%ISCC%" set "ISCC=%ProgramFiles%\Inno Setup 6\ISCC.exe"
if not exist "%ISCC%" (
  echo Inno Setup 6 was not found.
  echo Install it from https://jrsoftware.org/isdl.php and run this file again.
  pause
  exit /b 1
)

if not exist "build\windows\x64\runner\Release\todo_tasks.exe" (
  echo There is no release build yet. Run build_windows.bat first.
  pause
  exit /b 1
)

"%ISCC%" "windows\installer\todo_tasks.iss"
if errorlevel 1 goto failed

echo.
echo Installer written to: %CD%\dist
start "" "%CD%\dist"
exit /b 0

:failed
echo.
echo The installer build failed. Read the messages above.
pause
exit /b 1
