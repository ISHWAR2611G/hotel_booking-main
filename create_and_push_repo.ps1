<#
create_and_push_repo.ps1

Helper PowerShell script to initialize git, prevent committing local credentials, create a GitHub repo using the GitHub CLI (`gh`), and push the main branch.

Usage:
  From inside the project folder (or run the script directly):
    .\create_and_push_repo.ps1 -Visibility Public

Parameters:
  -Visibility: Public (default) or Private
  -RepoName: optional; defaults to the current folder name
#>

param(
    [ValidateSet("Public","Private")]
    [string]$Visibility = "Public",
    [string]$RepoName = ""
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $scriptDir

if ($RepoName -eq "") {
    $RepoName = Split-Path -Leaf (Get-Location)
}

Write-Host "Preparing to create repository: $RepoName (Visibility: $Visibility)"

try { gh --version > $null 2>&1 } catch { Write-Host "GitHub CLI (gh) not found. Install and run 'gh auth login' before running." -ForegroundColor Red; exit 1 }

if (-Not (Test-Path .git)) { git init; Write-Host "git repository initialized" } else { Write-Host "git repo already exists" }

# Basic .gitignore safety for Node projects
$gitignorePath = ".gitignore"
if (-Not (Test-Path $gitignorePath)) { "" | Out-File -Encoding utf8 $gitignorePath }
$ignoreLines = Get-Content $gitignorePath -ErrorAction SilentlyContinue
$toIgnore = @("node_modules/","dist/",".env")
foreach ($line in $toIgnore) { if ($ignoreLines -notcontains $line) { Add-Content -Path $gitignorePath -Value $line; Write-Host "Added $line to .gitignore" } }

foreach ($f in $toIgnore) { $check = git ls-files --error-unmatch $f 2>$null; if ($check) { git rm --cached $f 2>$null; Write-Host "Removed $f from index (still present locally)" } }

$hasCommits = git rev-parse --quiet --verify HEAD 2>$null
if ($hasCommits -eq $null) { git add --all; git commit -m "Initial commit"; Write-Host "Created initial commit" } else { git add --all; try { git commit -m "Update files" } catch { Write-Host "No changes to commit or commit failed." } }

if ($Visibility -eq "Public") { $visFlag = "--public" } else { $visFlag = "--private" }

Write-Host "Creating GitHub repository (this will push to remote)..."
$createResult = gh repo create $RepoName $visFlag --source="." --remote=origin --push --confirm 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "gh repo create failed or repo already exists. Attempting to set remote and push instead." -ForegroundColor Yellow
    $username = gh api user --jq .login
    if (-not $username) { Write-Host "Unable to determine GitHub username; make sure 'gh auth login' is done."; exit 1 }
    $remoteUrl = "https://github.com/$username/$RepoName.git"
    git remote remove origin 2>$null
    git remote add origin $remoteUrl
    git branch -M main
    git push -u origin main
    if ($LASTEXITCODE -eq 0) { Write-Host "Pushed to existing remote repo $remoteUrl" } else { Write-Host "Push failed. Check remote and authentication." }
} else {
    Write-Host "Repository created and pushed successfully."
}
