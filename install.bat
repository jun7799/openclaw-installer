@echo off
chcp 65001 >nul 2>&1
title OpenClaw 一键安装

echo.
echo ========================================
echo   OpenClaw 一键安装工具
echo ========================================
echo.

:: 检查是否有管理员权限
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [INFO] 正在请求管理员权限...
    powershell -Command "Start-Process PowerShell -Verb RunAs -ArgumentList '-ExecutionPolicy Bypass -File \"%~dp0install.ps1\"'"
    exit /b
)

:: 运行 PowerShell 脚本
powershell -ExecutionPolicy Bypass -File "%~dp0install.ps1"

echo.
pause
