# Segurança e riscos

O Ikari Tools tenta ser agressivo sem sacrificar segurança básica. Ainda assim,
"extremo" significa mudanças que podem afetar funcionalidades.

## O que nunca é alterado

- Windows Defender / antivírus.
- Firewall do Windows.
- UAC.
- Windows Update e políticas de atualização.
- Isolamento de núcleo / Memory Integrity.
- BitLocker, TPM ou Secure Boot.
- Drivers, BIOS e firmware.

## Backup e reversão

Antes de cada alteração, o aplicativo registra em `state.json` (na pasta
`%LOCALAPPDATA%\IkariTools\app`):

- valor antigo de cada registro;
- tipo do valor;
- estado e tipo de inicialização de cada serviço;
- estado de cada tarefa agendada;
- plano de energia anterior.

**Restaurar tudo** percorre esses registros e tenta voltar ao estado original.
Se um serviço não existir mais ou uma política bloquear a mudança, o log mostra
um aviso e continua os outros itens.

## Riscos por ajuste

| Ajuste | Risco | Efeito colateral possível |
|---|---|---|
| Ultimate Performance | Baixo | mais consumo de energia/calor |
| Efeitos visuais | Baixo | interface menos "bonita" |
| GameDVR | Baixo | gravação/overlay do Xbox desligados |
| Prioridade de primeiro plano | Médio | apps de fundo menos responsivos |
| Power Throttling off | Médio | maior consumo em notebooks |
| Telemetria (DiagTrack) | Médio | diagnóstico da Microsoft limitado |
| Rede multimídia | Médio | comportamento de rede diferente em jogos |
| SysMain | Alto | em HDD pode piorar carregamento |
| WSearch | Alto | busca do menu Iniciar sem indexação |
| GPU scheduling | Alto | exige reiniciar; driver antigo pode instabilizar |
| Spooler | Alto | impressoras param (fora dos presets) |
| Hibernação off | Alto | perde Inicialização Rápida (fora dos presets) |
| Limpar temp | Médio | sem undo; arquivos em uso são ignorados |
| Esvaziar lixeira | Médio | sem undo |

## Limpeza

`temp-cleanup` e `recycle-bin` não têm undo. Eles ficam fora dos presets e
precisam ser marcados manualmente. Feche programas antes de limpar `%TEMP%`.

## Ponto de restauração

O aplicativo tenta criar um ponto antes de aplicar quando a opção **Criar ponto
de restauração antes de aplicar** está marcada (padrão). Se você desmarcar, o
backup em `state.json` continua sendo feito. O ponto pode falhar se:

- o System Restore estiver desativado;
- já existir um ponto criado nas últimas 24 horas;
- a proteção do disco estiver sem espaço.

O log informa o resultado, mas a aplicação continua mesmo se o ponto falhar.
Se quiser garantia total, crie um ponto manualmente antes.

## Recomendação

1. Instale e abra o Ikari Tools.
2. Aplique o preset Seguro.
3. Reinicie e observe alguns dias.
4. Só então use o Equilibrado/Extremo.
5. Anote o que mudou e use **Restaurar tudo** se algo quebrar.

## Desinstalação

O desinstalador remove o programa e os atalhos. Ele pergunta se os backups,
logs e configurações em `%LOCALAPPDATA%\IkariTools` também devem ser apagados.
Se você quiser manter a possibilidade de restaurar ajustes depois de
reinstalar, responda que **não**.
