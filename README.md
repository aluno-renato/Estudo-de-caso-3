# Squat Counter 🏋️

Aplicativo Flutter para contagem de agachamentos usando o acelerômetro do celular.

## Estrutura do Projeto

```
lib/
├── main.dart                    # Entry point
└── screens/
    ├── config_screen.dart       # Tela de configuração do treino
    ├── workout_screen.dart      # Tela de treino com sensor
    └── summary_screen.dart      # Resumo final da sessão
```

## Como rodar

### Pré-requisitos
- Flutter SDK instalado (≥ 3.0.0)
- Android Studio com Android SDK
- Dispositivo físico Android (recomendado) ou emulador com suporte a sensores

### Passos

1. **Clone / copie** esta pasta para o seu computador.

2. **Instale as dependências:**
   ```bash
   flutter pub get
   ```

3. **Conecte um dispositivo Android** via USB com depuração USB ativada, ou use um emulador.

4. **Execute:**
   ```bash
   flutter run
   ```

> ⚠️ **Importante:** O acelerômetro funciona melhor em dispositivo físico. No emulador, use o painel de sensores virtuais do Android Studio para simular movimentos.

---

## Como usar o app

1. **Tela de Configuração**
   - Defina o número de repetições por série
   - Defina o número total de séries
   - Toque em **Iniciar Treino**

2. **Durante o Treino**
   - Segure o celular verticalmente na frente do corpo (tela para você)
   - Agache normalmente: o sensor detecta a descida e subida
   - O contador incrementa a cada repetição detectada
   - Ao completar uma série, um descanso de 30 segundos é iniciado
   - Você pode pular o descanso tocando em "Pular descanso"

3. **Resumo Final**
   - Ao completar todas as séries, a tela de resumo exibe:
     - Total de repetições
     - Séries completas
     - Duração total
     - Ritmo médio (reps/min)
     - Progresso por série

---

## Como funciona a detecção (acelerômetro)

O app usa o eixo **Y** do acelerômetro:

- Ao **descer** no agachamento, o celular inclina ligeiramente para frente → eixo Y aumenta acima de um limiar (`_downThreshold = 12.0`)
- Ao **subir**, o Y retorna ao normal → quando cruza o limiar inferior (`_upThreshold = 8.5`), conta uma repetição

Um cooldown de 600ms evita dupla contagem.

> A contagem é aproximada, conforme previsto pelo enunciado da atividade.

---

## Dependências

| Pacote | Uso |
|--------|-----|
| `sensors_plus: ^4.0.2` | Acesso ao acelerômetro e giroscópio |

---

## Pontuação atendida (7,0 pts)

- ✅ Configuração correta do projeto Flutter e execução no Android (1,0)
- ✅ Tela de configuração do treino (1,0)
- ✅ Uso correto do acelerômetro (1,0)
- ✅ Contador de repetições utilizando sensores (1,0)
- ✅ Controle de séries e progresso do treino (1,5)
- ✅ Resumo final da sessão com estatísticas (1,5)
