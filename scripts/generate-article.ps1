# generate-article.ps1 — Generate a tech article from a topic using Ollama
# Usage: pwsh -File scripts/generate-article.ps1

$ErrorActionPreference = "Stop"
$BlogRoot = Split-Path $PSScriptRoot -Parent
$TopicsFile = Join-Path $BlogRoot "data\topics.json"
$PostsDir = Join-Path $BlogRoot "content\posts"
$LogFile = Join-Path $BlogRoot "logs\generate-$(Get-Date -Format 'yyyyMMdd-HHmmss').log"

function Write-Log {
    param([string]$Message)
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Write-Host "[$ts] $Message"
    Add-Content -Path $LogFile -Value "[$ts] $Message"
}

function Select-RandomTopic {
    $topics = Get-Content $TopicsFile -Encoding UTF8 | ConvertFrom-Json
    if ($topics.topics.Count -eq 0) {
        Write-Log "ERROR: No topics available"
        exit 1
    }
    $randomIndex = Get-Random -Minimum 0 -Maximum $topics.topics.Count
    return $topics.topics[$randomIndex]
}

function GenerateArticle {
    param([string]$TopicTitle, [string]$TopicLink)

    $prompt = @"
You are a professional technical writer. Write a Japanese blog article about the following topic.

Topic: $TopicTitle
Reference URL: $TopicLink

Requirements:
- Write in natural, professional Japanese
- 2000-3000 characters
- Include: introduction, main content (with code examples if applicable), conclusion
- Use Markdown format with proper headings (## for main sections, ### for subsections)
- Add at least one code block if the topic is about a tool/library
- Add practical value (installation commands, configuration examples, comparison tables)
- Do NOT mention that this is AI-generated

Output ONLY the Markdown content. Do NOT wrap in code fences or add meta-commentary.
"@

    $body = @{
        model = "qwen3.5:9b"
        prompt = $prompt
        stream = $false
    } | ConvertTo-Json -Depth 5

    Write-Log "Calling Ollama API for topic: $TopicTitle"
    try {
        $response = Invoke-RestMethod -Uri "http://localhost:11434/api/generate" -Method Post -ContentType "application/json" -Body $body -TimeoutSec 300
        return $response.response
    } catch {
        Write-Log "ERROR: Ollama API call failed: $_"
        return $null
    }
}

function SaveArticle {
    param([string]$Content, [string]$TopicTitle)

    $slug = $TopicTitle.ToLower() -replace '[^\w\s-]', '' -replace '\s+', '-' -replace '-+', '-'
    $datePrefix = Get-Date -Format "yyyy-MM-dd"
    $fileName = "$datePrefix-$slug.md"
    $filePath = Join-Path $PostsDir $fileName

    $frontmatter = @"
---
title: "$TopicTitle"
date: $(Get-Date -Format "yyyy-MM-dd'T'HH:mm:ss+09:00")
draft: false
categories: ["tech"]
tags: ["AI", "OSS", "automation"]
---

"@

    $fullContent = $frontmatter + $Content
    [System.IO.File]::WriteAllText($filePath, $fullContent, [System.Text.Encoding]::UTF8)
    Write-Log "Saved article to: $filePath"
    return $filePath
}

# Main execution
Write-Log "=== Article Generation Started ==="

$topic = Select-RandomTopic
Write-Log "Selected topic: $($topic.title)"

$article = GenerateArticle -TopicTitle $topic.title -TopicLink $topic.link

if (-not $article) {
    Write-Log "ERROR: Article generation failed. Exiting."
    exit 1
}

$savedPath = SaveArticle -Content $article -TopicTitle $topic.title
Write-Log "=== Article Generation Complete ==="
Write-Log "Article saved to: $savedPath"
