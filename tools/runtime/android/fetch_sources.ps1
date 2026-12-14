$ErrorActionPreference = "Stop"

$runtimeDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$downloadsDir = Join-Path $runtimeDir "downloads"
$sourcesDir = Join-Path $runtimeDir "sources"

New-Item -ItemType Directory -Force -Path $downloadsDir | Out-Null
New-Item -ItemType Directory -Force -Path $sourcesDir | Out-Null

$items = @(
    @{
        Name = "busybox-1.38.0"
        Urls = @(
            "https://busybox.net/downloads/busybox-1.38.0.tar.bz2",
            "https://github.com/mirror/busybox/archive/refs/tags/1_38_0.tar.gz",
            "https://ftp.gnu.org/gnu/?C=M;O=D",
        )
        Archive = "busybox-1.38.0.tar.bz2"
        Sha256 = "34F9EA6FF8636F2C9241153B9114EEFA9E65674A45318AE1EF95BB5F31C53BB2"
        Extracted = "busybox-1.38.0"
        ArchiveType = "bz2"
    },
    @{
        Name = "termux-proot-v5.1.107.78"
        Urls = @(
            "https://github.com/termux/proot/archive/refs/tags/v5.1.107.78.tar.gz"
        )
        Archive = "termux-proot-v5.1.107.78.tar.gz"
        Sha256 = "F3377BA49DCD833370420C34C5081B4C243ECBB85B2A9881A4F4586012599AFA"
        Extracted = "proot-5.1.107.78"
        ArchiveType = "tgz"
    },
    @{
        Name = "talloc-2.4.3"
        Urls = @(
            "https://www.samba.org/ftp/talloc/talloc-2.4.3.tar.gz",
            "https://download.samba.org/pub/talloc/talloc-2.4.3.tar.gz"
        )
        Archive = "talloc-2.4.3.tar.gz"
        Sha256 = "DC46C40B9F46BB34DD97FE41F548B0E8B247B77A918576733C528E83ABD854DD"
        Extracted = "talloc-2.4.3"
        ArchiveType = "tgz"
    },
    @{
        Name = "bash-5.2.37"
        Urls = @(
            "https://ftp.gnu.org/gnu/bash/bash-5.2.37.tar.gz",
            "https://mirrors.kernel.org/gnu/bash/bash-5.2.37.tar.gz"
        )
        Archive = "bash-5.2.37.tar.gz"
        Sha256 = "9599B22ECD1D5787AD7D3B7BF0C59F312B3396D1E281175DD1F8A4014DA621FF"
        Extracted = "bash-5.2.37"
        ArchiveType = "tgz"
    }
)

function Test-Sha256([string]$path, [string]$expected) {
    if (-not (Test-Path -LiteralPath $path)) { return $false }
    $actual = (Get-FileHash -Algorithm SHA256 -Path $path).Hash.ToUpperInvariant()
    return $actual -eq $expected
}

foreach ($item in $items) {
    $archivePath = Join-Path $downloadsDir $item.Archive

    if (Test-Sha256 $archivePath $item.Sha256) {
        Write-Host "$($item.Name): already downloaded and verified"
    } else {
        $downloaded = $false
        foreach ($url in $item.Urls) {
            for ($attempt = 1; $attempt -le 3 -and -not $downloaded; $attempt++) {
                Write-Host "Downloading $($item.Name) from $url (attempt $attempt)"
                try {
                    if (Test-Path -LiteralPath $archivePath) { Remove-Item -LiteralPath $archivePath -Force }
                    Invoke-WebRequest -Uri $url -OutFile $archivePath -MaximumRetryCount 3 -RetryIntervalSec 5 -TimeoutSec 300
                    if (Test-Sha256 $archivePath $item.Sha256) {
                        $downloaded = $true
                    } else {
                        Write-Host "SHA256 mismatch from $url"
                    }
                } catch {
                    Write-Host "Download failed from $url attempt $attempt : $($_.Exception.Message)"
                }
            }
            if ($downloaded) { break }
        }
        if (-not $downloaded) {
            throw "Unable to download $($item.Archive) from any source"
        }
    }

    $extractPath = Join-Path $sourcesDir $item.Extracted
    if (Test-Path $extractPath) {
        Remove-Item -LiteralPath $extractPath -Recurse -Force
    }

    tar -xf $archivePath -C $sourcesDir
    if (-not (Test-Path $extractPath)) {
        throw "Extracted source directory missing for $($item.Name): $extractPath"
    }
}
