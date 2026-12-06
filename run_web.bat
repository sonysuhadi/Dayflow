@echo off
REM ============================================================
REM  Jalankan DayFlow di Chrome dengan software WebGL (SwiftShader).
REM  Pakai file ini kalau Chrome menampilkan:
REM    "Shader compilation error" / "(unknown error)"
REM  yang disebabkan driver GPU (mis. AMD Radeon) di Chrome.
REM ============================================================
flutter run -d chrome ^
  --web-browser-flag="--use-angle=swiftshader" ^
  --web-browser-flag="--enable-unsafe-swiftshader"
pause
