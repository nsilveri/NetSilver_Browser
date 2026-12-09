# NetSurf installer for Batocera (over SSH)
# Copies the browser to the device without touching history, bookmarks, settings and downloads.
# It can appear as a system on the main screen or as an entry in the Ports menu.
$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$pkg  = Join-Path $here "netsurf-batocera.tgz"

function Title($t) { Write-Host ""; Write-Host "=== $t ===" -ForegroundColor Cyan }

if (-not (Get-Command ssh -ErrorAction SilentlyContinue)) {
    Write-Host "Cannot find 'ssh'. On Windows 10/11 enable: Settings > Apps > Optional features > OpenSSH Client." -ForegroundColor Red
    exit 1
}
if (-not (Test-Path $pkg)) {
    Write-Host "The file netsurf-batocera.tgz is missing from the script's folder." -ForegroundColor Red
    exit 1
}

Title "NetSurf for Batocera"
$def = "batocera"
$h = Read-Host "Device IP address or hostname [$def]"
if ([string]::IsNullOrWhiteSpace($h)) { $h = $def }
$u = Read-Host "User [root]"
if ([string]::IsNullOrWhiteSpace($u)) { $u = "root" }

Write-Host ""
Write-Host "  1) Install / update NetSurf"
Write-Host "  2) Uninstall NetSurf"
Write-Host "  3) Test the connection"
Write-Host "  4) Back up data from the device to the PC"
Write-Host "  5) Restore a backup to the device"
$choice = Read-Host "Choice [1]"
if ([string]::IsNullOrWhiteSpace($choice)) { $choice = "1" }

$target = "$u@$h"
$sshOpt = @("-o", "StrictHostKeyChecking=accept-new", "-o", "ConnectTimeout=10")
Write-Host ""
Write-Host "You will be asked for the password of $target (on Batocera, default: linux)." -ForegroundColor Yellow

$restartES = "{ batocera-es-swissknife --restart >/dev/null 2>&1 || /etc/init.d/S31emulationstation restart >/dev/null 2>&1; true; }"
$cfgES = "/userdata/system/configs/emulationstation/es_systems_netsurf.cfg"

function Run-Remote($remoto, $stdin, $stdout) {
    $sshArgs = $sshOpt + @($target, "`"$remoto`"")
    $p = @{ FilePath = "ssh"; ArgumentList = $sshArgs; NoNewWindow = $true; Wait = $true; PassThru = $true }
    if ($stdin) { $p.RedirectStandardInput = $stdin }
    if ($stdout) { $p.RedirectStandardOutput = $stdout }
    $r = Start-Process @p
    return $r.ExitCode
}

switch ($choice) {
    "3" {
        Title "Connection test"
        $c = Run-Remote "echo Connected to `$(hostname); uname -m; ls -d /userdata/system/netsurf 2>/dev/null && echo 'NetSurf: installed' || echo 'NetSurf: not installed'; if [ -x /userdata/roms/netsurf/NetSurf.sh ] && [ -f $cfgES ]; then echo 'Entry: system on the main screen'; elif [ -x /userdata/roms/ports/NetSurf.sh ]; then echo 'Entry: Ports menu'; else echo 'Entry: missing'; fi" $null
        if ($c -ne 0) { Write-Host "Connection failed (code $c)." -ForegroundColor Red }
    }
    "4" {
        Title "Backup"
        $dl = Read-Host "Also include the downloads folder? (y/N)"
        $dir = Join-Path $here "backup"
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        $file = Join-Path $dir ("netsurf-backup-" + (Get-Date -Format "yyyyMMdd-HHmmss") + ".tgz")
        $items = "data .netsurf"
        if ($dl -match "^[yYsS]") { $items += " downloads" }
        $c = Run-Remote "cd /userdata/system/netsurf && tar czf - $items 2>/dev/null" $null $file
        if ($c -ne 0 -or (Get-Item $file).Length -lt 100) {
            Remove-Item $file -ErrorAction SilentlyContinue
            Write-Host "Backup failed (code $c)." -ForegroundColor Red
        } else {
            Write-Host ("Backup saved: " + $file + "  (" + [math]::Round((Get-Item $file).Length / 1KB) + " KB)") -ForegroundColor Green
        }
    }
    "5" {
        Title "Restore backup"
        $dir = Join-Path $here "backup"
        $list = @(Get-ChildItem -Path $dir -Filter "netsurf-backup-*.tgz" -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
        if ($list.Count -eq 0) {
            Write-Host "No backup found in the 'backup' folder." -ForegroundColor Red
        } else {
            for ($i = 0; $i -lt $list.Count; $i++) { Write-Host ("  {0}) {1}  ({2} KB)" -f ($i + 1), $list[$i].Name, [math]::Round($list[$i].Length / 1KB)) }
            $n = Read-Host "Which one to restore? [1]"
            if ([string]::IsNullOrWhiteSpace($n)) { $n = "1" }
            $idx = [int]$n - 1
            if ($idx -lt 0 -or $idx -ge $list.Count) {
                Write-Host "Invalid choice." -ForegroundColor Red
            } else {
                $k = Read-Host "This REPLACES history, bookmarks and settings on the device. Continue? (y/N)"
                if ($k -match "^[yYsS]") {
                    $c = Run-Remote "pkill nsfb; mkdir -p /userdata/system/netsurf && tar xzf - -C /userdata/system/netsurf && echo Restored" $list[$idx].FullName $null
                    if ($c -ne 0) { Write-Host "Restore failed (code $c)." -ForegroundColor Red } else { Write-Host "Backup restored." -ForegroundColor Green }
                }
            }
        }
    }
    "2" {
        Title "Uninstall"
        $k = Read-Host "Also delete history, bookmarks, settings and downloads? (y/N)"
        $cmd = "pkill nsfb; rm -f /userdata/roms/ports/NetSurf.sh $cfgES; rm -rf /userdata/roms/netsurf"
        if ($k -match "^[yYsS]") {
            $cmd += "; rm -rf /userdata/system/netsurf"
        } else {
            $cmd += "; cd /userdata/system/netsurf 2>/dev/null && rm -rf nsfb libSDL-1.2.so* res defaults"
        }
        $cmd += "; $restartES; echo Done"
        $c = Run-Remote $cmd $null
        if ($c -ne 0) { Write-Host "Error (code $c)." -ForegroundColor Red } else { Write-Host "NetSurf removed." -ForegroundColor Green }
    }
    default {
        Title "Installation"
        Write-Host "Where should NetSurf appear on Batocera?"
        Write-Host "  1) As a system on the main screen (default)"
        Write-Host "  2) As a port, in the Ports menu"
        $mode = Read-Host "Choice [1]"
        $asPort = ($mode -eq "2")
        $common = "chmod +x /userdata/system/netsurf/nsfb && " +
                  "mkdir -p /userdata/system/netsurf/.netsurf /userdata/system/netsurf/data /userdata/system/netsurf/downloads && " +
                  "{ [ -f /userdata/system/netsurf/.netsurf/Choices ] || cp /userdata/system/netsurf/defaults/Choices /userdata/system/netsurf/.netsurf/Choices; } && " +
                  "{ LD_LIBRARY_PATH=/userdata/system/netsurf ldd /userdata/system/netsurf/nsfb | grep 'not found'; true; } && "
        if ($asPort) {
            # Extract the package, keep only the Ports launcher and drop the system files.
            # EmulationStation restarts only if a system was installed before (it has to forget it).
            $cmd = "pkill nsfb; mkdir -p /userdata/system /userdata/roms/ports && { [ -f $cfgES ] && touch /tmp/netsurf-restart; true; } && " +
                   "tar xzf - -C /userdata && rm -rf /userdata/roms/netsurf $cfgES && " +
                   "chmod +x /userdata/roms/ports/NetSurf.sh && " + $common +
                   "{ [ -f /tmp/netsurf-restart ] && rm -f /tmp/netsurf-restart && $restartES; true; } && " +
                   "{ curl -s http://localhost:1234/reloadgames >/dev/null 2>&1; true; } && echo Installed"
        } else {
            $cmd = "pkill nsfb; mkdir -p /userdata/system && tar xzf - -C /userdata && rm -f /userdata/roms/ports/NetSurf.sh && " +
                   "chmod +x /userdata/roms/netsurf/NetSurf.sh && " + $common +
                   "$restartES && echo Installed"
        }
        $c = Run-Remote $cmd $pkg
        if ($c -ne 0) {
            Write-Host "Installation failed (code $c)." -ForegroundColor Red
        } elseif ($asPort) {
            Write-Host ""
            Write-Host "Done. On Batocera: open the Ports menu and launch NetSurf." -ForegroundColor Green
            Write-Host "If it doesn't show up, update the game lists (Start > Game Settings > Update Gamelists)."
        } else {
            Write-Host ""
            Write-Host "Done. EmulationStation is restarting: NetSurf will appear on the main screen." -ForegroundColor Green
        }
    }
}
Write-Host ""
