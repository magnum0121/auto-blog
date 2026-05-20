# quality-check.ps1 — Check article quality via Ollama, pass/fail
# Usage: pwsh -File scripts/quality-check.ps1

$ErrorActionPreference = "Stop"
$BlogRoot = Split-Path $PSScriptRoot -Parent
$PostsDir = Join-Path $BlogRoot "content\posts"
$LogFile = Join-Path $BlogRoot "logs\quality-$(Get-Date -Format 'yyyyMMdd-HHmmss').log"

function Write-Log {
    param([string]$Message)
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Write-Host "[$ts] $Message"
    Add-Content -Path $LogFile -Value "[$ts] $Message"
}

function Get-LatestPost {
    $posts = Get-ChildItem -Path $PostsDir -Filter "*.md" | Sort-Object LastWriteTime -Descending
    if ($posts.Count -eq 0) {
        Write-Log "ERROR: No posts found"
        return $null
    }
    return $posts[0]
}

function Check-Quality {
    param([string]$Content)

    # Truncate to avoid exceeding context limit (take first 5000 chars)
    if ($Content.Length -gt 5000) {
        $Content = $Content.Substring(0, 5000)
    }

    $prompt = @"
You are a Japanese editor reviewing a technical blog article. Evaluate and respond with ONLY a JSON object.

Criteria:
1. "natural_japanese": true/false — Is the Japanese natural and readable?
2. "has_structure": true/false — Does it have proper headings (##, ###)?
3. "has_value": true/false — Does it provide practical value?
4. "min_length": true/false — Is it at least 1500 Japanese characters?
5. "no_ai_disclaimer": true/false — Does NOT mention being AI-generated?
6. "overall_score": number 1-10 — Overall quality score

Article excerpt:
$Content

Respond with ONLY valid JSON. No markdown, no explanation.
"@

    $body = @{
        model = "qwen3.5:9b"
        prompt = $prompt
        stream = $false
    } | ConvertTo-Json -Depth 5

    Write-Log "Calling Ollama for quality evaluation..."
    try {
        $response = Invoke-RestMethod -Uri "http://localhost:11434/api/generate" -Method Post -ContentType "application/json" -Body $body -TimeoutSec 300
        return $response.response
    } catch {
        Write-Log "ERROR: Quality check API call failed: $_"
        return $null
    }
}

# Main execution
Write-Log "=== Quality Check Started ==="

$post = Get-LatestPost
if (-not $post) { exit 1 }

Write-Log "Checking: $($post.Name)"
$content = [System.IO.File]::ReadAllText($post.FullName, [System.Text.Encoding]::UTF8)

$result = Check-Quality -Content $content

if ($result) {
    Write-Log "Quality result: $result"
    # Try to parse JSON
    try {
        $json = $result | ConvertFrom-Json
        $pass = $json.natural_japanese -and $json.has_structure -and $json.has_value -and $json.min_length -and $json.no_ai_disclaimer
        Write-Log "Score: $($json.overall_score)/10"
        if ($pass) {
            Write-Log "PASS: Article meets quality criteria"
        } else {
            Write-Log "FLAG: Article needs improvement"
        }
    } catch {
        Write-Log "WARNING: Could not parse JSON response"
    }
} else {
    Write-Log "WARNING: Quality check skipped (API error)"
}

Write-Log "=== Quality Check Complete ==="
