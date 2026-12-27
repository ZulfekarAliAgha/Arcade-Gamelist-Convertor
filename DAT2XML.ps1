# ===================================================================
#                   _____ _____ __    _____ __    __
#                  |__   |  |  |  |  |  _  |  |  |  |
#                  |   __|  |  |  |__|     |  |__|  |
#                  |_____|_____|_____|__|__|_____|__|
#
# PROJECT: Arcade Gamelist Convertor
# VERSION: v0.79 by Zulali 12/12/2026
# ===================================================================

# Converts all DAT files beside this script into matching XML files in the same folder.
# Compatible with Windows PowerShell 5.1.
#
# Supports two DAT formats:
#
# 1. Logiqx DAT format:
#    XML-based format commonly used by ClrMamePro, RomVault
#    and other ROM management utilities.
#
# 2. ClrMamePro DAT format:
#    Plain-text format using game(), name, description and
#    nested rom() entries.
#
# Both formats are automatically detected and converted
# into the same MAME XML structure.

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

function Get-RebelDatEntries {
    param([string]$RawText)

    $firstContent = $RawText.TrimStart([char[]]@([char]0xFEFF, 32, 9, 10, 13))

    if ([string]::IsNullOrWhiteSpace($firstContent)) {
        throw 'The DAT file is empty.'
    }

    if ($firstContent.StartsWith('<')) {
        # Logiqx DAT format:
        # Load the XML document and extract game names and descriptions.

        $xmlSettings = New-Object System.Xml.XmlReaderSettings
        $xmlSettings.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
        $xmlSettings.XmlResolver = $null

        $stringReader = New-Object System.IO.StringReader($RawText)

        try {
            $xmlReader = [System.Xml.XmlReader]::Create($stringReader, $xmlSettings)

            try {
                $dat = New-Object System.Xml.XmlDocument
                $dat.XmlResolver = $null
                $dat.Load($xmlReader)
            }
            finally {
                $xmlReader.Close()
            }
        }
        finally {
            $stringReader.Dispose()
        }

        $machines = $dat.SelectNodes("//*[local-name()='game' or local-name()='machine']")

        foreach ($machine in $machines) {
            $romName = [string]$machine.GetAttribute('name')
            $descriptionNode = $machine.SelectSingleNode("./*[local-name()='description']")

            if ($null -eq $descriptionNode) { continue }

            $realName = [string]$descriptionNode.InnerText

            if ([string]::IsNullOrWhiteSpace($romName) -or
                [string]::IsNullOrWhiteSpace($realName)) {
                continue
            }

            [PSCustomObject]@{
                Name = $romName.Trim()
                Description = (Get-RebelCleanText $realName)
            }
        }
    }
    else {
        # ClrMamePro DAT format:
        # Parse the plain-text game() blocks, extracting the name
        # and description fields while ignoring nested ROM data.

        $tokens = [regex]::Matches(
            $RawText,
            '"(?:\\.|[^"\\])*"|[()]|[^\s()]+'
        )

        $i = 0

        while ($i -lt $tokens.Count) {
            if ($tokens[$i].Value -notmatch '^(?i:game|machine)$' -or
                ($i + 1) -ge $tokens.Count -or
                $tokens[$i + 1].Value -ne '(') {
                $i++
                continue
            }

            $i += 2
            $depth = 1
            $romName = ''
            $realName = ''

            while ($i -lt $tokens.Count -and $depth -gt 0) {
                $token = $tokens[$i].Value

                if ($token -eq '(') {
                    $depth++
                    $i++
                    continue
                }

                if ($token -eq ')') {
                    $depth--
                    $i++
                    continue
                }

                if ($depth -eq 1 -and
                    $token -match '^(?i:name|description)$' -and
                    ($i + 1) -lt $tokens.Count) {

                    $field = $token.ToLowerInvariant()
                    $value = $tokens[$i + 1].Value

                    if ($value.StartsWith('"') -and $value.EndsWith('"')) {
                        $value = $value.Substring(1, $value.Length - 2)
                        $value = $value -replace '\\(["\\])', '$1'
                    }

                    if ($field -eq 'name') {
                        $romName = $value
                    }
                    elseif ($field -eq 'description') {
                        $realName = $value
                    }

                    $i += 2
                    continue
                }

                $i++
            }

            if ($depth -ne 0) {
                throw 'A game() or machine() block has unclosed parentheses.'
            }

            if (-not [string]::IsNullOrWhiteSpace($romName) -and
                -not [string]::IsNullOrWhiteSpace($realName)) {

                [PSCustomObject]@{
                    Name = $romName.Trim()
                    Description = (Get-RebelCleanText $realName)
                }
            }
        }
    }
}

$files = @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.dat' -File | Sort-Object Name)

if ($files.Count -eq 0) {
    if ([string]::IsNullOrWhiteSpace($env:REBEL_RESULT_FILE)) {
        Write-Host 'No DAT files found.'
    }
    exit 0
}

$settings = New-RebelXmlSettings
$failedFiles = 0

foreach ($file in $files) {
    $datPath = $file.FullName
    $xmlName = $file.BaseName + 'dat.xml'
    $xmlPath = Join-Path -Path $PSScriptRoot -ChildPath $xmlName
    $tempPath = $xmlPath + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'

    $writer = $null
    $count = 0

    try {
        # Read the input file and detect its DAT format.
        $rawText = [System.IO.File]::ReadAllText($datPath, [System.Text.Encoding]::UTF8)
        $entries = @(Get-RebelDatEntries -RawText $rawText)

        $writer = [System.Xml.XmlWriter]::Create($tempPath, $settings)
        $writer.WriteStartDocument()
        $writer.WriteStartElement('mame')

        foreach ($entry in $entries) {
            if ([string]::IsNullOrWhiteSpace($entry.Name) -or
                [string]::IsNullOrWhiteSpace($entry.Description)) {
                continue
            }

            $writer.WriteStartElement('game')
            $writer.WriteAttributeString('name', $entry.Name)
            $writer.WriteElementString('description', $entry.Description)
            $writer.WriteEndElement()
            $count++
        }

        if ($count -eq 0) {
            throw 'No valid game entries were found in the DAT file.'
        }

        $writer.WriteEndElement()
        $writer.WriteEndDocument()
        $writer.Flush()
        $writer.Dispose()
        $writer = $null

        Complete-RebelOutput -TemporaryPath $tempPath -OutputPath $xmlPath

        Write-RebelResult -Type 'DAT' -InputName $file.Name -OutputName $xmlName -Count $count -Status 'SUCCESS'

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

        Write-RebelResult -Type 'DAT' -InputName $file.Name -OutputName $xmlName -Count 0 -Status 'FAILED'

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
