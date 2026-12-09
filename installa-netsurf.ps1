# Installer di NetSurf per Batocera (via SSH)
# Copia il browser sul dispositivo senza toccare cronologia, preferiti, impostazioni e download.
$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$pkg  = Join-Path $here "netsurf-batocera.tgz"
$last = Join-Path $here "ultimo-host.txt"

function Titolo($t) { Write-Host ""; Write-Host "=== $t ===" -ForegroundColor Cyan }

if (-not (Get-Command ssh -ErrorAction SilentlyContinue)) {
    Write-Host "Non trovo 'ssh'. Su Windows 10/11 attiva: Impostazioni > App > Funzionalita facoltative > Client OpenSSH." -ForegroundColor Red
    exit 1
}
if (-not (Test-Path $pkg)) {
    Write-Host "Manca il file netsurf-batocera.tgz nella stessa cartella dello script." -ForegroundColor Red
    exit 1
}

Titolo "NetSurf per Batocera"
$def = "batocera"
if (Test-Path $last) { $def = (Get-Content $last -Raw).Trim() }
$h = Read-Host "Indirizzo IP o nome del dispositivo [$def]"
if ([string]::IsNullOrWhiteSpace($h)) { $h = $def }
$u = Read-Host "Utente [root]"
if ([string]::IsNullOrWhiteSpace($u)) { $u = "root" }
Set-Content -Path $last -Value $h

Write-Host ""
Write-Host "  1) Installa / aggiorna NetSurf"
Write-Host "  2) Disinstalla NetSurf"
Write-Host "  3) Prova la connessione"
Write-Host "  4) Backup dei dati dal dispositivo al PC"
Write-Host "  5) Ripristina un backup sul dispositivo"
$scelta = Read-Host "Scelta [1]"
if ([string]::IsNullOrWhiteSpace($scelta)) { $scelta = "1" }

$target = "$u@$h"
$sshOpt = @("-o", "StrictHostKeyChecking=accept-new", "-o", "ConnectTimeout=10")
Write-Host ""
Write-Host "Ti verra chiesta la password di $target (su Batocera, di default: linux)." -ForegroundColor Yellow

function Esegui($remoto, $stdin, $stdout) {
    $sshArgs = $sshOpt + @($target, "`"$remoto`"")
    $p = @{ FilePath = "ssh"; ArgumentList = $sshArgs; NoNewWindow = $true; Wait = $true; PassThru = $true }
    if ($stdin) { $p.RedirectStandardInput = $stdin }
    if ($stdout) { $p.RedirectStandardOutput = $stdout }
    $r = Start-Process @p
    return $r.ExitCode
}

switch ($scelta) {
    "3" {
        Titolo "Prova connessione"
        $c = Esegui "echo Connesso a `$(hostname); uname -m; ls -d /userdata/system/netsurf 2>/dev/null && echo 'NetSurf: installato' || echo 'NetSurf: non installato'" $null
        if ($c -ne 0) { Write-Host "Connessione non riuscita (codice $c)." -ForegroundColor Red }
    }
    "4" {
        Titolo "Backup"
        $dl = Read-Host "Includere anche la cartella download? (s/N)"
        $dir = Join-Path $here "backup"
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        $file = Join-Path $dir ("netsurf-backup-" + (Get-Date -Format "yyyyMMdd-HHmmss") + ".tgz")
        $items = "data .netsurf"
        if ($dl -match "^[sSyY]") { $items += " downloads" }
        $c = Esegui "cd /userdata/system/netsurf && tar czf - $items 2>/dev/null" $null $file
        if ($c -ne 0 -or (Get-Item $file).Length -lt 100) {
            Remove-Item $file -ErrorAction SilentlyContinue
            Write-Host "Backup non riuscito (codice $c)." -ForegroundColor Red
        } else {
            Write-Host ("Backup salvato: " + $file + "  (" + [math]::Round((Get-Item $file).Length / 1KB) + " KB)") -ForegroundColor Green
        }
    }
    "5" {
        Titolo "Ripristino backup"
        $dir = Join-Path $here "backup"
        $list = @(Get-ChildItem -Path $dir -Filter "netsurf-backup-*.tgz" -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
        if ($list.Count -eq 0) {
            Write-Host "Nessun backup trovato nella cartella 'backup'." -ForegroundColor Red
        } else {
            for ($i = 0; $i -lt $list.Count; $i++) { Write-Host ("  {0}) {1}  ({2} KB)" -f ($i + 1), $list[$i].Name, [math]::Round($list[$i].Length / 1KB)) }
            $n = Read-Host "Quale ripristinare? [1]"
            if ([string]::IsNullOrWhiteSpace($n)) { $n = "1" }
            $idx = [int]$n - 1
            if ($idx -lt 0 -or $idx -ge $list.Count) {
                Write-Host "Scelta non valida." -ForegroundColor Red
            } else {
                $k = Read-Host "Questo SOSTITUISCE cronologia, preferiti e impostazioni sul dispositivo. Continuare? (s/N)"
                if ($k -match "^[sSyY]") {
                    $c = Esegui "pkill nsfb; mkdir -p /userdata/system/netsurf && tar xzf - -C /userdata/system/netsurf && echo Ripristinato" $list[$idx].FullName $null
                    if ($c -ne 0) { Write-Host "Ripristino non riuscito (codice $c)." -ForegroundColor Red } else { Write-Host "Backup ripristinato." -ForegroundColor Green }
                }
            }
        }
    }
    "2" {
        Titolo "Disinstallazione"
        $k = Read-Host "Cancellare anche cronologia, preferiti, impostazioni e download? (s/N)"
        $cmd = "pkill nsfb; rm -f /userdata/roms/ports/NetSurf.sh"
        if ($k -match "^[sSyY]") {
            $cmd += "; rm -rf /userdata/system/netsurf"
        } else {
            $cmd += "; cd /userdata/system/netsurf 2>/dev/null && rm -rf nsfb libSDL-1.2.so* res defaults"
        }
        $cmd += "; curl -s http://localhost:1234/reloadgames >/dev/null 2>&1; echo Fatto"
        $c = Esegui $cmd $null
        if ($c -ne 0) { Write-Host "Errore (codice $c)." -ForegroundColor Red } else { Write-Host "NetSurf rimosso." -ForegroundColor Green }
    }
    default {
        Titolo "Installazione"
        $cmd = "pkill nsfb; mkdir -p /userdata/system /userdata/roms/ports && tar xzf - -C /userdata && " +
               "chmod +x /userdata/roms/ports/NetSurf.sh /userdata/system/netsurf/nsfb && " +
               "mkdir -p /userdata/system/netsurf/.netsurf /userdata/system/netsurf/data /userdata/system/netsurf/downloads && " +
               "{ [ -f /userdata/system/netsurf/.netsurf/Choices ] || cp /userdata/system/netsurf/defaults/Choices /userdata/system/netsurf/.netsurf/Choices; } && " +
               "{ LD_LIBRARY_PATH=/userdata/system/netsurf ldd /userdata/system/netsurf/nsfb | grep 'not found'; true; } && " +
               "{ curl -s http://localhost:1234/reloadgames >/dev/null 2>&1; true; } && echo Installato"
        $c = Esegui $cmd $pkg
        if ($c -ne 0) {
            Write-Host "Installazione non riuscita (codice $c)." -ForegroundColor Red
        } else {
            Write-Host ""
            Write-Host "Fatto. Su Batocera: apri il menu Ports e avvia NetSurf." -ForegroundColor Green
            Write-Host "Se non compare, aggiorna le liste dei giochi (Start > Impostazioni di gioco > Aggiorna le liste)."
        }
    }
}
Write-Host ""
