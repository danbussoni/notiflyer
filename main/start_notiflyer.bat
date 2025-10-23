@echo off
SET ScriptPath=%~dp0windows_notification_daemon.ps1

powershell.exe -Command "Start-Process PowerShell -ArgumentList '-NoExit -ExecutionPolicy Bypass -File \"%ScriptPath%\"' -Verb RunAs -WindowStyle Normal"