# nmagent: что есть у Hermes Agent v0.23.6 из коробки

> **Примечание от 7 декабря 2026.** Рекомендации этого документа о внешних провайдерах памяти **отменены решением Князя**: память только локальная (SQLite + FTS5 + локальная векторная база). Актуально: [docs/07-local-memory.md](../docs/07-local-memory.md), [docs/05-memory-research.md](../docs/05-memory-research.md). Упоминания внешних провайдеров ниже — исторические.



Проверено только чтением на виртуалке `hermes-lab-nous` 7 декабря 2026 (America/Los_Angeles). Ботов и профилей не создавал, конфиг и службы не менял, секреты не печатал.

Источник правды: установленный тег `v0.23.6` (коммит `a6d60eda2aa6`, CLI сообщает `Hermes Agent v0.23.6 (2026.9.24)`), код в `~/.hermes/hermes-agent`, `~/.hermes/SOUL.md`, `config.yaml` (только ключи, значения-секреты скрыты), `--help`. План `/workspace/hermes-migration-plan.md` использован как черновик и ниже либо подтверждён, либо уточнён.

На машине: 1 ядро, ≈1,9 ГиБ RAM, swap нет; свободно около 1,1 ГиБ. Шлюз `hermes-gateway.service` работает с 09:13 по тихоокеанскому времени, занимает ≈415 МиБ. Профиль один — `default`, модель `gpt-5.6-terra`, провайдер `custom:neuromedia`. Платформа шлюза — Telegram. Папка `~/.hermes/profiles/` отсутствует. Каталог `memories/` пуст. Доска `kanban.db` уже создана ранее. Cron-задач: 0.

## 1. Создание агентов (профили) и шлюз

**Проверено**

- Профиль — изолированный агент: свой `config.yaml`, `.env`, `SOUL.md`, скиллы, память, история сессий.
- Команда: `hermes profile create <имя> [--clone-from SOURCE] [--description "…"]`. Описание нужно канбан-декомпозеру, чтобы раздавать задачи по роли, а не только по имени.
- Клон копирует конфиг, `.env`, `SOUL.md` и скиллы; токены Telegram и allowlist по умолчанию не копируются (`--clone-channels` копирует каналы, но два профиля с одним токеном конфликтуют).
- Один процесс шлюза может обслуживать все профили: ключ `gateway.multiplex_profiles`. На этой ВМ значение **true** (и так по умолчанию в `config_defaults.py`).
- `hermes gateway list` сейчас показывает только `default` (running). Команда `hermes gateway migrate` как раз сводит отдельные шлюзы профилей к одному на хост.
- Документация Telegram по группам до сих пор приводит пример `hermes -p <профиль> gateway start` (по шлюзу на профиль). На 2 ГиБ RAM несколько отдельных шлюзов не влезут; для nmagent опираемся на мультиплекс и отдельно проверяем групповую маршрутизацию в этом режиме.

## 2. Общение между агентами

### `message_agent` — личные сообщения бот-боту

**Проверено по коду** (`tools/message_agent_tool.py`, `bots/roster_probe.py`, вызов из `agent/turn_context.py`). Раньше в плане стояло «не проверено, появится ли инструмент в Telegram».

Инструмент **не входит ни в один обычный toolset**. Схема подмешивается только если одновременно верно:

1. заголовок сессии равен `Bot Chat`;
2. установка в Bot Mode: хотя бы у одного профиля в `profile.yaml` есть блок `ui_meta['hermes-bots']` (`is_bot_mode_managed`).

Иначе вызов возвращает ошибку: «only available in a Bot Mode 'Bot Chat' session» или «This install is not Bot-Mode-managed».

На этой ВМ каталога профилей нет, признака Bot Mode у `default` нет → **в текущих Telegram-сессиях `message_agent` не отдаётся модели**. Bot Mode обычно включается плагином Desktop «Hermes Bots». Есть намёк в коде, что канонический Bot Chat можно «передать» (`/handoff`) в messaging-канал и сохранить заголовок; на ВМ это не запускалось.

Доставка — fire-and-forget: ответ приходит позже уведомлением, не в том же вызове. Можно указать до 8 адресатов через запятую.

### Hosted rooms — комнаты на шлюзе

**Проверено частично (код и CLI, без создания комнаты).**

- Команд `hermes room` / `hermes rooms` **нет**.
- В коде v0.23.6 комнаты есть: `gateway/hosted_rooms.py`, драйвер, discussion, Python-API `create_room(...)`. Жёсткий лимит членов в коде — `MAX_MEMBERS = 128`. Ранее в плане фигурировало «до 6 участников» как часть Desktop; в исходниках v0.23.6 такого потолка не найдено (возможно, ограничение интерфейса Desktop, не ядра).
- Создание идёт через RPC/сервис шлюза (`gateway/session_hosted_service.py`, `session_group_controls.py`). В комментариях путь завязан на локальный/Desktop-клиент шлюза (`probe_hosted_room` — «older Desktop clients»). Отдельного headless-CLI нет.
- **Не проверялось запуском:** можно ли создать комнату на этой ВМ без Desktop, одним скриптом к `create_room`. Состояние не менял.

### `hermes peer dm`

**Проверено по `--help`.** Это бот-бот между **разными машинами/шлюзами**. Пиру нужен `api_server` и ключ в `.env`. На этой ВМ пиров нет. Для команды на одной виртуалке это не основной канал.

### Группа Telegram как общий чат ботов

**Проверено по документации v0.23.6** (`website/docs/user-guide/messaging/telegram.md`).

Гермес умеет работать в группах Telegram: privacy mode, `require_mention`, `exclusive_bot_mentions` (по умолчанию включён), `bots_require_mention` против циклов, `gateway.bot_loop_guard` (на этой ВМ включён: окно 300 с, 20 событий, cooldown 600 с, `max_hops: 4`, `bot_replies_expect_reply: false`). Есть раздел «несколько ботов Гермеса в одной группе»: каждому профилю — свой токен, упоминание адресует только названных ботов. Это не hosted room, но это рабочий канал «чаты между ботами», который не требует Desktop.

### Kanban — надёжный канал без Desktop

**Проверено.** CLI полный: `init`, `create`, `assign`, `swarm` (исполнители → проверяющий → сборщик), `decompose`, комментарии, зависимости, dispatch.

Ключ диспетчера, который раньше был «не проверен по точному имени»:

- **`kanban.dispatch_in_gateway`** — встраивать диспетчер в процесс шлюза. По умолчанию `true`. На этой ВМ `hermes config get` возвращает `true`.
- Переопределение средой: `HERMES_KANBAN_DISPATCH_IN_GATEWAY`.
- Рядом: `kanban.notify_in_gateway` (уведомления), `dispatch_interval_seconds` (по умолчанию 60), `dispatch_profiles`, `orchestrator_profile`, `default_assignee`.
- Документация: на одной доске должен работать **один** диспетчер; у остальных профилей/шлюзов ставят `dispatch_in_gateway: false`, иначе гонка за задачами. При одном мультиплексном шлюзе диспетчер держим у координатора (AllIN).
- `hermes kanban daemon` помечен как устаревший: диспетчер живёт в шлюзе.

## 3. Память

**Проверено** (дефолты в `config_defaults.py` и живой `config.yaml` совпадают).

- Встроенная память: `MEMORY.md` — лимит **`memory.memory_char_limit` = 2200** символов; `USER.md` — **`memory.user_char_limit` = 1375**. Файлы инжектятся в system prompt на старте сессии. Автокомпакта нет: при переполнении инструмент памяти возвращает ошибку, агент должен сам сократить записи.
- На этой ВМ `memory.memory_enabled: true`, `user_profile_enabled: true`, но файлов в `~/.hermes/memories/` ещё нет.
- Внешний провайдер: ключ **`memory.provider`**. Сейчас пустой — только встроенная память. Одновременно активен только один внешний провайдер; встроенные файлы при этом остаются.
- Каталог провайдеров (команда `hermes memory setup`, документация `memory-providers.md`): **honcho, hindsight, supermemory, mem0, openviking, holographic**. Установка: `hermes plugins install <имя>`, затем `hermes memory setup`.
- Поиск по сессиям: инструмент **`session_search`**, индекс **FTS5** в `state.db` (на диске есть `state.db.fts_rebuild.lock`). Это полнотекстовый поиск по истории, не семантический поиск по эмбеддингам. Чужие профили, A2A, hosted rooms, cron и messaging в выдачу чужого профиля не смешиваются.
- Общей памяти между профилями из коробки нет: у каждого профиля свой store.

## 4. Оркестрация

**Проверено.** Ключ конкурентности, который в плане был «имя не проверено»:

- **`delegation.max_concurrent_children`** — потолок параллельных подагентов у одного родителя. По умолчанию **10**. На этой ВМ значение 10 (не переопределено). Для 2 ГиБ RAM в плане rightly советовали 2–3.
- **`delegation.max_spawn_depth`**: на ВМ **1** (дети не плодят своих детей).
- **`delegation.orchestrator_enabled`**: **true**.
- Рядом: `delegation.gateway_mode` (`auto` / `inline` / `background`), `oneshot_max_children` (по умолчанию 2).
- Между ботами: `kanban create --assignee`, `kanban swarm`, `kanban decompose` (маршрутизация по `hermes profile describe`).
- Расписание: `hermes cron` (create / pause / resume / tick). Планировщик крутится внутри шлюза. Сейчас задач нет.
- Аварийная остановка: `hermes pause` / `hermes resume` — стопит cron, kanban dispatch и новые ходы шлюза.

## 5. Согласования и доступ

**Проверено по конфигу и документации Telegram.**

- Шлюз: `gateway.allow_all_users: false` — чужие в личку не пускаются (allowlist).
- В группах отдельные списки отправителей и chat id (`group_allow_from`, `group_allowed_chats`); в документы не выносил значения.
- Опасные команды в Telegram спрашивают «yes/no» (Exec Approval).
- Инструмент `clarify` рисует кнопки в Telegram.
- CLI `hermes approvals` — разбор истории в предложения для allowlist.
- Правило команды «наружу и в prod только после „да“» живёт в `SOUL.md` профиля, не как отдельный системный флаг Гермеса.

## 6. Сводка: было «не проверено» — стало

| Вопрос | Статус |
|---|---|
| Отдаётся ли `message_agent` в обычной Telegram-сессии шлюза? | **Нет**, пока сессия не `Bot Chat` и установка не Bot-Mode-managed. На этой ВМ сейчас не отдаётся. |
| Можно ли создать hosted room без Desktop, командой CLI? | **CLI нет.** Python/RPC API есть. Запуском не проверял. |
| Ключ диспетчера kanban | **`kanban.dispatch_in_gateway`** (дефолт и текущее значение: true). |
| Ключ лимита подагентов | **`delegation.max_concurrent_children`** (дефолт и текущее значение: 10). |
| Мультиплекс шлюза | **`gateway.multiplex_profiles: true`** на этой ВМ. |
| Лимиты памяти | 2200 / 1375, провайдер не выбран. |
| `session_search` / FTS5 | Есть из коробки. |
| Группа Telegram на несколько ботов | Описана в официальных доках; на этой ВМ не настраивалась. |
