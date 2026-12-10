$ErrorActionPreference = 'Stop'

$tomcatHome = $env:CATALINA_HOME
$tomcatBase = $env:CATALINA_BASE
$javaHome = $env:JAVA_HOME
$applicationUrl = 'http://localhost:8080/PetCare/'
$startupScript = Join-Path $tomcatHome 'bin\startup.bat'
$shutdownScript = Join-Path $tomcatHome 'bin\shutdown.bat'

function Get-TomcatListeners {
    @(Get-NetTCPConnection -LocalPort 8080, 8005 -State Listen -ErrorAction SilentlyContinue)
}

function Get-TomcatProcess {
    param([int]$ProcessId)

    Get-CimInstance Win32_Process -Filter "ProcessId = $ProcessId" -ErrorAction SilentlyContinue
}

if (-not (Test-Path $startupScript)) {
    throw "Tomcat startup script does not exist: $startupScript"
}

$listeners = Get-TomcatListeners
if ($listeners.Count -gt 0) {
    $listenerProcesses = @(
        $listeners |
            Select-Object -ExpandProperty OwningProcess -Unique |
            ForEach-Object { Get-TomcatProcess -ProcessId $_ }
    )
    $foreignListeners = @(
        $listenerProcesses | Where-Object {
            -not $_.CommandLine -or
            $_.CommandLine.IndexOf($tomcatBase, [StringComparison]::OrdinalIgnoreCase) -lt 0
        }
    )

    if ($foreignListeners.Count -gt 0) {
        $details = $foreignListeners |
            ForEach-Object { "PID $($_.ProcessId): $($_.ExecutablePath)" }
        throw "Port 8080 or 8005 is occupied by a process outside the configured PetCare Tomcat. No process was stopped. $($details -join '; ')"
    }

    $shutdownListener = @(
        $listeners | Where-Object {
            $_.LocalPort -eq 8005 -and
            $listenerProcesses.ProcessId -contains $_.OwningProcess
        }
    )
    if ($shutdownListener.Count -eq 0) {
        throw 'The configured Tomcat is using port 8080 but does not own its shutdown port 8005. It was not stopped.'
    }

    Write-Host 'Stopping the existing PetCare Tomcat instance to reload compiled servlets...'
    & $shutdownScript
    if ($LASTEXITCODE -ne 0) {
        throw "Tomcat shutdown command failed with exit code $LASTEXITCODE."
    }

    $stopDeadline = [DateTime]::UtcNow.AddSeconds(30)
    do {
        Start-Sleep -Seconds 1
        $listeners = Get-TomcatListeners
    } while ($listeners.Count -gt 0 -and [DateTime]::UtcNow -lt $stopDeadline)

    if ($listeners.Count -gt 0) {
        throw 'The configured Tomcat did not release its ports after the graceful shutdown request.'
    }
}

Write-Host "Starting PetCare with Java 21 and Tomcat at $tomcatHome..."
$null = Start-Process `
    -FilePath $env:ComSpec `
    -ArgumentList @('/c', "`"$startupScript`"") `
    -WorkingDirectory (Join-Path $tomcatHome 'bin')

$readinessDeadline = [DateTime]::UtcNow.AddSeconds(60)
$ready = $false
while ([DateTime]::UtcNow -lt $readinessDeadline) {
    Start-Sleep -Seconds 2
    try {
        $homeResponse = Invoke-WebRequest $applicationUrl -TimeoutSec 5 -UseBasicParsing
        $petsResponse = Invoke-WebRequest "${applicationUrl}pets.html" -TimeoutSec 5 -UseBasicParsing
        $analysisResponse = Invoke-WebRequest "${applicationUrl}analyze.html" -TimeoutSec 5 -UseBasicParsing
        $summaryResponse = Invoke-WebRequest "${applicationUrl}SummaryServlet" -TimeoutSec 5 -UseBasicParsing
        $registrationsResponse = Invoke-WebRequest "${applicationUrl}RegisterPetServlet?format=json" -TimeoutSec 5 -UseBasicParsing
        $catalogResponse = Invoke-WebRequest "${applicationUrl}RegisterPetServlet?format=json&scope=all" -TimeoutSec 5 -UseBasicParsing
        $matchesResponse = Invoke-WebRequest "${applicationUrl}AdoptionMatchServlet?animalType=Dog" -TimeoutSec 5 -UseBasicParsing
        $registrationRecords = ConvertFrom-Json $registrationsResponse.Content
        $catalogRecords = ConvertFrom-Json $catalogResponse.Content
        $matchResults = ConvertFrom-Json $matchesResponse.Content
        $catalogHasRequiredFields = $false
        if (@($catalogRecords).Count -gt 0) {
            $catalogProperties = $catalogRecords[0].PSObject.Properties.Name
            $catalogHasRequiredFields = (
                $catalogProperties -contains 'petId' -and
                $catalogProperties -contains 'adoptionStatus'
            )
        }
        $matchesHaveExpectedShape = (
            $matchResults.PSObject.Properties.Name -contains 'matches' -and
            $matchResults.PSObject.Properties.Name -contains 'count'
        )

        if ($homeResponse.StatusCode -eq 200 -and
            $petsResponse.StatusCode -eq 200 -and
            $analysisResponse.StatusCode -eq 200 -and
            $analysisResponse.Content.Contains('Adoption Match Analysis') -and
            -not $petsResponse.Content.Contains('id="petSummary"') -and
            $petsResponse.Content.Contains('href="SummaryServlet"') -and
            $petsResponse.Content.Contains('js/script.js') -and
            $petsResponse.Content.Contains('id="ageGroupFilter"') -and
            $summaryResponse.StatusCode -eq 200 -and
            $summaryResponse.Content.Contains('Total Pets') -and
            $summaryResponse.Content.Contains('Available Pets') -and
            $summaryResponse.Content.Contains('By Animal') -and
            $summaryResponse.Content.Contains('By Gender') -and
            $summaryResponse.Content.Contains('By Status') -and
            $summaryResponse.Content.Contains('Average Age') -and
            $registrationsResponse.StatusCode -eq 200 -and
            $catalogResponse.StatusCode -eq 200 -and
            $catalogHasRequiredFields -and
            $matchesResponse.StatusCode -eq 200 -and
            $matchesHaveExpectedShape) {
            $ready = $true
            break
        }
    } catch {
        Start-Sleep -Seconds 1
    }
}

if (-not $ready) {
    $logDirectory = Join-Path $tomcatBase 'logs'
    $latestLog = Get-ChildItem $logDirectory -Filter 'catalina*.log' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    if ($latestLog) {
        Write-Host 'Recent Tomcat log entries:'
        Get-Content $latestLog.FullName -Tail 40
    }
    throw 'Tomcat started but the latest PetCare application did not pass its HTTP readiness checks.'
}

$applicationListener = Get-NetTCPConnection -LocalPort 8080 -State Listen |
    Select-Object -First 1
$tomcatProcess = Get-TomcatProcess -ProcessId $applicationListener.OwningProcess
$expectedJava = Join-Path $javaHome 'bin\java.exe'
if (-not $tomcatProcess -or
    -not [StringComparer]::OrdinalIgnoreCase.Equals(
        $tomcatProcess.ExecutablePath,
        $expectedJava
    )) {
    throw "PetCare is responding, but port 8080 is not owned by the configured Java 21 Tomcat process ($expectedJava)."
}

Write-Host "PetCare is ready at $applicationUrl"
Write-Host "Deployment: $(Join-Path $tomcatBase 'webapps\PetCare')"
Start-Process $applicationUrl
