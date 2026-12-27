# ===================================================================
#                   _____ _____ __    _____ __    __
#                  |__   |  |  |  |  |  _  |  |  |  |
#                  |   __|  |  |  |__|     |  |__|  |
#                  |_____|_____|_____|__|__|_____|__|
#
# PROJECT: Arcade Gamelist Convertor
# VERSION: v0.79 by Zulali 12/12/2026
# ===================================================================

# Converts all CSV files beside this script into matching XML files in the same folder.
# Compatible with Windows PowerShell 5.1.

$ErrorActionPreference = 'Stop'

function Get-RebelCleanText {
    param([AllowNull()][string]$Text)

    if ($null -eq $Text) { return '' }

    # Decode entities already present in source descriptions before XmlWriter
    # performs the single XML-escaping pass.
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

Add-Type -AssemblyName Microsoft.VisualBasic

$files = @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.csv' -File | Sort-Object Name)

if ($files.Count -eq 0) {
    if ([string]::IsNullOrWhiteSpace($env:REBEL_RESULT_FILE)) {
        Write-Host 'No CSV files found.'
    }
    exit 0
}

$settings = New-RebelXmlSettings
$failedFiles = 0

foreach ($file in $files) {
    $csvPath = $file.FullName
    $xmlName = $file.BaseName + 'csv.xml'
    $xmlPath = Join-Path -Path $PSScriptRoot -ChildPath $xmlName
    $tempPath = $xmlPath + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'

    $writer = $null
    $parser = $null
    $count = 0

    try {
        # TextFieldParser handles normal quoted CSV fields. Some MAME lists also
        # contain unquoted commas inside descriptions, so all fields after the
        # first (ROM short name) are rejoined into the full description.
        $parser = [Microsoft.VisualBasic.FileIO.TextFieldParser]::new(
            $csvPath,
            [System.Text.Encoding]::UTF8,
            $true
        )
        $parser.TextFieldType = [Microsoft.VisualBasic.FileIO.FieldType]::Delimited
        $parser.SetDelimiters(',')
        $parser.HasFieldsEnclosedInQuotes = $true

        $writer = [System.Xml.XmlWriter]::Create($tempPath, $settings)
        $writer.WriteStartDocument()
        $writer.WriteStartElement('mame')

        try {
            while (-not $parser.EndOfData) {
                $fields = $parser.ReadFields()
                if ($null -eq $fields -or $fields.Length -lt 2) { continue }

                $romName = [string]$fields[0]
                $realName = [string]::Join(',', $fields, 1, $fields.Length - 1)

                $romName = $romName.Trim()
                $realName = Get-RebelCleanText $realName

                if ([string]::IsNullOrWhiteSpace($romName) -or
                    [string]::IsNullOrWhiteSpace($realName)) {
                    continue
                }

                $writer.WriteStartElement('game')
                $writer.WriteAttributeString('name', $romName)
                $writer.WriteElementString('description', $realName)
                $writer.WriteEndElement()
                $count++
            }
        }
        finally {
            if ($null -ne $parser) {
                $parser.Close()
                $parser = $null
            }
        }

        if ($count -eq 0) {
            throw 'No valid game entries were found in the CSV file.'
        }

        $writer.WriteEndElement()
        $writer.WriteEndDocument()
        $writer.Flush()
        $writer.Dispose()
        $writer = $null

        Complete-RebelOutput -TemporaryPath $tempPath -OutputPath $xmlPath

        Write-RebelResult -Type 'CSV' -InputName $file.Name -OutputName $xmlName -Count $count -Status 'SUCCESS'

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
        if ($null -ne $parser) {
            try { $parser.Close() } catch {}
            $parser = $null
        }
        if ([System.IO.File]::Exists($tempPath)) {
            Remove-Item -LiteralPath $tempPath -Force -ErrorAction SilentlyContinue
        }

        Write-RebelResult -Type 'CSV' -InputName $file.Name -OutputName $xmlName -Count 0 -Status 'FAILED'

        if ([string]::IsNullOrWhiteSpace($env:REBEL_RESULT_FILE)) {
            Write-Error "FAILED: $($file.Name) - $($_.Exception.Message)"
        }
    }
    finally {
        if ($null -ne $writer) {
            try { $writer.Dispose() } catch {}
        }
        if ($null -ne $parser) {
            try { $parser.Close() } catch {}
        }
        if ([System.IO.File]::Exists($tempPath)) {
            Remove-Item -LiteralPath $tempPath -Force -ErrorAction SilentlyContinue
        }
    }
}

if ($failedFiles -gt 0) { exit 1 } else { exit 0 }
