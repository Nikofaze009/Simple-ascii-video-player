Write-Host "=== VLC ASCII Video Player ===" -ForegroundColor Green
Write-Host ""

$vlcPath = "C:\Program Files\VideoLAN\VLC\vlc.exe"

if (-not (Test-Path $vlcPath)) {
    Write-Host "VLC not found at $vlcPath" -ForegroundColor Red
    Write-Host "Please install VLC or update the path in this script" -ForegroundColor Red
    exit 1
}

# Function to read input with clipboard support
function Read-HostWithClipboard {
    param([string]$Prompt)
    
    Write-Host $Prompt -ForegroundColor Cyan
    Write-Host "(Tip: Right-click to paste or use Shift+Insert)" -ForegroundColor Gray
    
    # Enable paste functionality in PowerShell console
    $input = $Host.UI.ReadLine()
    return $input
}

# Function to open file dialog
function Show-FileDialog {
    Add-Type -AssemblyName System.Windows.Forms
    
    $fileDialog = New-Object System.Windows.Forms.OpenFileDialog
    $fileDialog.Title = "Select Video File"
    $fileDialog.Filter = "Video Files|*.mp4;*.avi;*.mkv;*.mov;*.wmv;*.flv;*.webm;*.m4v|All Files|*.*"
    $fileDialog.InitialDirectory = "C:\Users\prath\Downloads"
    
    if ($fileDialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        return $fileDialog.FileName
    } else {
        return $null
    }
}
function Get-VideoFiles {
    $commonVideoPaths = @(
        "C:\Users\prath\Downloads",
        (Get-Location).Path,
        "$env:USERPROFILE\Videos",
        "$env:USERPROFILE\Desktop"
    )
    
    $videoExtensions = @("*.mp4", "*.avi", "*.mkv", "*.mov", "*.wmv", "*.flv", "*.webm", "*.m4v")
    $allVideos = @()
    
    foreach ($path in $commonVideoPaths) {
        if (Test-Path $path) {
            foreach ($ext in $videoExtensions) {
                $videos = Get-ChildItem -Path $path -Filter $ext -ErrorAction SilentlyContinue
                foreach ($video in $videos) {
                    $allVideos += [PSCustomObject]@{
                        Name = $video.Name
                        FullPath = $video.FullName
                        Directory = $video.Directory.Name
                        Size = [math]::Round($video.Length / 1MB, 2)
                    }
                }
            }
        }
    }
    
    return $allVideos | Sort-Object Name -Unique
}

# Get all video files
Write-Host "Scanning for video files..." -ForegroundColor Yellow
$videos = Get-VideoFiles

if ($videos.Count -eq 0) {
    Write-Host "No video files found in common locations!" -ForegroundColor Red
    $customPath = Read-HostWithClipboard "Please enter the full path to your video file:"
    
    if (Test-Path $customPath) {
        $videoPath = $customPath
    } else {
        Write-Host "File not found: $customPath" -ForegroundColor Red
        exit 1
    }
} else {
    # Display video options
    Write-Host ""
    Write-Host "Found $($videos.Count) video files:" -ForegroundColor Green
    Write-Host ""
    
    for ($i = 0; $i -lt $videos.Count; $i++) {
        $video = $videos[$i]
        Write-Host "[$($i + 1)] $($video.Name)" -ForegroundColor Cyan
        Write-Host "    Location: $($video.Directory) | Size: $($video.Size) MB" -ForegroundColor Gray
        Write-Host ""
    }
    
    Write-Host "[0] Enter custom path" -ForegroundColor Yellow
    Write-Host "[B] Browse for file" -ForegroundColor Magenta
    Write-Host ""
    
    do {
        $choice = Read-Host "Select video (1-$($videos.Count), 0 for custom path, or B to browse)"
        
        if ($choice -eq "0") {
            $customPath = Read-HostWithClipboard "Enter the full path to your video file:"
            
            if (Test-Path $customPath) {
                $videoPath = $customPath
                break
            } else {
                Write-Host "File not found: $customPath" -ForegroundColor Red
                continue
            }
        }
        elseif ($choice -eq "B" -or $choice -eq "b") {
            Write-Host "Opening file browser..." -ForegroundColor Cyan
            $customPath = Show-FileDialog
            
            if ($customPath -and (Test-Path $customPath)) {
                $videoPath = $customPath
                break
            } else {
                Write-Host "No file selected or file not found." -ForegroundColor Red
                continue
            }
        }
        elseif ($choice -match "^\d+$" -and [int]$choice -ge 1 -and [int]$choice -le $videos.Count) {
            $selectedVideo = $videos[[int]$choice - 1]
            $videoPath = $selectedVideo.FullPath
            break
        } else {
            Write-Host "Invalid selection. Please choose 1-$($videos.Count) or 0." -ForegroundColor Red
        }
    } while ($true)
}

Write-Host ""
Write-Host "Selected: $(Split-Path $videoPath -Leaf)" -ForegroundColor Green
Write-Host "Starting VLC with synchronized ASCII output and audio..." -ForegroundColor Yellow
Write-Host "Controls: Space = Pause/Play, Q = Quit, F = Fullscreen" -ForegroundColor Cyan
Write-Host ""
Write-Host "Starting in 3 seconds..." -ForegroundColor Yellow

Start-Sleep -Seconds 3

try {
    # Try with libcaca (colored ASCII)
    Write-Host "Attempting colored ASCII playback..." -ForegroundColor Cyan
    & $vlcPath --intf dummy --vout caca --no-video-title-show --play-and-exit $videoPath
    
    if ($LASTEXITCODE -ne 0) {
        # Fallback to aalib (monochrome ASCII)  
        Write-Host "Falling back to monochrome ASCII..." -ForegroundColor Yellow
        & $vlcPath --intf dummy --vout aa --no-video-title-show --play-and-exit $videoPath
    }
}
catch {
    Write-Host "Error running VLC: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host ""
Write-Host "Playback finished!" -ForegroundColor Green