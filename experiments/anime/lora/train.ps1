[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)]
    [string]$DatasetDir,

    [Parameter(Mandatory, Position = 1)]
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_-]*$')]
    [string]$OutputName,

    [Parameter(Position = 2)]
    [ValidateRange(1, 2147483647)]
    [int]$Steps = 1000,

    # training config next to this script (2026-11-27: added for the learning-rate comparison)
    [string]$TrainConfig = 'anima-lora.toml'
)

$ErrorActionPreference = 'Stop'
$trainer = Join-Path $PSScriptRoot 'sd-scripts'
$python = Join-Path $trainer '.venv/Scripts/python.exe'
if (-not (Test-Path -LiteralPath $python -PathType Leaf)) {
    throw "Training interpreter is missing: $python"
}

$dataset = Get-Item -LiteralPath $DatasetDir -ErrorAction SilentlyContinue
if (-not $dataset -and -not [IO.Path]::IsPathRooted($DatasetDir)) {
    $dataset = Get-Item -LiteralPath (Join-Path "$PSScriptRoot/dataset" $DatasetDir) -ErrorAction SilentlyContinue
}
if (-not ($dataset -is [IO.DirectoryInfo])) {
    throw "Dataset directory was not found: $DatasetDir"
}
$images = @(Get-ChildItem -LiteralPath $dataset.FullName -File -Filter '*.png')
if ($images.Count -eq 0) {
    throw "Dataset contains no PNG images: $($dataset.FullName)"
}
foreach ($image in $images) {
    $caption = [IO.Path]::ChangeExtension($image.FullName, '.txt')
    if (-not (Test-Path -LiteralPath $caption -PathType Leaf)) {
        throw "Caption is missing: $caption"
    }
}

$models = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../../tools/image/base/models'))
$dit = Join-Path $models 'diffusion_models/anima-base-v1.0.safetensors'
$qwen = Join-Path $models 'text_encoders/qwen_3_06b_base.safetensors'
$vae = Join-Path $models 'vae/qwen_image_vae.safetensors'
foreach ($model in @($dit, $qwen, $vae)) {
    if (-not (Test-Path -LiteralPath $model -PathType Leaf)) {
        throw "Model file is missing: $model"
    }
}

$outputDir = Join-Path $PSScriptRoot "output/$OutputName"
$outputFile = Join-Path $outputDir "$OutputName.safetensors"
if (Test-Path -LiteralPath $outputFile) {
    throw "Output already exists: $outputFile"
}
$scratch = Join-Path $PSScriptRoot '.tmp'
New-Item -ItemType Directory -Force -Path $scratch | Out-Null
$datasetConfig = Join-Path $scratch ("dataset-" + [guid]::NewGuid().ToString('N') + '.toml')
$imageDir = ConvertTo-Json -InputObject $dataset.FullName.Replace('\', '/') -Compress
$config = @"
[general]
caption_extension = ".txt"
shuffle_caption = false

[[datasets]]
resolution = [1024, 1024]
batch_size = 1
enable_bucket = true
min_bucket_reso = 512
max_bucket_reso = 1536
bucket_reso_steps = 64

  [[datasets.subsets]]
  image_dir = $imageDir
  num_repeats = 1
"@

$environment = @{
    TEMP = $scratch
    TMP = $scratch
    HF_HOME = (Join-Path $scratch 'huggingface')
    HF_HUB_OFFLINE = '1'
    HF_HUB_DISABLE_TELEMETRY = '1'
    PYTHONNOUSERSITE = '1'
    PYTHONUTF8 = '1'
}
$original = @{}
Push-Location -LiteralPath $trainer
try {
    [IO.File]::WriteAllText($datasetConfig, $config, [Text.UTF8Encoding]::new($false))
    foreach ($name in $environment.Keys) {
        $original[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
        [Environment]::SetEnvironmentVariable($name, $environment[$name], 'Process')
    }
    & $python (Join-Path $trainer 'anima_train_network.py') `
        --config_file (Join-Path $PSScriptRoot $TrainConfig) `
        --dataset_config $datasetConfig `
        --pretrained_model_name_or_path $dit --qwen3 $qwen --vae $vae `
        --output_dir $outputDir --output_name $OutputName --max_train_steps $Steps
    if ($LASTEXITCODE -ne 0) {
        throw "Anima trainer exited with code $LASTEXITCODE."
    }
    if (-not (Test-Path -LiteralPath $outputFile -PathType Leaf)) {
        throw "Trainer did not produce the expected file: $outputFile"
    }
    Write-Host "Saved $outputFile"
} finally {
    Pop-Location
    foreach ($name in $original.Keys) {
        [Environment]::SetEnvironmentVariable($name, $original[$name], 'Process')
    }
    if (Test-Path -LiteralPath $datasetConfig) {
        Remove-Item -LiteralPath $datasetConfig
    }
}
