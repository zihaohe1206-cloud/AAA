# Dot-source from PowerShell before invoking the project-local HyperFrames CLI.
$trialRoot = $PSScriptRoot
$env:HYPERFRAMES_CONFIG_DIR = Join-Path $trialRoot '.hf-config'
$env:HYPERFRAMES_CACHE_DIR = Join-Path $trialRoot '.hf-cache'
$env:HYPERFRAMES_NO_TELEMETRY = '1'
$env:HYPERFRAMES_NO_UPDATE_CHECK = '1'
$env:HYPERFRAMES_NO_AUTO_INSTALL = '1'
$env:HYPERFRAMES_NO_OPTIONAL_INSTALL = '1'
$env:HYPERFRAMES_NO_CAPTURE_DOTENV = '1'
$env:HYPERFRAMES_NO_PREVIEW_DISCOVERY = '1'
$env:PRODUCER_PUPPETEER_LAUNCH_TIMEOUT_MS = '10000'
$env:TEMP = Join-Path $trialRoot '.tmp'
$env:TMP = $env:TEMP
$env:npm_config_cache = Join-Path $trialRoot '.npm-cache'
$env:npm_config_update_notifier = 'false'
$codecDir = Join-Path $trialRoot 'tools/ffmpeg-9.1-essentials_build/bin'
$env:HYPERFRAMES_FFMPEG_PATH = Join-Path $codecDir 'ffmpeg.exe'
$env:HYPERFRAMES_FFPROBE_PATH = Join-Path $codecDir 'ffprobe.exe'
New-Item -ItemType Directory -Force $env:TEMP | Out-Null
