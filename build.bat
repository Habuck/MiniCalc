@echo off
cd /d "%~dp0"
set "ASM=fasmarm.exe"
if exist "%~dp0fasmarm.exe" set "ASM=%~dp0fasmarm.exe"
"%ASM%" kernel7.asm kernel7.img
if errorlevel 1 (
  echo That bai. Copy fasmarm.exe vao thu muc nay, roi chay lai build.bat
  exit /b 1
)
copy /y kernel7.img kernel7.bin >nul
echo Da tao kernel7.img va kernel7.bin
