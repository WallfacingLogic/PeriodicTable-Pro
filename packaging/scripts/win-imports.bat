@echo off
setlocal
set EXE=C:\Projects\C++\元素周期表\build-release\Release\PeriodicTable.exe
echo === SIZE ===
for %%F in ("%EXE%") do echo %%~zF bytes
echo === IMPORTS ===
C:\msys64\ucrt64\bin\objdump.exe -p "%EXE%" | findstr "DLL Name"
