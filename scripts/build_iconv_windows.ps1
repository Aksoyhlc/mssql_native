param(
  [ValidateSet('x64','arm64')] [string]$Architecture = 'x64',
  [string]$Generator = ''
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Commit = '70a279dcfe6318bbe63e019e33b3230b55c19762'
$Source = Join-Path $Root '.sources\win-iconv'
$Build = Join-Path $Root ".native-build\win-iconv-$Architecture"
$Name = if ($Architecture -eq 'arm64') { 'win-iconv-arm64' } else { 'win-iconv' }
$Destination = Join-Path $Root "native\vendor\$Name"

if (-not (Test-Path (Join-Path $Source '.git'))) {
  & git clone --quiet https://github.com/win-iconv/win-iconv $Source
  if ($LASTEXITCODE -ne 0) { throw 'Could not clone win-iconv.' }
}
& git -C $Source checkout --quiet --detach $Commit
if ($LASTEXITCODE -ne 0) { throw "win-iconv commit $Commit is not available." }

$CmakeArgs = @(
  '-S', $Source,
  '-B', $Build,
  '-DCMAKE_BUILD_TYPE=Release',
  '-DCMAKE_POLICY_VERSION_MINIMUM=3.5',
  '-DCMAKE_POLICY_DEFAULT_CMP0091=NEW',
  '-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded',
  "-DCMAKE_C_FLAGS_RELEASE=/O2 /Ob2 /DNDEBUG /Brepro /pathmap:$Root=.",
  '-DWIN_ICONV_BUILD_STATIC=ON',
  '-DWIN_ICONV_BUILD_SHARED=OFF',
  '-DWIN_ICONV_BUILD_EXECUTABLE=OFF',
  '-DWIN_ICONV_BUILD_TEST=OFF'
)
if ($Generator) { $CmakeArgs += @('-G', $Generator) }
if ($Generator -ne 'Ninja') {
  $CmakeArgs += @('-A', $(if ($Architecture -eq 'arm64') { 'ARM64' } else { 'x64' }))
}
& cmake @CmakeArgs
if ($LASTEXITCODE -ne 0) { throw "win-iconv configure failed with exit code $LASTEXITCODE" }
& cmake --build $Build --config Release --parallel
if ($LASTEXITCODE -ne 0) { throw "win-iconv build failed with exit code $LASTEXITCODE" }

$Library = Get-ChildItem $Build -Recurse -Filter 'libiconv.lib' | Select-Object -First 1
if (-not $Library) { throw 'libiconv.lib was not built.' }
New-Item -ItemType Directory -Force -Path (Join-Path $Destination 'include'), (Join-Path $Destination 'lib') | Out-Null
Copy-Item (Join-Path $Source 'iconv.h') (Join-Path $Destination 'include\iconv.h') -Force
Copy-Item $Library.FullName (Join-Path $Destination 'lib\iconv.lib') -Force
Write-Host "win-iconv staged for Windows $Architecture at $Destination" -ForegroundColor Green
