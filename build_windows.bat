@echo off
rem Builds Todo Tasks for Windows and opens the folder with the .exe.
rem Needs Flutter on PATH and Visual Studio 2022 with the
rem "Desktop development with C++" workload installed.
setlocal
cd /d "%~dp0"

where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter was not found on PATH.
  echo Install Flutter, then add its bin folder to PATH and run this again.
  pause
  exit /b 1
)

echo == 1/5 Enabling Windows desktop support
call flutter config --enable-windows-desktop
if errorlevel 1 goto failed

echo == 2/5 Fetching packages
call flutter pub get
if errorlevel 1 goto failed

echo == 3/5 Checking the code
call flutter analyze
if errorlevel 1 goto failed

echo == 4/5 Running the tests
call flutter test
if errorlevel 1 goto failed

echo == 5/5 Building the release
call flutter build windows --release
if errorlevel 1 goto failed

echo.
echo Done. The program is:
echo   %CD%\build\windows\x64\runner\Release\todo_tasks.exe
echo Keep the whole Release folder together: the exe needs the DLLs beside it.
start "" "%CD%\build\windows\x64\runner\Release"
exit /b 0

:failed
echo.
echo Something failed above. Fix it and run this file again.
pause
exit /b 1
