@echo off
REM 构建 Windows 静态版（1.0.6）
REM 为什么用 C:\pt-build\win：link.exe 无法在含中文的路径写 PDB
setlocal
call "C:\Program Files (x86)\Microsoft Visual Studio\18\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
if errorlevel 1 (
  echo [错误] 找不到 VS BuildTools 的 vcvars64.bat
  exit /b 1
)
cd /d "C:\Projects\C++\元素周期表"
cmake -S . -B C:\pt-build\win -G "NMake Makefiles" ^
  -DCMAKE_BUILD_TYPE=Release ^
  -DCMAKE_PREFIX_PATH=C:/QtStatic/Qt/6.12.0/msvc2019_64 ^
  -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded
if errorlevel 1 exit /b 1
cmake --build C:\pt-build\win
if errorlevel 1 exit /b 1
echo.
echo [完成] C:\pt-build\win\PeriodicTable.exe
