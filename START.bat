@echo off
title Romany Project - Starting...
set PORT=3000

echo.
echo =====================================
echo   Starting Romany Project
echo =====================================
echo.

if not exist "node_modules" (
    echo Installing packages for first time...
    echo.
    call npm install
    echo.
    echo Packages installed!
    echo.
)

echo Starting server with public URL...
echo.
echo Press Ctrl+C to stop the server
echo.
echo =====================================
echo.

node start-public.js

pause
