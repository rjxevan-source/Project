@echo off
setlocal
pushd "%~dp0"

where node >nul 2>nul
if errorlevel 1 (
  echo Node.js is required. Install Node.js 18.x and run this script again.
  popd
  exit /b 1
)

if not exist node_modules (
  call npm ci --ignore-scripts
  if errorlevel 1 (
    echo Failed to install the locked backend dependencies.
    popd
    exit /b 1
  )
)

if not exist ..\gui\assets\backend mkdir ..\gui\assets\backend

echo Building lawinserver.exe from the checked-in JavaScript source...
call npx --no-install nexe index.js --target windows-x64-18.15.0 --build --output ..\gui\assets\backend\lawinserver.exe --make="-j2"
if errorlevel 1 (
  echo Backend build failed.
  popd
  exit /b 1
)

if not exist ..\gui\assets\backend\lawinserver.exe (
  echo Backend build did not produce the expected executable.
  popd
  exit /b 1
)

echo Backend rebuilt at gui\assets\backend\lawinserver.exe
popd
exit /b 0
