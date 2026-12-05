# Desenvolvimento

Este documento é para quem vai alterar o Ikari Tools. O usuário final não precisa
de nada aqui: ele apenas executa o instalador.

## Arquitetura

| Arquivo | Papel |
|---|---|
| `IkariTools.ps1` | Entrada do app: elevação e modos internos |
| `src\Common.ps1` | Log, estado, backup e helpers de registro/serviço/tarefa |
| `src\Tweaks.ps1` | Catálogo de ajustes (`Apply` / `Undo`) |
| `src\Engine.ps1` | Presets, aplicar, restaurar e status |
| `src\Gui.ps1` | Interface WinForms |
| `installer\IkariTools.nsi` | Script do instalador NSIS |
| `tools\Build-Exe.ps1` | Gera `dist\IkariTools.exe` (launcher C# + scripts embutidos) |
| `tools\Build-Installer.ps1` | Gera `dist\IkariTools-Setup-1.1.0.exe` |
| `tools\New-Icon.ps1` | Gera `assets\ikaritools.ico` |
| `assets\ikaritools.ico` | Ícone compartilhado (app e instalador) |

O `IkariTools.exe` é um launcher C# (win-exe, sem console) que embute os `.ps1`
como recursos, extrai em `%LOCALAPPDATA%\IkariTools\app` e inicia o PowerShell
escondido. O instalador NSIS copia esse exe e cria atalhos, desinstalador e a
entrada em Aplicativos e recursos.

## Build

Pré-requisitos: Windows 10 com .NET Framework 4.x (já vem). O NSIS é baixado
automaticamente na primeira execução para `tools\nsis`.

```powershell
# app + instalador
powershell -ExecutionPolicy Bypass -File tools\Build-Installer.ps1 -RebuildApp

# somente o app
powershell -ExecutionPolicy Bypass -File tools\Build-Exe.ps1

# somente o instalador (usa o app já gerado)
powershell -ExecutionPolicy Bypass -File tools\Build-Installer.ps1 -SkipApp
```

Saídas:

```
dist\IkariTools.exe
dist\IkariTools-Setup-1.1.0.exe
```

`dist/`, `tools/nsis/` e `tools/buildtools/` são ignorados pelo git.

## Testes

```powershell
powershell -ExecutionPolicy Bypass -File tests\Test-Parser.ps1
powershell -ExecutionPolicy Bypass -File tests\Test-Core.ps1
powershell -ExecutionPolicy Bypass -File tests\Test-Gui.ps1
```

- `Test-Parser`: valida a sintaxe de todos os `.ps1`.
- `Test-Core`: testa backup/restauração em `HKCU` e resolução de presets.
- `Test-Gui`: monta uma grade descartável e valida filtro por categoria,
  busca e seleção por preset, sem abrir a janela.

## Modos internos (depuração)

O app sempre abre a GUI quando iniciado normalmente. Os modos abaixo existem
apenas para manutenção:

```powershell
powershell -ExecutionPolicy Bypass -File IkariTools.ps1 -Mode List -NoElevate
powershell -ExecutionPolicy Bypass -File IkariTools.ps1 -Mode Status -NoElevate
powershell -ExecutionPolicy Bypass -File IkariTools.ps1 -Mode Apply -Preset Safe -DryRun -NoElevate
powershell -ExecutionPolicy Bypass -File IkariTools.ps1 -Mode Restore
```

`-DryRun` não altera nada. Sem `-DryRun`, os ajustes são aplicados de verdade
e exigem elevação para `HKLM`/serviços.

## Adicionar um ajuste

Em `src\Tweaks.ps1`:

```powershell
[pscustomobject]@{
    Id = 'meu-ajuste'; Name = 'Meu ajuste'; Category = 'Performance'
    Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
    Description = 'O que faz e o risco.'
    Apply = { Set-RegValue 'HKCU:\...' 'Nome' 1 }
    Undo  = { Restore-RegValue 'HKCU:\...' 'Nome' }
}
```

Use os helpers de `Common.ps1` para que o backup/reversão funcione. Se o ajuste
não tiver undo (ex.: limpeza), use `Undo = { }` e deixe fora dos presets com
`IncludeInPreset = $false`.

## Cuidados na GUI (PowerShell 5.1)

- Handlers criados com `.GetNewClosure()` **não** enxergam variáveis
  `$script:`; capture referências locais antes (ex.: `$grid`, `$selectedState`)
  ou chame funções que acessem o escopo do script.
- Evite dois controles na mesma célula de um `TableLayoutPanel`: o WinForms
  empurra as linhas seguintes.
- Ao reconstruir linhas do `DataGridView`, resetar
  `FirstDisplayedScrollingRowIndex` para 0.
- A grade usa `MinimumWidth` nas colunas para não truncar “Performance”.

## Assinatura de código

O instalador e o app não são assinados. Em distribuição pública, assinar com um
certificado de code signing reduz avisos do SmartScreen. O instalador NSIS
suporta assinatura via `SignTool` (`!finalize`), e o `.exe` pode ser assinado
com `signtool sign`.
