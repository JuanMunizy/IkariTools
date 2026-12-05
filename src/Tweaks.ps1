# Catalogo de ajustes. Level: 1 seguro, 2 equilibrado, 3 agressivo.
# IncludeInPreset=false deixa o item fora dos presets automaticos.

$script:Tweaks = @(
    [pscustomobject]@{
        Id = 'power-ultimate'; Name = 'Plano de energia Ultimate Performance'; Category = 'Performance'
        Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
        Description = 'Ativa o plano de energia de maximo desempenho e guarda o GUID do plano anterior.'
        Apply = { Enable-UltimatePerformancePlan }
        Undo = { Restore-PowerPlan }
    },
    [pscustomobject]@{
        Id = 'visualfx'; Name = 'Efeitos visuais: melhor desempenho'; Category = 'Performance'
        Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
        Description = 'Define VisualFXSetting=2 e remove animacoes/transparencia do Explorer.'
        Apply = {
            Set-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' 'VisualFXSetting' 2
            Set-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0
            Set-RegValue 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' '0' 'String'
        }
        Undo = {
            Restore-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' 'VisualFXSetting'
            Restore-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency'
            Restore-RegValue 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate'
        }
    },
    [pscustomobject]@{
        Id = 'listview'; Name = 'Sombras e selecao de lista'; Category = 'Performance'
        Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
        Description = 'Desliga TaskbarAnimations, ListviewAlphaSelect e ListviewShadow.'
        Apply = {
            $path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
            Set-RegValue $path 'TaskbarAnimations' 0
            Set-RegValue $path 'ListviewAlphaSelect' 0
            Set-RegValue $path 'ListviewShadow' 0
        }
        Undo = {
            $path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
            Restore-RegValue $path 'TaskbarAnimations'
            Restore-RegValue $path 'ListviewAlphaSelect'
            Restore-RegValue $path 'ListviewShadow'
        }
    },
    [pscustomobject]@{
        Id = 'menu-delay'; Name = 'Menu Iniciar sem atraso'; Category = 'Performance'
        Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
        Description = 'MenuShowDelay=0 e StartupDelayInMSec=0 para resposta mais imediata.'
        Apply = {
            Set-RegValue 'HKCU:\Control Panel\Desktop' 'MenuShowDelay' '0' 'String'
            Set-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize' 'StartupDelayInMSec' 0
        }
        Undo = {
            Restore-RegValue 'HKCU:\Control Panel\Desktop' 'MenuShowDelay'
            Restore-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize' 'StartupDelayInMSec'
        }
    },
    [pscustomobject]@{
        Id = 'gamedvr'; Name = 'Game DVR / gravacao em segundo plano'; Category = 'Performance'
        Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
        Description = 'Desativa GameDVR e AppCapture, que consomem CPU/GPU em jogos.'
        Apply = {
            Set-RegValue 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0
            Set-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0
        }
        Undo = {
            Restore-RegValue 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled'
            Restore-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled'
        }
    },
    [pscustomobject]@{
        Id = 'background-apps'; Name = 'Apps em segundo plano'; Category = 'Performance'
        Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
        Description = 'Impede apps da Store de rodar em segundo plano para o usuario atual.'
        Apply = { Set-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' 'GlobalUserDisabled' 1 }
        Undo = { Restore-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' 'GlobalUserDisabled' }
    },
    [pscustomobject]@{
        Id = 'priority-separation'; Name = 'Prioridade de primeiro plano'; Category = 'Performance'
        Risk = 'Medio'; Level = 2; IncludeInPreset = $true
        Description = 'Win32PrioritySeparation=26: mais CPU para o app em primeiro plano. Requer Admin.'
        Apply = { Set-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' 'Win32PrioritySeparation' 26 }
        Undo = { Restore-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' 'Win32PrioritySeparation' }
    },
    [pscustomobject]@{
        Id = 'power-throttling'; Name = 'Desligar Power Throttling'; Category = 'Performance'
        Risk = 'Medio'; Level = 2; IncludeInPreset = $true
        Description = 'PowerThrottlingOff=1 evita que o Windows limite CPU de apps em segundo plano.'
        Apply = { Set-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' 'PowerThrottlingOff' 1 }
        Undo = { Restore-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' 'PowerThrottlingOff' }
    },
    [pscustomobject]@{
        Id = 'network-throttling'; Name = 'Remover throttling de rede multimidia'; Category = 'Rede'
        Risk = 'Medio'; Level = 2; IncludeInPreset = $true
        Description = 'NetworkThrottlingIndex=0xFFFFFFFF para reduzir limitacao de rede em jogos/streaming.'
        Apply = { Set-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'NetworkThrottlingIndex' -1 }
        Undo = { Restore-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'NetworkThrottlingIndex' }
    },
    [pscustomobject]@{
        Id = 'system-responsiveness'; Name = 'Resposta multimidia'; Category = 'Performance'
        Risk = 'Medio'; Level = 2; IncludeInPreset = $true
        Description = 'SystemResponsiveness=10 prioriza o app em primeiro plano sobre tarefas de fundo.'
        Apply = { Set-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'SystemResponsiveness' 10 }
        Undo = { Restore-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'SystemResponsiveness' }
    },
    [pscustomobject]@{
        Id = 'diagtrack'; Name = 'Servico de telemetria (DiagTrack)'; Category = 'Servicos'
        Risk = 'Medio'; Level = 2; IncludeInPreset = $true
        Description = 'Desativa o servico de telemetria/Experiencias do Usuario.'
        Apply = { Set-ServiceState 'DiagTrack' 'Disabled' }
        Undo = { Restore-ServiceState 'DiagTrack' }
    },
    [pscustomobject]@{
        Id = 'telemetry-tasks'; Name = 'Tarefas agendadas de telemetria'; Category = 'Servicos'
        Risk = 'Medio'; Level = 2; IncludeInPreset = $true
        Description = 'Desativa tarefas de compatibilidade, CEIP e feedback.'
        Apply = {
            Disable-ScheduledTaskSafe '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser'
            Disable-ScheduledTaskSafe '\Microsoft\Windows\Application Experience\ProgramDataUpdater'
            Disable-ScheduledTaskSafe '\Microsoft\Windows\Customer Experience Improvement Program\Consolidator'
            Disable-ScheduledTaskSafe '\Microsoft\Windows\Feedback\Siuf\DmClient'
            Disable-ScheduledTaskSafe '\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload'
        }
        Undo = {
            Restore-ScheduledTaskState '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser'
            Restore-ScheduledTaskState '\Microsoft\Windows\Application Experience\ProgramDataUpdater'
            Restore-ScheduledTaskState '\Microsoft\Windows\Customer Experience Improvement Program\Consolidator'
            Restore-ScheduledTaskState '\Microsoft\Windows\Feedback\Siuf\DmClient'
            Restore-ScheduledTaskState '\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload'
        }
    },
    [pscustomobject]@{
        Id = 'sysmain'; Name = 'Servico SysMain (Superfetch)'; Category = 'Servicos'
        Risk = 'Alto'; Level = 3; IncludeInPreset = $true
        Description = 'Desativa prefetch/Superfetch. Pode reduzir RAM/CPU em segundo plano; em HDD pode piorar.'
        Apply = { Set-ServiceState 'SysMain' 'Disabled' }
        Undo = { Restore-ServiceState 'SysMain' }
    },
    [pscustomobject]@{
        Id = 'wsearch'; Name = 'Indexacao do Windows Search'; Category = 'Servicos'
        Risk = 'Alto'; Level = 3; IncludeInPreset = $true
        Description = 'Desativa WSearch. A busca do menu Iniciar deixa de indexar arquivos.'
        Apply = { Set-ServiceState 'WSearch' 'Disabled' }
        Undo = { Restore-ServiceState 'WSearch' }
    },
    [pscustomobject]@{
        Id = 'spooler'; Name = 'Servico de impressao (Spooler)'; Category = 'Servicos'
        Risk = 'Alto'; Level = 3; IncludeInPreset = $false
        Description = 'Desativa Spooler. So use se NAO imprimir neste PC.'
        Apply = { Set-ServiceState 'Spooler' 'Disabled' }
        Undo = { Restore-ServiceState 'Spooler' }
    },
    [pscustomobject]@{
        Id = 'gpu-scheduling'; Name = 'Agendamento de GPU por hardware'; Category = 'Performance'
        Risk = 'Alto'; Level = 3; IncludeInPreset = $true
        Description = 'HwSchMode=2. Exige reiniciar; em drivers antigos pode causar instabilidade.'
        Apply = { Set-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2 }
        Undo = { Restore-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' }
    },
    [pscustomobject]@{
        Id = 'hibernate-off'; Name = 'Desligar hibernacao'; Category = 'Performance'
        Risk = 'Alto'; Level = 3; IncludeInPreset = $false
        Description = 'powercfg /hibernate off libera disco e desativa Inicializacao Rapida.'
        Apply = { powercfg /hibernate off | Out-Null }
        Undo = { powercfg /hibernate on | Out-Null }
    },
    [pscustomobject]@{
        Id = 'delivery-optimization'; Name = 'Delivery Optimization sem P2P'; Category = 'Rede'
        Risk = 'Baixo'; Level = 2; IncludeInPreset = $true
        Description = 'DODownloadMode=0 evita upload de atualizacoes para outros PCs.'
        Apply = { Set-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Config' 'DODownloadMode' 0 }
        Undo = { Restore-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Config' 'DODownloadMode' }
    },
    [pscustomobject]@{
        Id = 'dns-flush'; Name = 'Limpar cache DNS'; Category = 'Rede'
        Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
        Description = 'Executa ipconfig /flushdns. Nao altera servidores DNS.'
        Apply = { ipconfig /flushdns | Out-Null; Write-Log 'cache DNS limpo' 'OK' }
        Undo = { }
    },
    [pscustomobject]@{
        Id = 'advertising-id'; Name = 'ID de publicidade'; Category = 'Privacidade'
        Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
        Description = 'Desativa o ID de publicidade do Windows.'
        Apply = { Set-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0 }
        Undo = { Restore-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' }
    },
    [pscustomobject]@{
        Id = 'activity-history'; Name = 'Historico de atividades'; Category = 'Privacidade'
        Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
        Description = 'Impede publicacao/upload do historico de atividades.'
        Apply = {
            $path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy'
            Set-RegValue $path 'PublishUserActivities' 0
            Set-RegValue $path 'UploadUserActivities' 0
        }
        Undo = {
            $path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy'
            Restore-RegValue $path 'PublishUserActivities'
            Restore-RegValue $path 'UploadUserActivities'
        }
    },
    [pscustomobject]@{
        Id = 'tips-suggestions'; Name = 'Dicas e sugestoes do Windows'; Category = 'Privacidade'
        Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
        Description = 'Remove sugestoes, dicas e conteudo promocional do menu Iniciar.'
        Apply = {
            $path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
            Set-RegValue $path 'SoftLandingEnabled' 0
            Set-RegValue $path 'SubscribedContent-338389Enabled' 0
            Set-RegValue $path 'SystemPaneSuggestionsEnabled' 0
        }
        Undo = {
            $path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
            Restore-RegValue $path 'SoftLandingEnabled'
            Restore-RegValue $path 'SubscribedContent-338389Enabled'
            Restore-RegValue $path 'SystemPaneSuggestionsEnabled'
        }
    },
    [pscustomobject]@{
        Id = 'feedback'; Name = 'Solicitacoes de feedback'; Category = 'Privacidade'
        Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
        Description = 'NumberOfSIUFInPeriod=0 reduz pedidos de feedback.'
        Apply = { Set-RegValue 'HKCU:\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 0 }
        Undo = { Restore-RegValue 'HKCU:\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' }
    },
    [pscustomobject]@{
        Id = 'temp-cleanup'; Name = 'Limpar arquivos temporarios'; Category = 'Limpeza'
        Risk = 'Medio'; Level = 1; IncludeInPreset = $false
        Description = 'Remove itens de %TEMP% e C:\Windows\Temp. Sem undo; arquivos em uso sao ignorados.'
        Apply = { Invoke-TempCleanup }
        Undo = { }
    },
    [pscustomobject]@{
        Id = 'recycle-bin'; Name = 'Esvaziar lixeira'; Category = 'Limpeza'
        Risk = 'Medio'; Level = 1; IncludeInPreset = $false
        Description = 'Esvazia a lixeira. Sem undo.'
        Apply = { Clear-RecycleBinSafe }
        Undo = { }
    }
)
