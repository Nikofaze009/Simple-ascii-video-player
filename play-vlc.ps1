Write-Host "=== VLC ASCII Video Player ===" -ForegroundColor Green
Write-Host ""

# Function to open file browser
function Show-FileDialog {
    Add-Type -AssemblyName System.Windows.Forms
    
    $fileDialog = New-Object System.Windows.Forms.OpenFileDialog
    $fileDialog.Title = "Select Video File"
    $fileDialog.Filter = "Video Files|*.mp4;*.avi;*.mkv;*.mov;*.wmv;*.flv;*.webm;*.m4v|All Files|*.*"
    $fileDialog.InitialDirectory = "$env:USERPROFILE\Downloads"
    
    if ($fileDialog.ShowDialog() -eq "OK") {
        return $fileDialog.FileName
    }
    return $null
}

# Stop any existing VLC processes
Get-Process vlc -ErrorAction SilentlyContinue | Stop-Process -Force

$vlcPath = "C:\Program Files\VideoLAN\VLC\vlc.exe"

if (-not (Test-Path $vlcPath)) {
    Write-Host "VLC not found at $vlcPath" -ForegroundColor Red
    Write-Host "Please install VLC Media Player" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

# Scan for video files
$videoExtensions = @("*.mp4", "*.avi", "*.mkv", "*.mov", "*.wmv")
$searchPaths = @(
    "$env:USERPROFILE\Downloads",
    "$env:USERPROFILE\Videos", 
    "$env:USERPROFILE\Desktop",
    "."
)

$videos = @()
foreach ($path in $searchPaths) {
    if (Test-Path $path) {
        foreach ($ext in $videoExtensions) {
            $found = Get-ChildItem -Path $path -Filter $ext -ErrorAction SilentlyContinue
            $videos += $found
        }
    }
}

if ($videos.Count -eq 0) {
    Write-Host "No video files found!" -ForegroundColor Red
    $videoPath = Read-Host "Enter video file path"
    
    if (-not (Test-Path $videoPath)) {
        Write-Host "File not found!" -ForegroundColor Red
        Read-Host "Press Enter to exit"
        exit 1
    }
} else {
    Write-Host "Found videos:" -ForegroundColor Green
    for ($i = 0; $i -lt $videos.Count; $i++) {
        Write-Host "[$($i + 1)] $($videos[$i].Name)" -ForegroundColor Cyan
    }
    Write-Host ""
    Write-Host "[0] Enter custom file path" -ForegroundColor Yellow
    Write-Host "[B] Browse for file" -ForegroundColor Magenta
    Write-Host ""
    
    $choice = Read-Host "Select option (1-$($videos.Count), 0 for custom path, B to browse)"
    
    if ($choice -eq "0") {
        $videoPath = Read-Host "Enter full path to video file"
        if (-not (Test-Path $videoPath)) {
            Write-Host "File not found!" -ForegroundColor Red
            Read-Host "Press Enter to exit"
            exit 1
        }
    }
    elseif ($choice -eq "B" -or $choice -eq "b") {
        Write-Host "Opening file browser..." -ForegroundColor Cyan
        $videoPath = Show-FileDialog
        
        if (-not $videoPath -or -not (Test-Path $videoPath)) {
            Write-Host "No file selected or file not found!" -ForegroundColor Red
            Read-Host "Press Enter to exit"
            exit 1
        }
    }
    elseif ($choice -match "^\d+$" -and [int]$choice -ge 1 -and [int]$choice -le $videos.Count) {
        $videoPath = $videos[[int]$choice - 1].FullName
    } else {
        Write-Host "Invalid selection!" -ForegroundColor Red
        exit 1
    }
}

Write-Host ""
Write-Host "Playing: $(Split-Path $videoPath -Leaf)" -ForegroundColor Green
Write-Host "File path: $videoPath" -ForegroundColor Gray
Write-Host "Starting VLC..." -ForegroundColor Yellow
Write-Host ""

# Test if the video file is accessible
if (-not (Test-Path "$videoPath")) {
    Write-Host "Error: Video file not found at $videoPath" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

try {
    # Try ASCII output first
    Write-Host "Attempting ASCII playback..." -ForegroundColor Cyan
    Write-Host "Press 'Q' to quit VLC when it opens" -ForegroundColor Gray
    
    # Try with caca (colored ASCII) in a new window
    $process = Start-Process -FilePath $vlcPath -ArgumentList "--intf","dummy","--vout","caca","--play-and-exit","$videoPath" -Wait -PassThru -WindowStyle Normal
    
    if ($process.ExitCode -ne 0) {
        Write-Host "ASCII failed, opening regular VLC window..." -ForegroundColor Yellow
        Write-Host "Video will play in VLC media player window" -ForegroundColor Gray
        
        # Launch regular VLC with visible interface
        Start-Process -FilePath $vlcPath -ArgumentList "$videoPath" -Wait
    }
}
catch {
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Trying basic VLC launch..." -ForegroundColor Yellow
    Start-Process -FilePath $vlcPath -ArgumentList "$videoPath"
}
finally {
    # Cleanup
    Get-Process vlc -ErrorAction SilentlyContinue | Stop-Process -Force
}

Write-Host ""
Write-Host "Playback finished!" -ForegroundColor Green
