# Внешние модели: grok-bots vs Hermes

Дата сверки: 7 декабря 2026, America/Los_Angeles.  
Источники: приватный репозиторий `GeniusBotsLab/grok-bots` (ветка `main`, коммит `08983f3`), живой конфиг ВМ `hermes-lab-nous` (Hermes Agent v0.23.6), документация и код `~/.hermes/hermes-agent` (только чтение).  
Секреты (ключи, токены) в этот файл не входят: только имена переменных, публичные эндпоинты и пути.

**Итог одной строкой.** Для контура «код / Terra–Luna» паттерн тот же: Hermes уже ходит на тот же OpenAI-совместимый шлюз `https://app.neuromedia.cloud/v1`, что и Программист, с теми же двумя моделями (`gpt-5.6-terra`, `gpt-6-luna`). Это не другой API. Чтобы внешний GPT-5 работал «как обычно», нужно донастроить роль ревьюера, режим Responses, потолок параллелизма ≤ 10 и вспомогательные модели — **не** подключать чужие провайдеры как запас. Отдельный контур исследования GPTP (`gpt-5-6`, до 30 потоков, `rd` / лимитер) на ВМ не настроен и устроен иначе.

Ботов и ВМ в этой работе не меняли: только база и сравнение.

---

## 1. Как в grok-bots вызывают внешние модели

В связке Grok-ботов два **непересекающихся** контура. Их нельзя смешивать (явное правило: `HANDOFF.md`, `docs/state/2026-11-26.md`, `bots/programmer/README.md`).

### 1.1. Контур Программиста / Terra–Luna (Neuromedia)

Шлюз OpenAI-совместимый: `https://app.neuromedia.cloud/v1`.

| Роль | Модель по умолчанию | Назначение |
|---|---|---|
| Кодер (основная) | `gpt-5.6-terra` | Код, правки, сводки и расчёты «как обычно» для команды |
| Ревьюер | `gpt-6-luna` | Независимое ревью; клиент сознательно выбирает модель, отличную от кодера |

Переменные (имена; значения не приводятся):

- `PROGRAMMER_LLM_API_KEY` — обязательный ключ (Bearer). Шаблон: `bots/programmer/.env.example`. На боксе имя лежит в `/home/box/.secrets/terra.env`.
- `PROGRAMMER_LLM_BASE_URL` — необязателен, по умолчанию `https://app.neuromedia.cloud/v1`.
- `PROGRAMMER_LLM_MODEL` — по умолчанию `gpt-5.6-terra`.
- `PROGRAMMER_LLM_REVIEWER_MODEL` — по умолчанию `gpt-6-luna`.
- `PROG_LLM_STREAM` — стриминг, по умолчанию включён (`1`).
- `PROG_LLM_PARALLEL` / `PROG_LLM_PARALLEL_MAX` — клиентский пул (в коде по умолчанию 16 / 24).
- `PROG_PRICES_JSON` — необязательные цены.

В правилах AllIN (`bots/allin/settings/RULES.md`) также назван секрет `TERRA_API_KEY` (не печатать). Рабочее имя ключа в шаблоне и на боксе — `PROGRAMMER_LLM_API_KEY`.

Клиенты и CLI:

- `bots/programmer/scripts/prog_llm.py` — простой клиент, только `POST /chat/completions`.
- `bots/programmer/scripts/progorch/llm.py` и `progorch/config.py` — основной клиент оркестратора: `api_mode: auto`, зонд `POST /responses`, при поддержке — Responses (`reasoning.effort`), иначе chat completions (`reasoning_effort`).
- `bots/programmer/scripts/bin/prog`, пакет `progorch/` — цикл «план → N кодеров Terra → локальные проверки → ревью Luna → правки Terra».
- На боксе: `/home/box/tools/programmer/prog_llm.py`, `/home/box/.local/bin/prog`.
- `reasoning_effort` по умолчанию: `medium`.
- HTTP 429 / 5xx: повтор с `Retry-After`, AIMD (потолок параллелизма делится пополам, потом медленно растёт), общая пауза клиента.

Операционный потолок Terra: **максимум 10 параллельных потоков** (`bots/allin/settings/RULES.md`). Отдельного слот-лимитера, как у GPTP, для Terra нет. В навыке `gptp-heavy-offload` для сводок на Terra указано ещё жёстче: 2–3 потока, при 429/503 снижать. Если Terra недоступна — остановиться и доложить, не подменять своими токенами.

### 1.2. Контур Апорта / GPTP (исследование)

Другой хост и другая модель. Это не Neuromedia и не `gpt-5.6-terra`.

- Модель по умолчанию: `gpt-5-6` (`news/lib/gptp.py`, `news/config.yaml`). Не путать с `gpt-5.6-terra`.
- Транспорт: `POST {base}/v1/chat/completions` (и картинки `POST /v1/images/generations` в навыке).
- Адрес по шаблону Апорта `/workspace/Aport/.env.example`: переменные `GPTP_BASE_URL` / `GPTP_BASE`, значение по умолчанию в шаблоне — `http://167.235.101.57:8790`. В git grok-bots ключей нет; клиент новостей умеет взять адрес и ключ через `RD_KEY_PROVIDER` (по умолчанию `/workspace/Aport/_deploy/local_key_provider.py:load`).

Переменные (имена; шаблон `/workspace/Aport/_deploy/env.sh.example`, также `docs/state/2026-11-26.md`):

- `GPTP_API_KEY`, `GPTP_BASE_URL`, `GPTP_BASE`
- `RD_BOT`, `GPTP_BOT`
- `GPTP_MAX_PARALLEL`, `RD_LOCAL_MAX_PAR`, `GPTP_MAX_PAR`
- `RD_HOME`, опционально `RD_RESEARCH_DIR`, `RD_FALLBACK`
- На боксе ключ обычно ждут в `/home/box/.secrets/gptp.env` (в git нет).

Лимитер бокса: `/home/box/gptp/gptp_slot.py`, квоты `/home/box/gptp/quotas.json`.

- Общий потолок ключа: **30** параллельных потоков.
- Апорт: гарантия 20, потолок 30 (может брать свободные solo).
- Остальные боты (`solo`): доля 10, max 10, без займа сверх.
- При HTTP 429 потолок временно делится пополам (`on_429.factor: 0.5`), затем восстанавливается после успешных вызовов.
- CLI статуса: `gptp-slots`.

Скрипты и навыки (в репо grok-bots — копии общей библиотеки):

- Навык `gptp-heavy-offload` — когда звать внешний GPTP.
- Навык `aport-rd-orchestrator` — CLI `rd`: `/workspace/Aport/orchestrator/research_dept` (`rd run`, `rd goal`, `rd daemon`, режимы `quick|standard|deep|dept`).
- Навык `gptp-verified-research` — верификация фактов.
- Клиент новостей: `news/lib/gptp.py` (ретраи 5 / 20 / 60 с при ошибке, `lease.report_429()`).
- Набор вызовов на боксе: `/home/box/tools/gptp/gptp_kit.py`.

Правило AllIN: GPTP до 30 потоков; если недоступен — остановиться и доложить, не подменять токенами.

### 1.3. Маршрутизация «что на какую модель»

| Задача | Куда |
|---|---|
| Код, патчи, цикл Программиста | Terra (`gpt-5.6-terra`) через `prog` / `progorch` |
| Ревью кода Программиста | Luna (`gpt-6-luna`) |
| Поиск, открытие страниц, тяжёлое исследование, отдел `rd` | GPTP (`gpt-5-6`), до 30 потоков |
| Сводки / сведение / расчёты после GPTP | Terra, 2–3 потока (`gptp-heavy-offload`) |
| Голос meet-voice | отдельный контур: `MEET_VOICE_LLM_*` (не разбирался как основной «внешний GPT-5») |

---

## 2. Что уже стоит на hermes-lab-nous (только чтение)

Версия: Hermes Agent v0.23.6. Конфиг: `~/.hermes/config.yaml` (`_config_version: 56`). Ключ: `~/.hermes/.env`, переменная `NEUROMEDIA_API_KEY` (значение не приводится). Документация возможностей: `~/.hermes/hermes-agent/cli-config.yaml.example`, `website/docs/integrations/providers.md`, `hermes_cli/config_defaults.py`, `hermes_cli/fallback_config.py`.

### 2.1. Текущая живая конфигурация модели

```yaml
model:
  default: "gpt-5.6-terra"
  provider: "custom:neuromedia"
  base_url: ""          # пусто: берётся из блока providers
providers:
  neuromedia:
    api: https://app.neuromedia.cloud/v1
    key_env: NEUROMEDIA_API_KEY
```

Живой запрос `GET https://app.neuromedia.cloud/v1/models` (ключ читался внутри команды, не печатался): HTTP 200, две модели — `gpt-5.6-terra` и `gpt-6-luna` (`owned_by=gpt`). Это тот же каталог, что объявлен в Программисте (`models_available`).

Живой зонд `POST /v1/responses` с `model=gpt-5.6-terra`, `input=ping`, `store=false`: HTTP 200, `object=response`, `status=completed`. Шлюз поддерживает OpenAI Responses, не только chat completions.

Другие фактически выставленные поля (остальное — дефолты примера):

| Параметр | Сейчас на ВМ | Смысл |
|---|---|---|
| `agent.reasoning_effort` | `medium` | Совпадает с дефолтом Программиста |
| `agent.max_turns` | `500` | Конечный потолок ходов |
| `agent.service_tier` | пусто | Fast/priority не включён |
| `agent.api_max_retries` | не задан | Дефолт Hermes: 3 |
| `fallback_providers` | нет (дефолт `[]`) | Цепочки запасных провайдеров нет |
| `auxiliary` | не задан | Авто: OpenRouter / Nous / Gemini Flash, иначе main |
| `delegation.model` / `provider` | не заданы | Субагенты наследуют родителя (`gpt-5.6-terra`) |
| `delegation.max_iterations` | `250` | Только это поле задано явно |
| `delegation.max_concurrent_children` | не задан | Дефолт **10** |
| `max_concurrent_sessions` | `null` | **Без потолка** сессий |
| `streaming.enabled` | `false` | У Программиста стрим по умолчанию включён |
| `providers.neuromedia.api_mode` | не задан | Автодетект по URL; для кастомного хоста часто будет chat completions |

В `.env` ВМ нет `OPENROUTER_API_KEY`, `NOUS_API_KEY`, `GOOGLE_API_KEY` / `GEMINI_API_KEY` — только имена служебных и `NEUROMEDIA_API_KEY` (+ Telegram). Вспомогательные задачи с `provider: auto` не имеют «дешёвого Gemini» и должны откатываться на основной эндпоинт либо молча деградировать.

### 2.2. Что Hermes умеет из коробки (для этой задачи)

- **Провайдеры.** Именованный custom-блок (`providers.<name>` + `model.provider: custom:<name>`), `key_env`, `api` / `base_url`, опционально `api_mode` (`chat_completions` | `codex_responses` | `anthropic_messages`), `extra_headers`, `extra_body`.
- **Fallback.** Верхнеуровневый список `fallback_providers:` (или интерактивно `hermes fallback`). Срабатывает при 429, 5xx, сбоях авторизации. Запись может указать `provider: custom:neuromedia` и унаследовать `api_mode`. Для субагентов — отдельно `delegation.fallback_providers` (`[]` отключает наследование).
- **Вспомогательные модели** (`auxiliary:`): vision, web_extract, compression, title_generation и др. Каждой паре можно задать `provider` + `model` + `reasoning_effort`. Пин на кастомный провайдер в документации помечен как experimental; значение `main` значит «тот же провайдер, что у основной модели».
- **Делегирование.** `delegation.model` / `provider` / `reasoning_effort` / `api_mode` / `max_concurrent_children` (дефолт 10). Без пина дети берут модель родителя.
- **Reasoning.** `agent.reasoning_effort` и `agent.reasoning_overrides` (пер-модель). Уже `medium`.
- **Ретраи / параллелизм.** `agent.api_max_retries` (дефолт 3), `fallback.min_switch_reset_seconds`, `max_concurrent_sessions` (сейчас без лимита), `auxiliary.*.max_concurrency`. Отдельного слот-лимитера «Terra ≤ 10 на всю ВМ» нет.
- **Responses vs chat.** Поле `api_mode` / синоним `transport`. Автодетект по hostname/пути; для неизвестного кастомного URL надёжнее задать явно. Для Neuromedia зонд показал, что Responses жив.

---

## 3. Сравнение и что донастроить (не применялось)

### 3.1. Тот же паттерн или другой?

**Контур Terra–Luna — тот же паттерн, уже почти включён.** Один OpenAI-совместимый шлюз Neuromedia, те же две модели, тот же уровень reasoning (`medium`). Разница не в «другом GPT-5», а в обвязке:

- Имя ключа другое: в grok-bots `PROGRAMMER_LLM_API_KEY`, в Hermes `NEUROMEDIA_API_KEY`. Эндпоинт один.
- У Программиста есть явное разделение кодер / ревьюер и клиент с `api_mode: auto` + зонд `/responses`. В Hermes одна default-модель (`terra`), `api_mode` не закреплён, ревьюер Luna не назначен.
- Параллелизм: в команде жёсткое правило Terra ≤ 10; у Hermes сессии не ограничены, дети по дефолту до 10, общего слот-лимитера нет.
- Стриминг у Hermes выключен, у Программиста включён.
- Fallback на другие облака в grok-bots **запрещён** правилом «terra/GPTP упали — стоп, не подменять токенами». В Hermes цепочка пуста — так и должно оставаться относительно OpenRouter/Anthropic/и т.п.

**Контур GPTP — другой паттерн.** Другой хост, модель `gpt-5-6`, общий слот-лимитер бокса, CLI `rd` / `gptp_kit`. На `hermes-lab-nous` этого провайдера нет. «Исследовательский GPT-5 как обычно» с этой ВМ сам по себе не заработает, пока не появится второй именованный провайдер и/или вызов `rd` с бокса (ботов сейчас не настраиваем).

### 3.2. Рекомендуемые правки только в конфиге Hermes (черновик, не вносить без «да»)

Ниже — конкретные изменения `~/.hermes/config.yaml` / `.env`, без применения.

1. **Закрепить провод Responses** у уже существующего провайдера, потому что `/v1/responses` на шлюзе отвечает 200:

   ```yaml
   providers:
     neuromedia:
       api: https://app.neuromedia.cloud/v1
       key_env: NEUROMEDIA_API_KEY
       api_mode: codex_responses
   ```

   Если после включения сломаются tool calls — откатиться на `chat_completions` (Программист это умеет). Не менять `model.default: gpt-5.6-terra`.

2. **`agent.reasoning_effort: medium` оставить** — уже как у Программиста. При желании — `reasoning_overrides` только точечно, не глобально на `high`.

3. **Ревьюер Luna.** В Hermes нет роли reviewer как в `progorch`. Практичные варианты, не трогая ботов: вызывать тяжёлое ревью с `--model gpt-6-luna`; либо (позже, отдельным решением) второй профиль Hermes с `model.default: gpt-6-luna`. Не ставить Luna основной моделью агента — у команды основная для кода и сводок это Terra.

4. **Потолок параллелизма Terra ≤ 10** (правило AllIN). Имеет смысл явно выставить, например:

   ```yaml
   max_concurrent_sessions: 10
   delegation:
     max_iterations: 250
     max_concurrent_children: 10
     # model не пинить на «дешёвый flash»: детей оставить на terra (наследование)
   ```

   Даже это не гарантирует ≤ 10 запросов к шлюзу, если сессия плюс дети плюс auxiliary идут вместе. Отдельный слот-лимитер, как `/home/box/gptp`, в Hermes не встроен — при нагрузке следить вручную и не поднимать `max_concurrent_children` выше 10.

5. **Fallback.** Не добавлять OpenRouter / Anthropic / «свои» ключи. Если нужен запас внутри того же шлюза (Terra 429 → Luna на том же `custom:neuromedia`) — это единственный согласованный с правилами вариант, и только после «да»:

   ```yaml
   fallback_providers:
     - provider: custom:neuromedia
       model: gpt-6-luna
   ```

   Для детей то же через `delegation.fallback_providers`, либо `[]`, чтобы не наследовать молча. Если упал весь Neuromedia — не переключаться на другой биллинг, остановиться и доложить.

6. **Вспомогательные модели.** Сейчас `auxiliary` не задан, ключей OpenRouter/Gemini на ВМ нет. Чтобы сжатие, заголовки и (если понадобится) vision не уезжали «в авто» в никуда, точечно привязать к main/Neuromedia, например сжатие на Luna (дешевле по смыслу ревьюера, та же сеть):

   ```yaml
   auxiliary:
     compression:
       provider: main
       model: gpt-6-luna
       reasoning_effort: low
     title_generation:
       provider: main
       model: gpt-6-luna
       reasoning_effort: none
   ```

   Документация Hermes помечает кастомные aux-провайдеры как experimental — проверять на одной сессии.

7. **Стриминг.** Подумать о `streaming.enabled: true` (как у Программиста и как дефолт Hermes для проверки «живости» субагентов), если tool calls по Responses в стриме ведут себя корректно. Сейчас выключен — возможно, сознательно для Telegram; не включать вслепую.

8. **GPTP** в этот заход не подключать. Это другой контур. Если позже понадобится «как обычно для исследований», это отдельное решение: второй `providers.*` на `GPTP_BASE_URL` + `GPTP_API_KEY` (имена), модель `gpt-5-6`, `api_mode: chat_completions`, и внешний лимитер 30 — либо по-прежнему оркестрация через `rd` с бокса. На маленькой ВМ (1 CPU, 2 GB) держать сам `rd`/30 потоков, скорее всего, не стоит.

9. **Ключи.** Не класть значения в git и не дублировать `PROGRAMMER_LLM_API_KEY` в YAML. На ВМ уже используется `NEUROMEDIA_API_KEY`. Имена не смешивать с `GPTP_API_KEY`.

---

## 4. Пути-источники

### grok-bots (`GeniusBotsLab/grok-bots`, `main` @ `08983f3`)

- `HANDOFF.md`, `docs/state/2026-11-26.md` — два контура, имена переменных, запрет смешивать.
- `bots/allin/settings/RULES.md` — Terra ≤ 10, GPTP ≤ 30, стоп при недоступности.
- `bots/programmer/.env.example`, `bots/programmer/README.md`
- `bots/programmer/scripts/prog_llm.py`
- `bots/programmer/scripts/progorch/{config,llm,roles,pipeline,cli,secrets}.py`
- `bots/programmer/scripts/bin/prog`
- `news/lib/gptp.py`, `news/config.yaml`, `news/README.md`
- Навыки (копии библиотеки, смотрели экземпляр Апорта): `bots/aport/skills/gptp-heavy-offload/SKILL.md`, `aport-rd-orchestrator/SKILL.md`, `gptp-verified-research/SKILL.md`

Вне репо, но на них ссылаются документы команды (только имена и пути): `/workspace/Aport/_deploy/env.sh.example`, `/workspace/Aport/.env.example`, `/workspace/Aport/orchestrator/research_dept`, `/home/box/gptp/`, `/home/box/tools/programmer/`, `/home/box/.secrets/terra.env`.

### Hermes (ВМ, только чтение)

- `~/.hermes/config.yaml`, имена в `~/.hermes/.env`
- `~/.hermes/hermes-agent/cli-config.yaml.example`
- `~/.hermes/hermes-agent/website/docs/integrations/providers.md` (раздел Fallback Providers)
- `~/.hermes/hermes-agent/hermes_cli/config_defaults.py`, `hermes_cli/fallback_config.py`
