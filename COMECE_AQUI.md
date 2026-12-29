# Comece aqui

Primeira vez por aqui? Calma, você não precisa entender o projeto inteiro para ver ele funcionando. São três níveis. Cada um funciona sozinho, e você para no que quiser. Os outros documentos do projeto estão em inglês.

| Nível | Tempo | Precisa de | O que você vê |
|---|---|---|---|
| 1. Entender pela tela | 5 min | Só o navegador | O que a receita faz e por que ela para quando algo falha |
| 2. Rodar os testes | 5 min | Só Python | 137 verificações passando no seu computador |
| 3. Abrir no CODESYS | 30 min ou mais | Windows e CODESYS, que é gratuito | A tela de operação funcionando em simulação |

## Nível 1. Entender pela tela

O reator mistura dois reagentes, e a reação solta calor. Se o calor sair do controle, a temperatura dispara. A receita tem seis fases: carregar o solvente, carregar o reagente A, aquecer, reagir, resfriar e descarregar.

![Tela de operação durante a dosagem do reagente B](docs/images/operator-screen-dosing.png)

Três ideias explicam quase tudo:

- **O reagente B entra devagar.** Ele reage conforme chega, então fechar uma válvula corta a fonte de calor.
- **Segurar não é desligar tudo.** Numa falha, as alimentações param, mas a agitação e o controle de temperatura continuam, porque o que já está dentro ainda reage.
- **Sensor de temperatura com defeito significa resfriar ao máximo,** e não aquecer.

## Nível 2. Rodar os testes

1. Instale o Python 3.10 ou mais novo em [python.org](https://www.python.org/downloads/). No Windows, marque a opção "Add python.exe to PATH" na instalação.
2. Baixe o projeto. Quem usa Git faz `git clone https://github.com/MandyFreire/batch-reactor-control.git`. Quem não usa clica em **Code** e depois em **Download ZIP** aqui no GitHub, e descompacta.
3. Abra um terminal dentro da pasta do projeto e rode:

   ```
   python tools/run_tests.py
   ```

Em menos de um minuto aparece uma linha `PASS` por verificação e, no fim, `137 passed, 0 failed`. Não precisa instalar nenhuma biblioteca.

**O que acabou de acontecer.** Um pequeno interpretador em Python leu o código do CLP, em Texto Estruturado, e executou a lógica contra um processo simulado. Os testes provocam falhas, dão comandos fora de hora e conferem, entre outras coisas, que vapor e água fria nunca entram juntos.

**Quer ver um teste falhar?** Rode `python tools/mutation_check.py`. Ele coloca defeitos de propósito no código, um de cada vez, e confere se os testes percebem. Leva alguns minutos, porque repete os testes para cada defeito.

## Nível 3. Abrir no CODESYS

1. Instale o CODESYS 3.5 pelo [site oficial](https://www.codesys.com/). O projeto foi montado no 3.5 SP22 Patch 6.
2. Siga a linha de comando que está no topo de [`tools/codesys_import.py`](tools/codesys_import.py), trocando o nome do perfil e o caminho da pasta pelos seus. O script cria o projeto a partir de `src/`, desenha a tela e compila.
3. Abra o projeto criado na pasta `build/`, ligue **Online > Simulation**, abra `OperatorScreen`, faça o login e inicie.

## Deu ruim?

| Sintoma | O que fazer |
|---|---|
| `python` não é reconhecido | No Windows, use `py` no lugar de `python`, ou reinstale marcando "Add python.exe to PATH". No Mac e no Linux, use `python3` |
| "can't open file 'tools/run_tests.py'" | O terminal não está na pasta do projeto. Entre nela com `cd` e tente de novo |
| O CODESYS reclama do perfil | O nome em `--profile` precisa ser igual ao da sua instalação, incluindo a versão |

## Por onde seguir

- [README.md](README.md), a visão geral e os blocos que formam o programa
- [Especificação](docs/specification.md), com a receita, os intertravamentos e as decisões de projeto
- [Relatório de testes](docs/test-report.md), com o que foi testado, onde, e o que ficou de fora
- [`src/control/FB_PhaseReact.st`](src/control/FB_PhaseReact.st), a fase de reação, uma boa porta de entrada no código
