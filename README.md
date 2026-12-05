# Otimiza10

Utilitário **original** de otimização para Windows 10, em PowerShell + WinForms.
Inspirado na ideia de ferramentas como o WinUtil do Chris Titus, mas sem copiar
código e com foco em **backup e reversão**.

## O que ele faz

- GUI com categorias, busca, descrição e nível de risco de cada ajuste.
- Presets **Seguro**, **Equilibrado** e **Extremo**.
- Aplica ajustes de performance, privacidade, serviços, rede e limpeza.
- Salva o estado anterior em `state.json` antes de alterar.
- Restaura tudo com um clique/botão.
- Gera log em `logs/` e permite escolher se cria ponto de restauração antes.
- Modo CLI para automação e testes.
- Opção de executável `.exe` gerado localmente (sem instalar nada).

## Requisitos

- Windows 10 (testado no 19045).
- PowerShell 5.1 (já vem no Windows).
- Administrador para ajustes em `HKLM` e serviços. A GUI pede elevação via UAC.
- Sem instalação, sem dependências externas.
- Para gerar o `.exe`: .NET Framework 4.x (já vem no Windows 10).

## Como usar

### Executável (recomendado)

Rode uma vez:

```powershell
powershell -ExecutionPolicy Bypass -File tools\Build-Exe.ps1
```

Isso gera:

```
dist\Otimiza10.exe
```

Dê duplo clique. O Windows vai pedir **UAC** (o programa precisa de admin para
`HKLM` e serviços). Os scripts são extraídos para
`%LOCALAPPDATA%\Otimiza10\app`, onde também ficam `state.json`, `logs` e
`backups` — assim o backup sobrevive a atualizações do `.exe`.

> O `.exe` é um launcher nativo que roda o PowerShell embutido. Por não ser
> assinado digitalmente, o SmartScreen/antivírus pode avisar na primeira
> execução. O código-fonte está todo em `Otimiza10.ps1` e `src\`.

### Direto pelo PowerShell

Duplo clique em `Executar.cmd` ou:

```powershell
powershell -ExecutionPolicy Bypass -File Otimiza10.ps1
```

Na GUI:

1. Escolha uma categoria à esquerda ou digite na busca.
2. Marque os ajustes ou clique em um preset.
3. Escolha se quer criar ponto de restauração antes de aplicar.
4. Clique em **Aplicar selecionados**.
5. Para voltar atrás, clique em **Restaurar tudo**.

### CLI

```powershell
# listar ajustes
powershell -ExecutionPolicy Bypass -File Otimiza10.ps1 -Mode List -NoElevate

# status
powershell -ExecutionPolicy Bypass -File Otimiza10.ps1 -Mode Status -NoElevate

# simular preset seguro (não altera nada)
powershell -ExecutionPolicy Bypass -File Otimiza10.ps1 -Mode Apply -Preset Safe -DryRun -NoElevate

# aplicar preset equilibrado (pede UAC)
powershell -ExecutionPolicy Bypass -File Otimiza10.ps1 -Mode Apply -Preset Balanced

# aplicar um ajuste específico
powershell -ExecutionPolicy Bypass -File Otimiza10.ps1 -Mode Apply -Tweak visualfx

# restaurar tudo
powershell -ExecutionPolicy Bypass -File Otimiza10.ps1 -Mode Restore
```

## Presets

| Preset | Nível | Inclui |
|---|---:|---|
| Seguro | 1 | energia, visual, GameDVR, privacidade básica, DNS |
| Equilibrado | ≤2 | + prioridade, Power Throttling, telemetria, rede |
| Extremo | ≤3 | + SysMain, WSearch, GPU scheduling (exige reiniciar) |

Itens de risco alto e sem reversão (limpeza de temp, lixeira, Spooler,
hibernação) **não entram** nos presets automáticos. Spooler e hibernação ficam
fora até do Extremo por padrão.

## Segurança

- **Não** desativa Windows Defender, firewall, UAC, Windows Update ou
  isolamento de núcleo.
- Serviços e tarefas são registrados antes de desativar; **Restaurar tudo**
  devolve o estado anterior.
- `state.json` é a fonte da reversão. Faça backup dele se quiser guardar o
  histórico.
- Ajustes de registro em `HKCU` funcionam sem Admin; `HKLM` e serviços exigem
  elevação.
- Ponto de restauração é tentado, mas pode falhar se o System Restore estiver
  desligado ou se já houve um ponto nas últimas 24 h.
- Limpeza de temporários/lixeira **não tem undo**.
- Depois de aplicar, reinicie para GPU scheduling e mudanças de serviço.

Veja `docs/SEGURANCA.md` para os riscos por categoria.

## Estrutura

```
otimiza10/
├─ Otimiza10.ps1          # entrada, elevação, CLI
├─ Executar.cmd           # atalho para abrir a GUI
├─ src/
│  ├─ Common.ps1          # log, backup, helpers de registro/serviço/tarefa
│  ├─ Tweaks.ps1          # catálogo de ajustes
│  ├─ Engine.ps1          # presets, aplicar, restaurar, status
│  └─ Gui.ps1             # interface WinForms
├─ tools/
│  └─ Build-Exe.ps1       # gera dist\Otimiza10.exe com o csc do Windows
├─ tests/
│  ├─ Test-Parser.ps1     # valida sintaxe de todos os .ps1
│  ├─ Test-Core.ps1       # testa backup/restore e presets
│  └─ Test-Gui.ps1        # testa filtro de categorias/busca sem abrir a GUI
├─ dist/                  # Otimiza10.exe gerado (ignorado no git)
├─ docs/SEGURANCA.md
├─ logs/                  # gerado em runtime (ignorado no git)
├─ backups/               # reservado para exportações
└─ state.json             # gerado em runtime (ignorado no git)
```

## Testes

```powershell
powershell -ExecutionPolicy Bypass -File tests\Test-Parser.ps1
powershell -ExecutionPolicy Bypass -File tests\Test-Core.ps1
powershell -ExecutionPolicy Bypass -File tests\Test-Gui.ps1
```

`Test-Core` usa uma chave descartável em `HKCU:\Software\Otimiza10Test` e um
`state.json` temporário no `%TEMP%`; nada do sistema fica alterado. `Test-Gui`
monta uma grade descartável e valida filtro por categoria e seleção por preset.

## Adicionar um ajuste

Em `src/Tweaks.ps1`, adicione um objeto com `Apply` e `Undo`:

```powershell
[pscustomobject]@{
    Id = 'meu-ajuste'; Name = 'Meu ajuste'; Category = 'Performance'
    Risk = 'Baixo'; Level = 1; IncludeInPreset = $true
    Description = 'O que faz e o risco.'
    Apply = { Set-RegValue 'HKCU:\...' 'Nome' 1 }
    Undo  = { Restore-RegValue 'HKCU:\...' 'Nome' }
}
```

Use os helpers de `Common.ps1` para que o backup/reversão funcione.

## Licença e escopo

MIT para o código deste projeto. Não afiliado à Microsoft, Nintendo, Chris
Titus ou WinUtil. Use por sua conta e risco; leia `docs/SEGURANCA.md`.
