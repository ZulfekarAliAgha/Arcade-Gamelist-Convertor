# ===================================================================
#                   _____ _____ __    _____ __    __
#                  |__   |  |  |  |  |  _  |  |  |  |
#                  |   __|  |  |  |__|     |  |__|  |
#                  |_____|_____|_____|__|__|_____|__|
#
# PROJECT: Arcade Gamelist Convertor
# VERSION: v0.79 by Zulali 12/12/2026
# ===================================================================

# Converts all JSON files beside this script into matching XML files in the same folder.
# Compatible with Windows PowerShell 5.1.

$ErrorActionPreference = 'Stop'

function Get-RebelCleanText {
    param([AllowNull()][string]$Text)

    if ($null -eq $Text) { return '' }

    # Decode any source entities before XmlWriter performs XML escaping.
    $decoded = [System.Net.WebUtility]::HtmlDecode($Text)
    $trimChars = [char[]]@(9, 10, 13, 32, 96)

    return $decoded.Trim().TrimEnd($trimChars)
}

function New-RebelXmlSettings {
    $settings = New-Object System.Xml.XmlWriterSettings
    $settings.Encoding = [System.Text.UTF8Encoding]::new($false)
    $settings.Indent = $true
    $settings.IndentChars = '  '
    $settings.NewLineChars = "`r`n"
    $settings.CloseOutput = $true
    return $settings
}

function Complete-RebelOutput {
    param(
        [string]$TemporaryPath,
        [string]$OutputPath
    )

    if ([System.IO.File]::Exists($OutputPath)) {
        [System.IO.File]::Replace($TemporaryPath, $OutputPath, $null)
    }
    else {
        [System.IO.File]::Move($TemporaryPath, $OutputPath)
    }
}

function Write-RebelResult {
    param(
        [string]$Type,
        [string]$InputName,
        [string]$OutputName,
        [int]$Count,
        [string]$Status
    )

    if (-not [string]::IsNullOrWhiteSpace($env:REBEL_RESULT_FILE)) {
        $line = "$Type|$InputName|$OutputName|$Count|$Status`r`n"
        $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::AppendAllText($env:REBEL_RESULT_FILE, $line, $utf8NoBom)
    }
}

$files = @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.json' -File | Sort-Object Name)

if ($files.Count -eq 0) {
    if ([string]::IsNullOrWhiteSpace($env:REBEL_RESULT_FILE)) {
        Write-Host 'No JSON files found.'
    }
    exit 0
}

$settings = New-RebelXmlSettings
$failedFiles = 0

foreach ($file in $files) {
    $jsonPath = $file.FullName
    $xmlName = $file.BaseName + 'json.xml'
    $xmlPath = Join-Path -Path $PSScriptRoot -ChildPath $xmlName
    $tempPath = $xmlPath + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'

    $writer = $null
    $count = 0

    try {
        $rawText = [System.IO.File]::ReadAllText($jsonPath, [System.Text.Encoding]::UTF8)
        $jsonObject = ConvertFrom-Json -InputObject $rawText -ErrorAction Stop

        # Accept either a top-level JSON array or the original { "machines": [...] } format.
        if ($jsonObject -is [System.Array]) {
            $machines = $jsonObject
        }
        elseif ($null -ne $jsonObject -and $null -ne $jsonObject.machines) {
            $machines = @($jsonObject.machines)
        }
        else {
            throw 'The JSON must contain a top-level machines array or be a top-level array.'
        }

        $writer = [System.Xml.XmlWriter]::Create($tempPath, $settings)
        $writer.WriteStartDocument()
        $writer.WriteStartElement('mame')

        foreach ($machine in $machines) {
            if ($null -eq $machine) { continue }

            $romName = [string]$machine.name
            $description = Get-RebelCleanText ([string]$machine.description)

            $romName = $romName.Trim()

            if ([string]::IsNullOrWhiteSpace($romName) -or
                [string]::IsNullOrWhiteSpace($description)) {
                continue
            }

            $writer.WriteStartElement('game')
            $writer.WriteAttributeString('name', $romName)
            $writer.WriteElementString('description', $description)
            $writer.WriteEndElement()
            $count++
        }

        if ($count -eq 0) {
            throw 'No valid game entries were found in the JSON file.'
        }

        $writer.WriteEndElement()
        $writer.WriteEndDocument()
        $writer.Flush()
        $writer.Dispose()
        $writer = $null

        Complete-RebelOutput -TemporaryPath $tempPath -OutputPath $xmlPath

        Write-RebelResult -Type 'JSON' -InputName $file.Name -OutputName $xmlName -Count $count -Status 'SUCCESS'

        if ([string]::IsNullOrWhiteSpace($env:REBEL_RESULT_FILE)) {
            Write-Host "Created: $xmlPath" -ForegroundColor Green
            Write-Host "Game entries: $count" -ForegroundColor Green
        }
    }
    catch {
        $failedFiles++

        if ($null -ne $writer) {
            try { $writer.Dispose() } catch {}
            $writer = $null
        }
        if ([System.IO.File]::Exists($tempPath)) {
            Remove-Item -LiteralPath $tempPath -Force -ErrorAction SilentlyContinue
        }

        Write-RebelResult -Type 'JSON' -InputName $file.Name -OutputName $xmlName -Count 0 -Status 'FAILED'

        if ([string]::IsNullOrWhiteSpace($env:REBEL_RESULT_FILE)) {
            Write-Error "FAILED: $($file.Name) - $($_.Exception.Message)"
        }
    }
    finally {
        if ($null -ne $writer) {
            try { $writer.Dispose() } catch {}
        }
        if ([System.IO.File]::Exists($tempPath)) {
            Remove-Item -LiteralPath $tempPath -Force -ErrorAction SilentlyContinue
        }
    }
}

if ($failedFiles -gt 0) { exit 1 } else { exit 0 }
