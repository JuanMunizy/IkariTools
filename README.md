# Ikari Tools

<p align="center">
  <img src="assets/ikari-tools.png" alt="Ikari Tools" width="360">
</p>

Aplicativo **instalável** para Windows 10, com interface gráfica, presets de
otimização, backup automático e restauração.

Não é um programa de terminal: você instala, abre pelo Menu Iniciar e usa tudo
por janelas e botões.

## Instalação

Execute o instalador:

```
dist\IkariTools-Setup-1.1.0.exe
```

O assistente instala o programa **para o seu usuário** (sem exigir
administrador para instalar) em:

```
%LOCALAPPDATA%\Programs\IkariTools
```

Ele cria:

- atalho no **Menu Iniciar** (pasta Ikari Tools);
- atalho opcional na **Área de Trabalho**;
- entrada em **Aplicativos e recursos** (Configurações → Aplicativos);
- desinstalador próprio.

Ao abrir o Ikari Tools, o Windows pede **administrador (UAC)**. Isso é
necessário porque alguns ajustes alteram serviços e o registro do sistema
(`HKLM`).

## Como usar

1. Abra o Ikari Tools pelo Menu Iniciar ou pelo atalho da Área de Trabalho.
2. Escolha uma categoria à esquerda ou use a busca.
3. Marque os ajustes ou clique em um preset (**Seguro**, **Equilibrado** ou
   **Extremo**).
4. Deixe marcada a opção **Criar ponto de restauração antes de aplicar** se
   quiser uma proteção extra.
5. Clique em **Aplicar selecionados** e confirme.
6. Se algo não ficar como esperado, clique em **Restaurar tudo**.

O painel de log no rodapé mostra o que foi feito. O link **Abrir pasta** leva
aos logs e ao backup.

## Onde ficam os arquivos

| O quê | Caminho |
|---|---|
| Programa instalado | `%LOCALAPPDATA%\Programs\IkariTools` |
| Backup, logs e estado | `%LOCALAPPDATA%\IkariTools\app` |
| Atalhos | Menu Iniciar e Área de Trabalho |

O arquivo `state.json` é o que permite desfazer os ajustes. Não apague essa
pasta se quiser manter o histórico de restauração.

## Desinstalar

Você pode desinstalar de duas formas:

- **Configurações → Aplicativos → Aplicativos e recursos → Ikari Tools →
  Desinstalar**; ou
- **Menu Iniciar → Ikari Tools → Desinstalar Ikari Tools**.

O desinstalador remove o programa e os atalhos. Ele também pergunta se você
quer apagar os backups e logs em `%LOCALAPPDATA%\IkariTools`.

## Presets

| Preset | Nível | Inclui |
|---|---:|---|
| Seguro | 1 | energia, visual, GameDVR, privacidade básica, DNS |
| Equilibrado | ≤2 | + prioridade, Power Throttling, telemetria, rede |
| Extremo | ≤3 | + SysMain, WSearch, GPU scheduling (exige reiniciar) |

Ajustes de risco alto e sem reversão (limpeza de temporários, lixeira, Spooler,
hibernação) **não entram** nos presets automáticos. Spooler e hibernação ficam
fora até do Extremo por padrão.

## Segurança

- **Não** desativa Windows Defender, firewall, UAC, Windows Update ou
  isolamento de núcleo.
- Antes de alterar, o estado anterior é gravado em `state.json`.
- **Restaurar tudo** devolve registro, serviços, tarefas e plano de energia.
- O ponto de restauração é opcional e pode falhar se o System Restore estiver
  desligado ou se já houver um ponto nas últimas 24 h.
- Limpeza de temporários e lixeira **não têm desfazer**.
- Alguns ajustes (GPU scheduling e serviços) exigem reiniciar.

Veja `docs/SEGURANCA.md` para os riscos por categoria.

## Requisitos

- Windows 10 (testado no 19045).
- Nenhuma instalação extra: usa o PowerShell e o .NET que já vêm no Windows.
- Permissão de administrador (UAC) para aplicar ajustes de sistema.

## Estrutura do projeto

```
ikari-tools/
├─ installer/              # script do instalador (NSIS)
├─ assets/                 # ícone do aplicativo
├─ src/                    # motor e interface
│  ├─ Common.ps1
│  ├─ Tweaks.ps1
│  ├─ Engine.ps1
│  └─ Gui.ps1
├─ IkariTools.ps1          # arquivo executado pelo aplicativo
├─ tests/                  # testes automatizados
├─ tools/                  # build do app, instalador e ícone
├─ docs/                   # segurança e desenvolvimento
├─ dist/                   # instalador e executável gerados
└─ LICENSE
```

O conteúdo de `dist/` é gerado e não é versionado.

## Desenvolvimento

Instruções de build, testes e arquitetura ficam em
[`docs/DESENVOLVIMENTO.md`](docs/DESENVOLVIMENTO.md).

## Licença e escopo

MIT para o código deste projeto. Não afiliado à Microsoft, Nintendo, Chris
Titus ou WinUtil. Use por sua conta e risco; leia `docs/SEGURANCA.md`.
