param(
    [string]$QtPath,
    [ValidateSet('Debug', 'Release')][string]$Configuration = 'Release',
    [switch]$Deploy
)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
if (-not $QtPath) { $QtPath = Join-Path $repoRoot 'build/qt-sdk/6.8.3/msvc2022_64' }
$QtPath = (Resolve-Path -LiteralPath $QtPath).Path
$buildPath = Join-Path $repoRoot 'build/qt-client'
& cmake -S $PSScriptRoot -B $buildPath -G 'Visual Studio 17 2022' -A x64 "-DCMAKE_PREFIX_PATH=$QtPath" -DBUILD_TESTING=ON
if ($LASTEXITCODE -ne 0) { throw 'Qt 客户端配置失败' }
& cmake --build $buildPath --config $Configuration --parallel 4
if ($LASTEXITCODE -ne 0) { throw 'Qt 客户端构建失败' }

# 只修改当前进程的 DLL 搜索路径，退出时恢复。
$originalPath = $env:PATH
try {
    $env:PATH = (Join-Path $QtPath 'bin') + ';' + $env:PATH
    & ctest --test-dir $buildPath -C $Configuration --output-on-failure
    if ($LASTEXITCODE -ne 0) { throw 'Qt 客户端测试失败；详情见 build/qt-client/Testing/Temporary/LastTest.log 和 ui-test-results.txt' }
    if ($Deploy) {
        $deployPath = Join-Path $repoRoot 'build/qt-client-portable'
        New-Item -ItemType Directory -Path $deployPath -Force | Out-Null
        Copy-Item -LiteralPath (Join-Path $buildPath "$Configuration/YGOProQuick.exe") -Destination $deployPath
        & (Join-Path $QtPath 'bin/windeployqt.exe') "--$($Configuration.ToLowerInvariant())" --no-translations --verbose 0 --qmldir (Join-Path $PSScriptRoot 'qml') --dir $deployPath (Join-Path $deployPath 'YGOProQuick.exe')
        if ($LASTEXITCODE -ne 0) { throw 'Qt 运行库部署失败' }
        $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
        $visualStudioPath = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
        $redistRoot = Join-Path $visualStudioPath 'VC/Redist/MSVC'
        $redistVersion = Get-ChildItem -LiteralPath $redistRoot -Directory |
            Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
            Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
        if (-not $redistVersion) { throw '找不到 MSVC 运行库，不能生成独立运行目录' }
        $crtPath = Join-Path $redistVersion.FullName 'x64/Microsoft.VC143.CRT'
        Get-ChildItem -LiteralPath $crtPath -Filter '*.dll' | Copy-Item -Destination $deployPath
        Write-Output "可运行程序：$deployPath/YGOProQuick.exe"
    }
} finally {
    $env:PATH = $originalPath
}
