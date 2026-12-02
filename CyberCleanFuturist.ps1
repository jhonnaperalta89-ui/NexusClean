#Requires -RunAsAdministrator

param(
    [switch]$Auto
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$ErrorActionPreference = "SilentlyContinue"
$UserProfile = $env:USERPROFILE
$LogFile = Join-Path $PSScriptRoot "CyberClean_Historial.log"

$RutasProtegidas = @(
    (Join-Path $UserProfile "Downloads"),
    (Join-Path $UserProfile "Descargas"),
    (Join-Path $UserProfile "Documents"),
    (Join-Path $UserProfile "Documentos"),
    (Join-Path $UserProfile "Pictures"),
    (Join-Path $UserProfile "Imágenes"),
    (Join-Path $UserProfile "Music"),
    (Join-Path $UserProfile "Música"),
    (Join-Path $UserProfile "Videos")
)

$ColFondo      = [System.Drawing.Color]::FromArgb(8, 11, 18)
$ColTarjeta    = [System.Drawing.Color]::FromArgb(15, 21, 34)
$ColTarjetaAlt = [System.Drawing.Color]::FromArgb(20, 29, 46)
$ColConsola    = [System.Drawing.Color]::FromArgb(5, 8, 13)
$ColCian       = [System.Drawing.Color]::FromArgb(0, 240, 255)
$ColVerde      = [System.Drawing.Color]::FromArgb(0, 255, 163)
$ColVioleta    = [System.Drawing.Color]::FromArgb(157, 78, 221)
$ColRojo       = [System.Drawing.Color]::FromArgb(255, 77, 109)
$ColTexto      = [System.Drawing.Color]::FromArgb(232, 240, 248)
$ColTenue      = [System.Drawing.Color]::FromArgb(125, 145, 170)

$txtLog = $null
$lblEstadoPulso = $null
$btnLimpiar = $null
$script:toastsActivos = New-Object System.Collections.ArrayList

function Mostrar-PopupFuturista {
    param(
        [string]$Titulo,
        [string]$Mensaje,
        [string]$Tipo = "info",
        [bool]$PermitirCopiar = $false
    )

    $bordeColor = switch ($Tipo) {
        "exito" { $ColVerde }
        "alerta" { $ColRojo }
        default { $ColCian }
    }

    $popup = New-Object System.Windows.Forms.Form
    $popup.Text = $Titulo
    $popup.Size = New-Object System.Drawing.Size(520, 300)
    $popup.StartPosition = "CenterParent"
    $popup.FormBorderStyle = "None"
    $popup.BackColor = $ColTarjeta
    $popup.TopMost = $true

    $popup.Add_Paint({
        param($s, $e)
        $pen = New-Object System.Drawing.Pen($bordeColor, 2)
        $rect = New-Object System.Drawing.Rectangle(1, 1, ($popup.Width - 2), ($popup.Height - 2))
        $e.Graphics.DrawRectangle($pen, $rect)
        $pen.Dispose()
    })

    $lblHead = New-Object System.Windows.Forms.Label
    $lblHead.Text = "// $Titulo"
    $lblHead.Font = New-Object System.Drawing.Font("Consolas", 11, [System.Drawing.FontStyle]::Bold)
    $lblHead.ForeColor = $bordeColor
    $lblHead.Location = New-Object System.Drawing.Point(18, 14)
    $lblHead.Size = New-Object System.Drawing.Size(470, 24)
    $popup.Controls.Add($lblHead)

    $txtBody = New-Object System.Windows.Forms.TextBox
    $txtBody.Text = $Mensaje
    $txtBody.Multiline = $true
    $txtBody.ReadOnly = $true
    $txtBody.ScrollBars = "Vertical"
    $txtBody.BackColor = $ColConsola
    $txtBody.ForeColor = $ColTexto
    $txtBody.BorderStyle = "FixedSingle"
    $txtBody.Font = New-Object System.Drawing.Font("Consolas", 9.5)
    $txtBody.Location = New-Object System.Drawing.Point(18, 46)
    $txtBody.Size = New-Object System.Drawing.Size(484, 185)
    $popup.Controls.Add($txtBody)

    if ($PermitirCopiar) {
        $btnCopy = New-Object System.Windows.Forms.Button
        $btnCopy.Text = "COPIAR TEXTO"
        $btnCopy.Location = New-Object System.Drawing.Point(252, 244)
        $btnCopy.Size = New-Object System.Drawing.Size(120, 34)
        $btnCopy.BackColor = $ColFondo
        $btnCopy.ForeColor = $ColVioleta
        $btnCopy.FlatStyle = "Flat"
        $btnCopy.FlatAppearance.BorderColor = $ColVioleta
        $btnCopy.Font = New-Object System.Drawing.Font("Consolas", 9, [System.Drawing.FontStyle]::Bold)
        $btnCopy.Cursor = [System.Windows.Forms.Cursors]::Hand
        $btnCopy.Add_Click({ [System.Windows.Forms.Clipboard]::SetText($txtBody.Text) })
        $popup.Controls.Add($btnCopy)
    }

    $btnOk = New-Object System.Windows.Forms.Button
    $btnOk.Text = "ACEPTAR"
    $btnOk.Location = New-Object System.Drawing.Point(382, 244)
    $btnOk.Size = New-Object System.Drawing.Size(120, 34)
    $btnOk.BackColor = $ColFondo
    $btnOk.ForeColor = $bordeColor
    $btnOk.FlatStyle = "Flat"
    $btnOk.FlatAppearance.BorderColor = $bordeColor
    $btnOk.Font = New-Object System.Drawing.Font("Consolas", 9, [System.Drawing.FontStyle]::Bold)
    $btnOk.Cursor = [System.Windows.Forms.Cursors]::Hand
    $btnOk.Add_Click({ $popup.Close() })
    $popup.Controls.Add($btnOk)

    [void]$popup.ShowDialog()
}

function Mostrar-ToastPopup {
    param([string]$Texto)

    $toast = New-Object System.Windows.Forms.Form
    $toast.Size = New-Object System.Drawing.Size(340, 74)
    $toast.StartPosition = "Manual"
    $toast.FormBorderStyle = "None"
    $toast.ShowInTaskbar = $false
    $toast.TopMost = $true
    $toast.BackColor = $ColTarjetaAlt

    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $indice = $script:toastsActivos.Count
    $posX = [Math]::Max(10, ($area.Width - $toast.Width - 16))
    $posY = [Math]::Max(10, ($area.Height - (($toast.Height + 10) * ($indice + 1)) - 10))
    $toast.Location = New-Object System.Drawing.Point($posX, $posY)

    $toast.Add_Paint({
        param($s, $e)
        $pen = New-Object System.Drawing.Pen($ColVerde, 2)
        $e.Graphics.DrawRectangle($pen, 1, 1, ($toast.Width - 2), ($toast.Height - 2))
        $pen.Dispose()
    })

    $lblT = New-Object System.Windows.Forms.Label
    $lblT.Text = "NEXUS CLEANER // NOTIFICACIÓN"
    $lblT.Font = New-Object System.Drawing.Font("Consolas", 8.5, [System.Drawing.FontStyle]::Bold)
    $lblT.ForeColor = $ColVerde
    $lblT.Location = New-Object System.Drawing.Point(14, 10)
    $lblT.Size = New-Object System.Drawing.Size(310, 18)
    $toast.Controls.Add($lblT)

    $lblM = New-Object System.Windows.Forms.Label
    $lblM.Text = $Texto
    $lblM.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    $lblM.ForeColor = $ColTexto
    $lblM.Location = New-Object System.Drawing.Point(14, 30)
    $lblM.Size = New-Object System.Drawing.Size(310, 34)
    $toast.Controls.Add($lblM)

    [void]$script:toastsActivos.Add($toast)

    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 2600
    $timer.Add_Tick({
        $timer.Stop()
        $timer.Dispose()
        [void]$script:toastsActivos.Remove($toast)
        $toast.Close()
        $toast.Dispose()
    })
    $timer.Start()
    $toast.Show()
}

function Escribir-Log {
    param([string]$Mensaje)
    $linea = "[{0}] {1}" -f (Get-Date -Format "HH:mm:ss"), $Mensaje
    $lineaArchivo = "[{0}] {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Mensaje
    Add-Content -Path $LogFile -Value $lineaArchivo

    if ($null -ne $txtLog -and -not $txtLog.IsDisposed) {
        if ($txtLog.InvokeRequired) {
            $txtLog.Invoke([Action]{
                $txtLog.AppendText("$linea`r`n")
                $txtLog.ScrollToCaret()
            })
        } else {
            $txtLog.AppendText("$linea`r`n")
            $txtLog.ScrollToCaret()
        }
    }
}

function Test-RutaProtegida {
    param([string]$Ruta)
    foreach ($p in $RutasProtegidas) {
        if ($Ruta -eq $p -or $Ruta.StartsWith("$p\")) {
            return $true
        }
    }
    return $false
}

function Limpiar-DirectorioSeguro {
    param([string]$Ruta)
    if (-not (Test-Path -LiteralPath $Ruta)) { return 0 }
    if (Test-RutaProtegida -Ruta $Ruta) { return 0 }

    $contador = 0
    Escribir-Log "Escaneando y limpiando: $Ruta"
    Get-ChildItem -LiteralPath $Ruta -Force | ForEach-Object {
        if (-not (Test-RutaProtegida -Ruta $_.FullName)) {
            Remove-Item -LiteralPath $_.FullName -Recurse -Force
            $contador++
        }
    }
    return $contador
}

function Ejecutar-LimpiezaProfunda {
    param(
        [bool]$Temp = $true,
        [bool]$WinUpdate = $true,
        [bool]$Logs = $true,
        [bool]$Thumbs = $true,
        [bool]$Papelera = $true,
        [bool]$Dism = $false
    )

    if ($null -ne $btnLimpiar) { $btnLimpiar.Enabled = $false }

    try {
        $total = 0
        Escribir-Log "=== INICIANDO LIMPIEZA PROFUNDA ==="

        if ($Temp) {
            $total += Limpiar-DirectorioSeguro -Ruta $env:TEMP
            $total += Limpiar-DirectorioSeguro -Ruta "C:\Windows\Temp"
        }
        if ($WinUpdate) {
            $total += Limpiar-DirectorioSeguro -Ruta "C:\Windows\SoftwareDistribution\Download"
        }
        if ($Logs) {
            $limite = (Get-Date).AddDays(-7)
            foreach ($dirLog in @("C:\Windows\Logs", "C:\Windows\Minidump")) {
                if (Test-Path -LiteralPath $dirLog) {
                    Get-ChildItem -LiteralPath $dirLog -Recurse -File |
                        Where-Object { $_.LastWriteTime -lt $limite } |
                        ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force; $total++ }
                }
            }
        }
        if ($Thumbs) {
            $thumbDir = Join-Path $env:LOCALAPPDATA "Microsoft\Windows\Explorer"
            if (Test-Path -LiteralPath $thumbDir) {
                Get-ChildItem -LiteralPath $thumbDir -Filter "thumbcache_*.db" |
                    ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force; $total++ }
            }
        }
        if ($Papelera) {
            Escribir-Log "Vaciando Papelera de Reciclaje..."
            Clear-RecycleBin -Force
        }
        if ($Dism) {
            Escribir-Log "Ejecutando DISM StartComponentCleanup..."
            Dism.exe /online /Cleanup-Image /StartComponentCleanup /Quiet
        }

        Escribir-Log "=== LIMPIEZA COMPLETADA ($total elementos procesados) ==="

        if (-not $Auto) {
            Mostrar-ToastPopup -Texto "Limpieza finalizada: $total elementos procesados."
            Mostrar-PopupFuturista -Titulo "LIMPIEZA COMPLETADA" -Mensaje "Se procesaron $total elementos temporales/caché.`r`n`r`nRutas intactas:`r`n- Descargas / Downloads`r`n- Documentos, Imágenes, Música y Videos" -Tipo "exito"
        }
    } finally {
        if ($null -ne $btnLimpiar) { $btnLimpiar.Enabled = $true }
    }
}

function Organizar-Escritorio {
    $escritorio = Join-Path $UserProfile "Desktop"
    if (-not (Test-Path -LiteralPath $escritorio)) {
        $escritorio = Join-Path $UserProfile "Escritorio"
    }
    if (-not (Test-Path -LiteralPath $escritorio)) {
        Mostrar-PopupFuturista -Titulo "ERROR DE RUTA" -Mensaje "No se encontró la carpeta de Escritorio." -Tipo "alerta"
        return
    }

    $destinoBase = Join-Path $UserProfile "Programas_Organizados"
    $mapaExtensiones = @{
        "Instaladores"          = @(".exe", ".msi", ".msix")
        "Comprimidos_Portables" = @(".zip", ".rar", ".7z")
        "Imagenes_ISO"          = @(".iso")
    }

    $movidos = 0
    Get-ChildItem -LiteralPath $escritorio -File | ForEach-Object {
        $ext = $_.Extension.ToLower()
        foreach ($categoria in $mapaExtensiones.Keys) {
            if ($mapaExtensiones[$categoria] -contains $ext) {
                $carpetaDestino = Join-Path $destinoBase $categoria
                if (-not (Test-Path -LiteralPath $carpetaDestino)) {
                    New-Item -Path $carpetaDestino -ItemType Directory -Force | Out-Null
                }
                Move-Item -LiteralPath $_.FullName -Destination (Join-Path $carpetaDestino $_.Name) -Force
                Escribir-Log "Movido: $($_.Name) -> $categoria"
                $movidos++
                break
            }
        }
    }

    if (-not $Auto) {
        Mostrar-PopupFuturista -Titulo "ESCRITORIO ORGANIZADO" -Mensaje "Archivos clasificados: $movidos`r`nDestino: $destinoBase`r`n`r`nNota: Programas ya instalados en Archivos de programa no se alteran." -Tipo "exito"
    }
}

function Registrar-TareaAutomatica {
    $nombreTarea = "CyberCleanFuturistSemanal"
    $rutaScript = $PSCommandPath
    $argumentos = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$rutaScript`" -Auto"

    $accion = New-ScheduledTaskAction -Execute "powershell.exe" -Argument $argumentos
    $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At 12:00pm
    $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest

    Register-ScheduledTask -TaskName $nombreTarea -Action $accion -Trigger $trigger -Principal $principal -Force | Out-Null
    Escribir-Log "Tarea automática '$nombreTarea' activada (Domingos 12:00 PM)."
    Mostrar-PopupFuturista -Titulo "AUTOMATIZACIÓN ACTIVA" -Mensaje "La tarea '$nombreTarea' se ejecutará cada domingo a las 12:00 PM en segundo plano." -Tipo "exito"
}

function Quitar-TareaAutomatica {
    $nombreTarea = "CyberCleanFuturistSemanal"
    Unregister-ScheduledTask -TaskName $nombreTarea -Confirm:$false
    Escribir-Log "Tarea automática '$nombreTarea' eliminada."
    Mostrar-PopupFuturista -Titulo "AUTOMATIZACIÓN DETENIDA" -Mensaje "Se eliminó la tarea programada '$nombreTarea'." -Tipo "info"
}

function Consultar-LicenciaOficial {
    $dli = cscript //nologo "C:\Windows\System32\slmgr.vbs" /dli
    $xpr = cscript //nologo "C:\Windows\System32\slmgr.vbs" /xpr
    $texto = (($dli + $xpr) | Where-Object { $_.Trim() }) -join "`r`n"
    Escribir-Log "Consulta de licencia oficial ejecutada."
    Mostrar-PopupFuturista -Titulo "ESTADO DE LICENCIA OFICIAL" -Mensaje $texto -Tipo "info" -PermitirCopiar $true
}

function Activar-ClaveOriginal {
    param([string]$Clave)
    if ($Clave -notmatch "^[A-Z0-9]{5}(-[A-Z0-9]{5}){4}$") {
        Mostrar-PopupFuturista -Titulo "CLAVE NO VÁLIDA" -Mensaje "Ingresa una clave original de 25 caracteres con formato XXXXX-XXXXX-XXXXX-XXXXX-XXXXX." -Tipo "alerta"
        return
    }
    $ipk = cscript //nologo "C:\Windows\System32\slmgr.vbs" /ipk $Clave
    $ato = cscript //nologo "C:\Windows\System32\slmgr.vbs" /ato
    $salida = (($ipk + $ato) | Where-Object { $_.Trim() }) -join "`r`n"
    Escribir-Log "Intento de activación oficial procesado."
    Mostrar-PopupFuturista -Titulo "ACTIVACIÓN OFICIAL (SLMGR)" -Mensaje $salida -Tipo "exito" -PermitirCopiar $true
}

if ($Auto) {
    Ejecutar-LimpiezaProfunda
    Organizar-Escritorio
    exit
}

$form = New-Object System.Windows.Forms.Form
$form.Size = New-Object System.Drawing.Size(920, 660)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "None"
$form.BackColor = $ColFondo
$form.ForeColor = $ColTexto

$form.Add_Paint({
    param($s, $e)
    $pen = New-Object System.Drawing.Pen($ColCian, 2)
    $rect = New-Object System.Drawing.Rectangle(1, 1, ($form.Width - 2), ($form.Height - 2))
    $e.Graphics.DrawRectangle($pen, $rect)
    $pen.Dispose()
})

$pnlTop = New-Object System.Windows.Forms.Panel
$pnlTop.Location = New-Object System.Drawing.Point(2, 2)
$pnlTop.Size = New-Object System.Drawing.Size(916, 56)
$pnlTop.BackColor = $ColTarjeta
$form.Controls.Add($pnlTop)

$script:arrastrando = $false
$script:offset = [System.Drawing.Point]::Empty
$pnlTop.Add_MouseDown({
    if ($_.Button -eq [System.Windows.Forms.MouseButtons]::Left) {
        $script:arrastrando = $true
        $script:offset = New-Object System.Drawing.Point($_.X, $_.Y)
    }
})
$pnlTop.Add_MouseMove({
    if ($script:arrastrando) {
        $form.Location = New-Object System.Drawing.Point(($form.Left + $_.X - $script:offset.X), ($form.Top + $_.Y - $script:offset.Y))
    }
})
$pnlTop.Add_MouseUp({ $script:arrastrando = $false })

$lblBrand = New-Object System.Windows.Forms.Label
$lblBrand.Text = "NEXUS // CLEANER OS v2.1"
$lblBrand.Font = New-Object System.Drawing.Font("Consolas", 14, [System.Drawing.FontStyle]::Bold)
$lblBrand.ForeColor = $ColCian
$lblBrand.Location = New-Object System.Drawing.Point(18, 12)
$lblBrand.Size = New-Object System.Drawing.Size(340, 28)
$pnlTop.Controls.Add($lblBrand)

$lblEstadoPulso = New-Object System.Windows.Forms.Label
$lblEstadoPulso.Text = "● ADMIN READY | DESCARGAS PROTEGIDA"
$lblEstadoPulso.Font = New-Object System.Drawing.Font("Consolas", 9, [System.Drawing.FontStyle]::Bold)
$lblEstadoPulso.ForeColor = $ColVerde
$lblEstadoPulso.Location = New-Object System.Drawing.Point(365, 17)
$lblEstadoPulso.Size = New-Object System.Drawing.Size(380, 20)
$pnlTop.Controls.Add($lblEstadoPulso)

$btnMin = New-Object System.Windows.Forms.Button
$btnMin.Text = "_"
$btnMin.Location = New-Object System.Drawing.Point(826, 12)
$btnMin.Size = New-Object System.Drawing.Size(36, 30)
$btnMin.BackColor = $ColFondo
$btnMin.ForeColor = $ColCian
$btnMin.FlatStyle = "Flat"
$btnMin.FlatAppearance.BorderColor = $ColCian
$btnMin.Font = New-Object System.Drawing.Font("Consolas", 10, [System.Drawing.FontStyle]::Bold)
$btnMin.Add_Click({ $form.WindowState = "Minimized" })
$pnlTop.Controls.Add($btnMin)

$btnCerrar = New-Object System.Windows.Forms.Button
$btnCerrar.Text = "X"
$btnCerrar.Location = New-Object System.Drawing.Point(868, 12)
$btnCerrar.Size = New-Object System.Drawing.Size(36, 30)
$btnCerrar.BackColor = $ColFondo
$btnCerrar.ForeColor = $ColRojo
$btnCerrar.FlatStyle = "Flat"
$btnCerrar.FlatAppearance.BorderColor = $ColRojo
$btnCerrar.Font = New-Object System.Drawing.Font("Consolas", 10, [System.Drawing.FontStyle]::Bold)
$btnCerrar.Add_Click({ $form.Close() })
$pnlTop.Controls.Add($btnCerrar)

$pnlNav = New-Object System.Windows.Forms.Panel
$pnlNav.Location = New-Object System.Drawing.Point(16, 74)
$pnlNav.Size = New-Object System.Drawing.Size(210, 360)
$pnlNav.BackColor = $ColTarjeta
$form.Controls.Add($pnlNav)

$pnlMain = New-Object System.Windows.Forms.Panel
$pnlMain.Location = New-Object System.Drawing.Point(240, 74)
$pnlMain.Size = New-Object System.Drawing.Size(664, 360)
$pnlMain.BackColor = $ColTarjeta
$form.Controls.Add($pnlMain)

$vistas = @{}
$botonesNav = @{}

function Mostrar-Vista {
    param([string]$ClaveVista)
    foreach ($k in $vistas.Keys) {
        $vistas[$k].Visible = ($k -eq $ClaveVista)
    }
    foreach ($k in $botonesNav.Keys) {
        if ($k -eq $ClaveVista) {
            $botonesNav[$k].BackColor = $ColTarjetaAlt
            $botonesNav[$k].ForeColor = $ColCian
        } else {
            $botonesNav[$k].BackColor = $ColFondo
            $botonesNav[$k].ForeColor = $ColTenue
        }
    }
}

$secciones = @(
    @{ Id = "limpieza"; Titulo = "[01] LIMPIEZA" },
    @{ Id = "organizar"; Titulo = "[02] ORGANIZADOR" },
    @{ Id = "auto"; Titulo = "[03] AUTOMATIZACIÓN" },
    @{ Id = "licencia"; Titulo = "[04] LICENCIA OFICIAL" }
)

$yNav = 18
foreach ($sec in $secciones) {
    $vistaPanel = New-Object System.Windows.Forms.Panel
    $vistaPanel.Dock = "Fill"
    $vistaPanel.Visible = $false
    $pnlMain.Controls.Add($vistaPanel)
    $vistas[$sec.Id] = $vistaPanel

    $btnNav = New-Object System.Windows.Forms.Button
    $btnNav.Text = $sec.Titulo
    $btnNav.Location = New-Object System.Drawing.Point(14, $yNav)
    $btnNav.Size = New-Object System.Drawing.Size(182, 44)
    $btnNav.TextAlign = "MiddleLeft"
    $btnNav.Padding = New-Object System.Windows.Forms.Padding(10, 0, 0, 0)
    $btnNav.FlatStyle = "Flat"
    $btnNav.FlatAppearance.BorderSize = 1
    $btnNav.FlatAppearance.BorderColor = $ColTarjetaAlt
    $btnNav.Font = New-Object System.Drawing.Font("Consolas", 9.5, [System.Drawing.FontStyle]::Bold)
    $btnNav.Cursor = [System.Windows.Forms.Cursors]::Hand
    $idActual = $sec.Id
    $btnNav.Add_Click({ Mostrar-Vista -ClaveVista $idActual }.GetNewClosure())
    $pnlNav.Controls.Add($btnNav)
    $botonesNav[$sec.Id] = $btnNav

    $yNav += 54
}

$vLim = $vistas["limpieza"]

$chkTemp = New-Object System.Windows.Forms.CheckBox
$chkTemp.Text = "Temporales de usuario y Windows (%TEMP%, C:\Windows\Temp)"
$chkTemp.Checked = $true; $chkTemp.Location = New-Object System.Drawing.Point(24, 22); $chkTemp.Size = New-Object System.Drawing.Size(600, 26)
$vLim.Controls.Add($chkTemp)

$chkUpdate = New-Object System.Windows.Forms.CheckBox
$chkUpdate.Text = "Caché de actualizaciones antiguas (SoftwareDistribution\Download)"
$chkUpdate.Checked = $true; $chkUpdate.Location = New-Object System.Drawing.Point(24, 54); $chkUpdate.Size = New-Object System.Drawing.Size(600, 26)
$vLim.Controls.Add($chkUpdate)

$chkLogs = New-Object System.Windows.Forms.CheckBox
$chkLogs.Text = "Logs del sistema y volcados de memoria (> 7 días)"
$chkLogs.Checked = $true; $chkLogs.Location = New-Object System.Drawing.Point(24, 86); $chkLogs.Size = New-Object System.Drawing.Size(600, 26)
$vLim.Controls.Add($chkLogs)

$chkThumbs = New-Object System.Windows.Forms.CheckBox
$chkThumbs.Text = "Caché de miniaturas del Explorador (thumbcache)"
$chkThumbs.Checked = $true; $chkThumbs.Location = New-Object System.Drawing.Point(24, 118); $chkThumbs.Size = New-Object System.Drawing.Size(600, 26)
$vLim.Controls.Add($chkThumbs)

$chkPapelera = New-Object System.Windows.Forms.CheckBox
$chkPapelera.Text = "Vaciar Papelera de Reciclaje"
$chkPapelera.Checked = $true; $chkPapelera.Location = New-Object System.Drawing.Point(24, 150); $chkPapelera.Size = New-Object System.Drawing.Size(600, 26)
$vLim.Controls.Add($chkPapelera)

$chkDism = New-Object System.Windows.Forms.CheckBox
$chkDism.Text = "Limpieza silenciosa de componentes antiguos (DISM)"
$chkDism.Checked = $false; $chkDism.Location = New-Object System.Drawing.Point(24, 182); $chkDism.Size = New-Object System.Drawing.Size(600, 26)
$vLim.Controls.Add($chkDism)

$btnLimpiar = New-Object System.Windows.Forms.Button
$btnLimpiar.Text = "INICIAR LIMPIEZA PROFUNDA"
$btnLimpiar.Location = New-Object System.Drawing.Point(24, 235)
$btnLimpiar.Size = New-Object System.Drawing.Size(260, 44)
$btnLimpiar.BackColor = $ColFondo
$btnLimpiar.ForeColor = $ColCian
$btnLimpiar.FlatStyle = "Flat"
$btnLimpiar.FlatAppearance.BorderColor = $ColCian
$btnLimpiar.Font = New-Object System.Drawing.Font("Consolas", 10, [System.Drawing.FontStyle]::Bold)
$btnLimpiar.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnLimpiar.Add_Click({
    Ejecutar-LimpiezaProfunda -Temp $chkTemp.Checked -WinUpdate $chkUpdate.Checked -Logs $chkLogs.Checked -Thumbs $chkThumbs.Checked -Papelera $chkPapelera.Checked -Dism $chkDism.Checked
})
$vLim.Controls.Add($btnLimpiar)

$vOrg = $vistas["organizar"]
$lblOrgDesc = New-Object System.Windows.Forms.Label
$lblOrgDesc.Text = "Clasifica instaladores (.exe, .msi), comprimidos (.zip, .rar, .7z) e imágenes (.iso)`r`nsueltos en el Escritorio hacia ~\Programas_Organizados.`r`n`r`n- Descargas: INTACTA`r`n- Programas ya instalados: INTACTOS (no se mueven carpetas de Archivos de programa)"
$lblOrgDesc.Location = New-Object System.Drawing.Point(24, 26)
$lblOrgDesc.Size = New-Object System.Drawing.Size(610, 120)
$vOrg.Controls.Add($lblOrgDesc)

$btnOrg = New-Object System.Windows.Forms.Button
$btnOrg.Text = "ORGANIZAR ESCRITORIO"
$btnOrg.Location = New-Object System.Drawing.Point(24, 165)
$btnOrg.Size = New-Object System.Drawing.Size(240, 44)
$btnOrg.BackColor = $ColFondo
$btnOrg.ForeColor = $ColVerde
$btnOrg.FlatStyle = "Flat"
$btnOrg.FlatAppearance.BorderColor = $ColVerde
$btnOrg.Font = New-Object System.Drawing.Font("Consolas", 10, [System.Drawing.FontStyle]::Bold)
$btnOrg.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnOrg.Add_Click({ Organizar-Escritorio })
$vOrg.Controls.Add($btnOrg)

$vAuto = $vistas["auto"]
$lblAutoDesc = New-Object System.Windows.Forms.Label
$lblAutoDesc.Text = "Programa la limpieza y organización automática en segundo plano`r`ntodos los domingos a las 12:00 PM mediante el Programador de tareas."
$lblAutoDesc.Location = New-Object System.Drawing.Point(24, 26)
$lblAutoDesc.Size = New-Object System.Drawing.Size(610, 70)
$vAuto.Controls.Add($lblAutoDesc)

$btnActAuto = New-Object System.Windows.Forms.Button
$btnActAuto.Text = "ACTIVAR TAREA SEMANAL"
$btnActAuto.Location = New-Object System.Drawing.Point(24, 120)
$btnActAuto.Size = New-Object System.Drawing.Size(230, 44)
$btnActAuto.BackColor = $ColFondo
$btnActAuto.ForeColor = $ColCian
$btnActAuto.FlatStyle = "Flat"
$btnActAuto.FlatAppearance.BorderColor = $ColCian
$btnActAuto.Font = New-Object System.Drawing.Font("Consolas", 9.5, [System.Drawing.FontStyle]::Bold)
$btnActAuto.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnActAuto.Add_Click({ Registrar-TareaAutomatica })
$vAuto.Controls.Add($btnActAuto)

$btnDesAuto = New-Object System.Windows.Forms.Button
$btnDesAuto.Text = "DESACTIVAR TAREA"
$btnDesAuto.Location = New-Object System.Drawing.Point(270, 120)
$btnDesAuto.Size = New-Object System.Drawing.Size(210, 44)
$btnDesAuto.BackColor = $ColFondo
$btnDesAuto.ForeColor = $ColRojo
$btnDesAuto.FlatStyle = "Flat"
$btnDesAuto.FlatAppearance.BorderColor = $ColRojo
$btnDesAuto.Font = New-Object System.Drawing.Font("Consolas", 9.5, [System.Drawing.FontStyle]::Bold)
$btnDesAuto.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnDesAuto.Add_Click({ Quitar-TareaAutomatica })
$vAuto.Controls.Add($btnDesAuto)

$vLic = $vistas["licencia"]
$lblLicDesc = New-Object System.Windows.Forms.Label
$lblLicDesc.Text = "Consulta el estado legal de Windows o activa con una clave original comprada (25 caracteres):"
$lblLicDesc.Location = New-Object System.Drawing.Point(24, 26)
$lblLicDesc.Size = New-Object System.Drawing.Size(610, 30)
$vLic.Controls.Add($lblLicDesc)

$txtClave = New-Object System.Windows.Forms.TextBox
$txtClave.Location = New-Object System.Drawing.Point(24, 65)
$txtClave.Size = New-Object System.Drawing.Size(390, 32)
$txtClave.BackColor = $ColConsola
$txtClave.ForeColor = $ColCian
$txtClave.BorderStyle = "FixedSingle"
$txtClave.Font = New-Object System.Drawing.Font("Consolas", 11)
$vLic.Controls.Add($txtClave)

$btnCheckLic = New-Object System.Windows.Forms.Button
$btnCheckLic.Text = "CONSULTAR ESTADO"
$btnCheckLic.Location = New-Object System.Drawing.Point(24, 118)
$btnCheckLic.Size = New-Object System.Drawing.Size(210, 42)
$btnCheckLic.BackColor = $ColFondo
$btnCheckLic.ForeColor = $ColCian
$btnCheckLic.FlatStyle = "Flat"
$btnCheckLic.FlatAppearance.BorderColor = $ColCian
$btnCheckLic.Font = New-Object System.Drawing.Font("Consolas", 9.5, [System.Drawing.FontStyle]::Bold)
$btnCheckLic.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnCheckLic.Add_Click({ Consultar-LicenciaOficial })
$vLic.Controls.Add($btnCheckLic)

$btnActLic = New-Object System.Windows.Forms.Button
$btnActLic.Text = "ACTIVAR CLAVE ORIGINAL"
$btnActLic.Location = New-Object System.Drawing.Point(250, 118)
$btnActLic.Size = New-Object System.Drawing.Size(230, 42)
$btnActLic.BackColor = $ColFondo
$btnActLic.ForeColor = $ColVerde
$btnActLic.FlatStyle = "Flat"
$btnActLic.FlatAppearance.BorderColor = $ColVerde
$btnActLic.Font = New-Object System.Drawing.Font("Consolas", 9.5, [System.Drawing.FontStyle]::Bold)
$btnActLic.Cursor = [System.Windows.Forms.Cursors]::Hand
$btnActLic.Add_Click({ Activar-ClaveOriginal -Clave $txtClave.Text.Trim().ToUpper() })
$vLic.Controls.Add($btnActLic)

$txtLog = New-Object System.Windows.Forms.TextBox
$txtLog.Multiline = $true
$txtLog.ScrollBars = "Vertical"
$txtLog.ReadOnly = $true
$txtLog.Location = New-Object System.Drawing.Point(16, 448)
$txtLog.Size = New-Object System.Drawing.Size(888, 194)
$txtLog.BackColor = $ColConsola
$txtLog.ForeColor = $ColVerde
$txtLog.BorderStyle = "FixedSingle"
$txtLog.Font = New-Object System.Drawing.Font("Consolas", 9.5)
$form.Controls.Add($txtLog)

$script:pulso = $false
$timerPulso = New-Object System.Windows.Forms.Timer
$timerPulso.Interval = 900
$timerPulso.Add_Tick({
    $script:pulso = -not $script:pulso
    $lblEstadoPulso.ForeColor = if ($script:pulso) { $ColCian } else { $ColVerde }
})
$timerPulso.Start()

Mostrar-Vista -ClaveVista "limpieza"
Escribir-Log "NEXUS // CLEANER OS v2.1 inicializado. Descargas y carpetas personales excluidas."

[void]$form.ShowDialog()
