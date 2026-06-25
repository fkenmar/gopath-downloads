# GoPath Diagnostics - one-line setup & run FROM SOURCE on Windows.
# A Python script is not a downloaded executable, so Microsoft Defender SmartScreen never gets
# involved (no "isn't commonly downloaded", no "Run anyway"). It also runs the CURRENT source.
#
# On the remote desktop, open PowerShell and run:
#   irm https://raw.githubusercontent.com/fkenmar/gopath-downloads/main/setup.ps1 | iex
$ErrorActionPreference = 'Stop'
$Root = Join-Path $HOME 'gopath-ocr'

function Need($name, $wingetId, $hint) {
  if (Get-Command $name -ErrorAction SilentlyContinue) { return }
  if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "$name is missing and 'winget' isn't available. Install $name manually ($hint), then re-run."
  }
  Write-Host "Installing $name ..."
  winget install -e --id $wingetId --accept-source-agreements --accept-package-agreements --silent
  # refresh PATH for the current session so the just-installed tool is found
  $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' +
              [Environment]::GetEnvironmentVariable('Path','User')
  if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
    throw "$name still not on PATH. Open a NEW PowerShell window and re-run this line (or install $hint)."
  }
}

Need git    'Git.Git'            'https://git-scm.com'
Need python 'Python.Python.3.11' 'the Microsoft Store -> Python 3.11'
$py = if (Get-Command py -ErrorAction SilentlyContinue) { 'py' } else { 'python' }

# Source (private repo -> Git will prompt you to sign in to GitHub the first time)
if (Test-Path (Join-Path $Root '.git')) {
  Write-Host 'Updating existing checkout ...'
  git -C $Root pull --ff-only
} else {
  Write-Host 'Cloning source (sign in to GitHub when prompted) ...'
  git clone https://github.com/fkenmar/gopath-ocr.git $Root
}
Set-Location $Root

# venv + the minimal app dependencies (no heavy NLP; matches what the packaged app ships)
$vpy = Join-Path $Root '.venv\Scripts\python.exe'
if (-not (Test-Path $vpy)) { & $py -m venv .venv }
& $vpy -m pip install --upgrade pip
& $vpy -m pip install rapidfuzz openpyxl cryptography pyyaml pillow keyring customtkinter `
                      PyMuPDF pdfplumber python-docx pytesseract

# A test HMAC secret (reuse the same value for stable pseudo-IDs across runs)
if (-not $env:DIGITCELLS_HMAC_SECRET) { $env:DIGITCELLS_HMAC_SECRET = 'gopath-test-secret' }

Write-Host ''
Write-Host 'Setup complete. Launching GoPath Diagnostics (close the window to stop) ...'
Write-Host 'Headless instead?  .venv\Scripts\python.exe run.py --inbox data\samples --out outputs\'
& $vpy gui.py
