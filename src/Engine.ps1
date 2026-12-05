# Motor de aplicacao, presets e restauracao.

function Get-TweakById {
    param([string]$Id)
    return $script:Tweaks | Where-Object { $_.Id -eq $Id } | Select-Object -First 1
}

function Get-PresetIds {
    param([ValidateSet('Safe', 'Balanced', 'Extreme')][string]$Preset)
    $maxLevel = switch ($Preset) {
        'Safe' { 1 }
        'Balanced' { 2 }
        'Extreme' { 3 }
    }
    return @($script:Tweaks | Where-Object {
        $_.Level -le $maxLevel -and $_.IncludeInPreset -ne $false
    } | ForEach-Object { $_.Id })
}

function Invoke-Tweaks {
    param(
        [string[]]$Ids,
        [ValidateSet('Safe', 'Balanced', 'Extreme')][string]$Preset,
        [switch]$DryRun
    )

    if ($Preset) {
        $Ids = Get-PresetIds -Preset $Preset
    }
    if ($null -eq $Ids -or $Ids.Count -eq 0) {
        throw 'Nenhum ajuste selecionado.'
    }

    $ok = 0
    $fail = 0
    foreach ($id in $Ids) {
        $tweak = Get-TweakById -Id $id
        if ($null -eq $tweak) {
            Write-Log "ajuste desconhecido: $id" 'WARN'
            $fail++
            continue
        }

        if ($DryRun) {
            Write-Log "[dry-run] aplicaria: $($tweak.Name)" 'INFO'
            $ok++
            continue
        }

        Write-Log "aplicando: $($tweak.Name)" 'INFO'
        try {
            & $tweak.Apply
            Write-Log "ok: $($tweak.Name)" 'OK'
            $ok++
        }
        catch {
            Write-Log "falhou: $($tweak.Name) -> $($_.Exception.Message)" 'ERROR'
            $fail++
        }
    }

    Write-Log "resumo: $ok ok, $fail falhas" $(if ($fail -gt 0) { 'WARN' } else { 'OK' })
    return [pscustomobject]@{ Applied = $ok; Failed = $fail; DryRun = [bool]$DryRun }
}

function Undo-Tweaks {
    param([string[]]$Ids)
    foreach ($id in $Ids) {
        $tweak = Get-TweakById -Id $id
        if ($null -eq $tweak) { continue }
        Write-Log "revertendo: $($tweak.Name)" 'INFO'
        try {
            & $tweak.Undo
            Write-Log "revertido: $($tweak.Name)" 'OK'
        }
        catch {
            Write-Log "falha ao reverter $($tweak.Name): $($_.Exception.Message)" 'WARN'
        }
    }
}

function Restore-All {
    if ($null -eq $script:State) { Initialize-State }

    $registryCount = $script:State.registry.Count
    $serviceCount = $script:State.services.Count
    $taskCount = $script:State.tasks.Count
    $powerCount = $script:State.power.Count

    if (($registryCount + $serviceCount + $taskCount + $powerCount) -eq 0) {
        Write-Log 'nada para restaurar: nenhum backup registrado' 'WARN'
        return
    }

    Write-Log "restaurando: $registryCount registro(s), $serviceCount servico(s), $taskCount tarefa(s), $powerCount energia" 'INFO'

    Restore-PowerPlan

    foreach ($name in @($script:State.services.Keys)) {
        Restore-ServiceState -Name $name
    }
    foreach ($taskPath in @($script:State.tasks.Keys)) {
        Restore-ScheduledTaskState -TaskPath $taskPath
    }
    foreach ($key in @($script:State.registry.Keys)) {
        $backup = $script:State.registry[$key]
        if ($null -ne $backup) {
            Restore-RegValue -Path $backup.Path -Name $backup.Name
        }
    }

    Save-State
    Write-Log 'restauracao concluida' 'OK'
}

function Show-TweakList {
    $script:Tweaks |
        Select-Object Id, Name, Category, Risk, Level, IncludeInPreset |
        Format-Table -AutoSize
}

function Show-Status {
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $isAdmin = Test-IsAdmin
    $reg = if ($script:State) { $script:State.registry.Count } else { 0 }
    $svc = if ($script:State) { $script:State.services.Count } else { 0 }
    $tsk = if ($script:State) { $script:State.tasks.Count } else { 0 }

    Write-Host 'Ikari Tools - status' -ForegroundColor Cyan
    Write-Host ("Windows : {0} {1}" -f $os.Caption, $os.Version)
    Write-Host ("Admin   : {0}" -f $(if ($isAdmin) { 'SIM' } else { 'NAO (alguns ajustes vao falhar)' }))
    Write-Host ("Backup  : {0} registro(s), {1} servico(s), {2} tarefa(s)" -f $reg, $svc, $tsk)
    Write-Host ("Estado  : {0}" -f $script:StatePath)
    Write-Host ("Log     : {0}" -f $script:LogPath)
}
