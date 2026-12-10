@echo off
setlocal

set "PROJECT_HOME=%~dp0"
set "JAVA_HOME=C:\Program Files\Java\jdk-21"
set "JRE_HOME=%JAVA_HOME%"
set "CATALINA_HOME=C:\Users\Admin\Downloads\apache-tomcat-10.1.60-windows-x64\apache-tomcat-10.1.60"
set "CATALINA_BASE=%CATALINA_HOME%"

if not exist "%PROJECT_HOME%pom.xml" (
  echo ERROR: PetCare project was not found at "%PROJECT_HOME%".
  pause
  exit /b 1
)
if not exist "%JAVA_HOME%\bin\java.exe" (
  echo ERROR: Java 21 was not found at "%JAVA_HOME%".
  pause
  exit /b 1
)
if not exist "%CATALINA_HOME%\bin\startup.bat" (
  echo ERROR: Tomcat 10.1.60 was not found at "%CATALINA_HOME%".
  pause
  exit /b 1
)

call "%PROJECT_HOME%build-tomcat.bat"
if errorlevel 1 (
  echo ERROR: PetCare build or deployment failed. Tomcat was not started.
  pause
  exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%PROJECT_HOME%start-tomcat.ps1"
if errorlevel 1 (
  echo ERROR: PetCare could not be started and verified.
  pause
  exit /b 1
)

endlocal
exit /b 0
