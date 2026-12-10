@echo off
setlocal EnableExtensions EnableDelayedExpansion

set "PROJECT_HOME=%~dp0"
if not defined JAVA_HOME set "JAVA_HOME=C:\Program Files\Java\jdk-21"
if not defined CATALINA_HOME (
  echo ERROR: CATALINA_HOME is not set. Run this script through run-tomcat.bat.
  exit /b 1
)
if not defined CATALINA_BASE set "CATALINA_BASE=%CATALINA_HOME%"

set "WEBAPP_SOURCE=%PROJECT_HOME%src\main\webapp"
set "JAVA_SOURCE=%PROJECT_HOME%src\main\java"
set "CLASSES_DIR=%PROJECT_HOME%target\classes"
set "BUILD_APP_HOME=%PROJECT_HOME%target\PetCare"
set "WAR_FILE=%PROJECT_HOME%target\PetCare.war"
set "APP_HOME=%CATALINA_BASE%\webapps\PetCare"
set "SERVLET_JAR=%CATALINA_HOME%\lib\servlet-api.jar"
set "JAR_EXE=%JAVA_HOME%\bin\jar.exe"
set "SOURCE_LIST=%TEMP%\petcare-sources-%RANDOM%.txt"
set "SOURCE_COUNT=0"

if not exist "%JAVA_HOME%\bin\javac.exe" (
  echo ERROR: Java compiler not found at "%JAVA_HOME%\bin\javac.exe".
  exit /b 1
)
if not exist "%CATALINA_HOME%\bin\startup.bat" (
  echo ERROR: Tomcat startup script not found under "%CATALINA_HOME%".
  exit /b 1
)
if not exist "%SERVLET_JAR%" (
  echo ERROR: Tomcat Servlet API not found at "%SERVLET_JAR%".
  exit /b 1
)
if not exist "%JAR_EXE%" (
  echo ERROR: Java archive tool not found at "%JAR_EXE%".
  exit /b 1
)
if not exist "%WEBAPP_SOURCE%\WEB-INF\web.xml" (
  echo ERROR: PetCare web application source not found at "%WEBAPP_SOURCE%".
  exit /b 1
)
if not exist "%JAVA_SOURCE%" (
  echo ERROR: PetCare Java source folder not found at "%JAVA_SOURCE%".
  exit /b 1
)

for /R "%JAVA_SOURCE%" %%F in (*.java) do (
  if exist "%%~fF" (
    set "SOURCE_FILE=%%~fF"
    set "SOURCE_FILE=!SOURCE_FILE:\=/!"
    echo "!SOURCE_FILE!">>"%SOURCE_LIST%"
    set /a SOURCE_COUNT+=1
  )
)

if "%SOURCE_COUNT%"=="0" (
  echo ERROR: No Java source files were found under "%JAVA_SOURCE%".
  if exist "%SOURCE_LIST%" del "%SOURCE_LIST%"
  exit /b 1
)

if not exist "%CLASSES_DIR%" mkdir "%CLASSES_DIR%"
echo Compiling %SOURCE_COUNT% PetCare Java source files with Java 21...
"%JAVA_HOME%\bin\javac.exe" --release 21 -encoding UTF-8 -cp "%SERVLET_JAR%" -d "%CLASSES_DIR%" @"%SOURCE_LIST%"
set "BUILD_RESULT=%ERRORLEVEL%"
del "%SOURCE_LIST%" >nul 2>&1
if not "%BUILD_RESULT%"=="0" (
  echo ERROR: PetCare servlet compilation failed with exit code %BUILD_RESULT%.
  exit /b %BUILD_RESULT%
)

if not exist "%PROJECT_HOME%target" mkdir "%PROJECT_HOME%target"
robocopy "%WEBAPP_SOURCE%" "%BUILD_APP_HOME%" /MIR /COPY:DAT /R:2 /W:1 /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 (
  echo ERROR: Failed to refresh the PetCare build output at "%BUILD_APP_HOME%".
  exit /b 1
)

if not exist "%BUILD_APP_HOME%\WEB-INF\classes\com\petcare\servlet" (
  mkdir "%BUILD_APP_HOME%\WEB-INF\classes\com\petcare\servlet"
)
robocopy "%CLASSES_DIR%\com\petcare\servlet" "%BUILD_APP_HOME%\WEB-INF\classes\com\petcare\servlet" *.class /E /IS /IT /COPY:DAT /R:2 /W:1 /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 (
  echo ERROR: Failed to copy compiled PetCare servlets into "%BUILD_APP_HOME%".
  exit /b 1
)

if exist "%WAR_FILE%" del "%WAR_FILE%"
"%JAR_EXE%" --create --file "%WAR_FILE%" -C "%BUILD_APP_HOME%" .
if errorlevel 1 (
  echo ERROR: Failed to package the current PetCare WAR at "%WAR_FILE%".
  exit /b 1
)

if not exist "%APP_HOME%" mkdir "%APP_HOME%"
robocopy "%WEBAPP_SOURCE%" "%APP_HOME%" /E /IS /IT /COPY:DAT /R:2 /W:1 /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 (
  echo ERROR: Failed to deploy PetCare web resources to "%APP_HOME%".
  exit /b 1
)

if not exist "%APP_HOME%\WEB-INF\classes\com\petcare\servlet" (
  mkdir "%APP_HOME%\WEB-INF\classes\com\petcare\servlet"
)
robocopy "%CLASSES_DIR%\com\petcare\servlet" "%APP_HOME%\WEB-INF\classes\com\petcare\servlet" *.class /E /IS /IT /COPY:DAT /R:2 /W:1 /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 (
  echo ERROR: Failed to deploy compiled PetCare servlets to "%APP_HOME%\WEB-INF\classes".
  exit /b 1
)

echo PetCare compiled to "%BUILD_APP_HOME%", packaged as "%WAR_FILE%", and deployed to "%APP_HOME%".
exit /b 0