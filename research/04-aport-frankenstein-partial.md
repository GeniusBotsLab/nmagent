> Импортировано из рабочих материалов Апорта без смысловых правок. Названия отвергнутых внешних провайдеров памяти заменены на «[внешний провайдер]». Статус автора: «частично»; цифры из статей **не сверены**.

# Франкенштейн: Hermes + ElizaOS + Letta + OpenClaw

**Статус: частично** (пауза 7 декабря 2026, ~09:53 America/Los_Angeles). GPTP 20/20 и terra-сборка уже были завершены до паузы; новых вызовов после паузы не было. Раздел провайдеров памяти сокращён редакционно по решению Князя (только локальная память). Глубокое исследование памяти — отдельно, здесь не продолжалось. Checkpoint: `/workspace/frankenstein-hermes-research/CHECKPOINT.txt`.


**Дата:** 7 декабря 2026, America/Los_Angeles  
**Метод:** GPTP 20/20, terra, локальная проверка URL/путей через `curl` + `gh`. После сборки раздел памяти сокращён редакционно по решению Князя (внешние провайдеры отвергнуты; новых раундов GPTP/terra не было). Детали профилей Hermes, Kanban, `delegate_task`, `MEMORY.md` и пограничного режима ВМ — в `/workspace/hermes-grokbots-research.md`. Глубокое исследование локальной памяти ведётся отдельно и здесь не дублируется.

## Сводка

- Базой остаётся один runtime Hermes v0.23.6 и один multiplexing gateway.
- Из ElizaOS переносить character manifests, модель комнат и детерминированный ingress, но не второй runtime.
- Из Letta переносить паттерн именованных memory blocks в существующий файловый слой памяти Hermes.
- Из OpenClaw переносить routing bindings, изоляцию профилей, ACL, pre-dispatch и bot-loop protection.
- Память только локальная (эта ВМ 1 CPU / 2 GB или машина Князя): сейчас — встроенные `MEMORY.md`, `USER.md`, `session_search`. Внешние провайдеры ([внешний провайдер], [внешний провайдер], SaaS) отвергнуты Князем.
- Анти-цикл должен работать до LLM: `is_bot`, mention-gating, дедупликация, owner-message и sliding window.
- Не ставить на эту ВМ Letta App Server, self-hosted [внешний провайдер], OpenViking, Hindsight local, Zep/Graphiti и полный runtime ElizaOS/OpenClaw.
- Межботовая координация не должна зависеть от видимости сообщений ботов в Telegram; внутренние задачи идут через Kanban.

## Таблица механизмов

| механизм | проект | файл/конфиг (URL) | как перенести в Hermes | стоимость для 1CPU/2GB | proof_status | приоритет |
|---|---|---|---|---|---|---|
| Character Adapter | ElizaOS | [character-schema.vibe](https://github.com/elizaOS/eliza/blob/develop/packages/core/src/character-schema.vibe) | `characters/<bot>.json` → профиль Hermes и SOUL.md | низкая | косвенно | P0 |
| Изоляция identity агента | ElizaOS | [agent.vibe](https://github.com/elizaOS/eliza/blob/develop/packages/core/src/types/agent.vibe) | Разделить persona, модель, Telegram-конфиг и права tools | низкая | косвенно | P0 |
| Логические комнаты | ElizaOS | [message-service.vibe](https://github.com/elizaOS/eliza/blob/develop/packages/core/src/types/message-service.vibe) | `room_id=chat_id[:thread_id]`; история и ACL на уровне комнаты | низкая | гипотеза | P0 |
| Разделение room и task | ElizaOS | [agent-host message-service](https://github.com/elizaOS/eliza/blob/develop/packages/agent-host/src/conversation/message-service.vibe) | Не смешивать Telegram-диалог и `task_id` | низкая | гипотеза | P0 |
| Telegram multi-bot transport | ElizaOS | [plugin-telegram index](https://github.com/elizaOS/eliza/blob/develop/packages/plugin-telegram/src/index.vibe) | Профиль Hermes и токен на бота; gateway общий | низкая–умеренная | косвенно | P0 |
| Надёжность ingress/egress | ElizaOS | [bot-reliability.vibe](https://github.com/elizaOS/eliza/blob/develop/packages/plugin-telegram/src/bot-reliability.vibe) | Дедупликация update, account-scoped отправка, журнал ошибок | низкая | косвенно | P0 |
| Результаты RESPOND/IGNORE/STOP | ElizaOS | [host.vibe](https://github.com/elizaOS/eliza/blob/develop/packages/core/src/runtime/host.vibe) | Детерминированный ingress guard до Hermes turn | низкая | косвенно | P0 |
| Оркестрация субзадач | ElizaOS | [plugin-agent-orchestrator](https://github.com/elizaOS/eliza/tree/develop/packages/plugin-agent-orchestrator) | Ограничить глубину, число запусков, TTL и `task_id` | низкая | косвенно | P1 |
| Актуальный код Letta | Letta | [letta-code](https://github.com/letta-ai/letta-code) | Использовать как источник паттернов, не как локальный runtime | нулевая | подтверждено | P1 |
| Memory blocks | Letta | [memory blocks](https://docs.letta.com/v1-sdk/memory/memory-blocks) | Именованные разделы памяти: label, purpose, limit, owner | низкая | подтверждено | P1 |
| Shared memory | Letta | [memory blocks](https://docs.letta.com/v1-sdk/memory/memory-blocks) | Отдельный shared-раздел для команды с режимом записи | низкая | подтверждено | P1 |
| Memory filesystem pattern | Letta | [letta.md](https://github.com/letta-ai/letta-code/blob/main/src/agent/prompts/letta.md) | Файловый `MEMORY.md` как адаптация memory blocks | низкая | косвенно | P1 |
| Letta App Server как runtime памяти | Letta | [self-hosting](https://docs.letta.com/self-hosting) | Не использовать как memory backend; с ВМ Hermes не ставить. Паттерн blocks — в файлы | не подходит на эту ВМ | подтверждено | P2 |
| Один gateway, изолированные агенты | OpenClaw | [multi-agent](https://github.com/openclaw/openclaw/blob/main/docs/concepts/multi-agent.md) | Изолировать workspace, state, sessions и auth profiles | низкая | подтверждено | P0 |
| Декларативный routing | OpenClaw | [channel routing](https://github.com/openclaw/openclaw/blob/main/docs/channels/channel-routing.md) | `account_id/chat_id/topic_id → profile_id` в SQLite | низкая | подтверждено | P0 |
| Session ownership | OpenClaw | [session tool](https://github.com/openclaw/openclaw/blob/main/docs/concepts/session-tool.md) | Проверять владельца сессии и допустимый граф вызовов | низкая | подтверждено | P0 |
| Pre-dispatch authorization | OpenClaw | [gateway server methods](https://github.com/openclaw/openclaw/blob/main/src/gateway/server-methods.ts) | Проверять ACL до запуска Hermes turn | низкая | подтверждено | P0 |
| Tool allowlist на профиль | OpenClaw | [multi-agent sandbox tools](https://github.com/openclaw/openclaw/blob/main/docs/tools/multi-agent-sandbox-tools.md) | Явные разрешения инструментов на profile_id | низкая | подтверждено | P0 |
| Group allowlist и mention-gating | OpenClaw | [Telegram access control](https://github.com/openclaw/docs/blob/main/docs/channels/telegram/access-control.md) | Проверять chat/sender; отвечать по mention по умолчанию | низкая | подтверждено | P0 |
| Bot-loop sliding window | OpenClaw | [bot-loop protection](https://github.com/openclaw/openclaw/blob/main/docs/channels/bot-loop-protection.md) | Парный лимит событий до dispatch | низкая | подтверждено | P0 |
| Встроенная память | Hermes | [memory](https://github.com/NousResearch/hermes-agent/blob/v0.23.6/website/docs/user-guide/features/memory.md) | Оставить `MEMORY.md`, `USER.md`, `session_search` | низкая | подтверждено | P0 |
| Provider-интерфейс памяти | Hermes | [memory providers](https://github.com/NousResearch/hermes-agent/blob/v0.23.6/website/docs/user-guide/features/memory-providers.md) | Интерфейс есть, но [внешний провайдер]/[внешний провайдер]/SaaS не подключать. Слой сверх встроенной памяти — только локально (машина Князя); детали в отдельном исследовании | не использовать SaaS | подтверждено | — |
| Telegram multiplexing | Hermes | [multiplexing gateway](https://github.com/NousResearch/hermes-agent/blob/v0.23.6/website/docs/developer-guide/multiplexing-gateway.md) | Использовать как транспортный слой маршрутизации профилей | низкая | подтверждено | P0 |

**Примечание по путям ElizaOS:** пути `packages/plugin-telegram/*` использованы как локально скорректированные относительно устаревшего варианта `plugins/*.ts`; в proof это обозначается как «путь скорректирован локально».

## Сравнение провайдеров памяти

Князь отверг внешние провайдеры памяти ([внешний провайдер], [внешний провайдер], SaaS). Память только локальная: эта ВМ (1 CPU / 2 GB) или машина Князя. Ниже — краткое сравнение только self-host/локальных вариантов по уже собранным источникам. Глубоким выбором и схемой локальной памяти занимается отдельное исследование; этот раздел его не заменяет и не расширяет.

| провайдер | где крутится | зависимости | для 1CPU/2GB с Hermes | совместимость с Hermes v0.23.6 | proof_status | вывод |
|---|---|---|---|---|---|---|
| Встроенная память Hermes | эта ВМ | `MEMORY.md`, `USER.md`, `session_search`; без Postgres и векторной БД | низкие | документировано в v0.23.6 | подтверждено | брать сейчас |
| Holographic | локально | SQLite/FTS5 | не измерено | plugin есть; детали реализации подтверждены форком, не каноном v0.23.6 | косвенно | возможный локальный кандидат позже; не в этом отчёте |
| [внешний провайдер] self-host | self-host | PostgreSQL + pgvector или иной vector store, часто Docker | риск высок, не на эту ВМ | есть официальный plugin; ресурсы совместно с Hermes не измерены | косвенно | не ставить на ВМ Hermes |
| OpenViking | self-host | отдельный сервер | не на эту ВМ | официальный plugin; тег/ресурсы не сверены | косвенно | не ставить на ВМ Hermes |
| Hindsight local | self-host | daemon со встроенным PostgreSQL | не на эту ВМ | связь с v0.23.6 не подтверждена | гипотеза | не ставить на ВМ Hermes |
| Letta App Server | self-host | постоянно работающий App Server | не на эту ВМ | прямой Hermes provider не подтверждён | гипотеза | не ставить на ВМ Hermes |
| Zep/Graphiti | self-host | графовая БД (Neo4j/FalkorDB и аналоги) | высокие, не на эту ВМ | прямой Hermes provider не подтверждён | гипотеза | не ставить на ВМ Hermes |

**Рекомендация для этой задачи:** на ВМ Hermes использовать только встроенную память. SaaS и облачные API (в том числе [внешний провайдер] Platform, [внешний провайдер], Supermemory, Letta Cloud, Zep Cloud) не рассматривать. Если позже понадобится слой сверх файлов Hermes — только на машине Князя и по отдельному исследованию памяти.

Источники встроенной памяти и списка провайдеров: https://github.com/NousResearch/hermes-agent/blob/v0.23.6/website/docs/user-guide/features/memory.md и https://github.com/NousResearch/hermes-agent/blob/v0.23.6/website/docs/user-guide/features/memory-providers.md

## Анти-цикл в одной Telegram-группе

Telegram указывает, что боты обычно не видят сообщения других ботов; это ограничение действует даже в ряде расширенных контекстов групп. Privacy Mode по умолчанию ограничивает обновления, получаемые ботом в группе. Специальные режимы Bot-to-Bot Communication существуют, но не должны быть обязательной основой маршрутизации или координации.

Следствие: пользовательская Telegram-группа — только вход и публичный ответ координатора. Внутренние поручения, статусы и результаты рабочих профилей должны идти через Kanban, а не через цепочки Telegram-reply.

```yaml
telegram_gateway:
  defaultDecision: IGNORE
  ignoreOtherBots: true
  requireMentionInGroups: true

  routing:
    roomKey: "account_id:chat_id:message_thread_id"
    ownerPerMessage: true
    coordinatorProfile: "coordinator"

  botToBot:
    enabledOnlyWhenRequired: true
    allowedPairs: []

  loopGuard:
    enabled: true
    maxEventsPerWindow: 20
    windowSeconds: 60
    cooldownSeconds: 60
    key: "account_id:chat_id:unordered_bot_pair"

  internalTasks:
    transport: kanban
    telegramReplies: false
    maxHops: 2
    ttlSeconds: 300
```

| правило | зачем | псевдоконфиг | proof_status |
|---|---|---|---|
| Игнорировать ботов по умолчанию | Убирает главный источник циклов до LLM | `if from.is_bot: IGNORE` | подтверждено |
| Игнорировать собственные сообщения | Исключает self-loop | `if from.id == selfBotId: IGNORE` | подтверждено |
| Require mention в группах | Не создавать лишние turns и сессии | `if !mentioned: IGNORE` | косвенно |
| Единственный владелец сообщения | Не допускать параллельные ответы профилей | `claim(room_id,message_id,profile_id)` | гипотеза |
| Только координатор пишет публично | Рабочие не создают Telegram-цепочки | `workersPostToGroup: false` | косвенно |
| Внутренние задачи через Kanban | Разделяет публичный чат и task graph | `transport: kanban` | гипотеза |
| TTL и лимит переходов | Останавливает рекурсивные поручения | `maxHops: 2; ttlSeconds: 300` | гипотеза |
| Парное sliding window | Гасит быстрый обмен A→B→A | `20 events / 60 sec; cooldown 60 sec` | подтверждено |
| Общий лимит для topics | Не обходить лимит сменой forum topic | `key` не включает `topic_id` для bot-pair budget | подтверждено |
| Явный allowlist пар | Разрешать только доверенные исключения | `allowedPairs: []` | подтверждено |
| Дедупликация update | Не отвечать повторно на один update | `unique(account_id,update_id)` | косвенно |
| STOP для cooldown и истёкших задач | Жёстко завершать небезопасный turn | `loopCooldown: STOP; expiredTask: STOP` | гипотеза |

Порядок ingress-проверки:

```yaml
shouldRespond:
  - when: "message.from.id == selfBotId"
    decision: IGNORE
  - when: "message.from.is_bot && !allowedPairs.contains(senderId, recipientId)"
    decision: IGNORE
  - when: "seen(accountId, updateId)"
    decision: IGNORE
  - when: "loopGuard.cooldownActive(accountId, chatId, senderId)"
    decision: STOP
  - when: "group && !message.isMention && !message.isCommand && !message.isReplyToOwnedBot"
    decision: IGNORE
  - when: "!claimMessageOwner(accountId, chatId, messageId, profileId)"
    decision: IGNORE
  - when: "task.expired || task.hops > 2"
    decision: STOP
  - when: "allowedChat && allowedSender"
    decision: RESPOND
  - else:
    decision: IGNORE
```

Официальные ограничения Telegram и транспортная модель:

- Telegram Bot API различает `chat_id` и `message_thread_id`, поэтому room/session key должен поддерживать forum topics.
- Нельзя предполагать гарантированную доставку сообщений одного бота другому.
- Нельзя вводить фиктивный параметр `allowBots`; межботовые исключения должны проходить через обычные правила allowlist и policy.
- Anti-loop должен быть частью ingress middleware до вызова LLM и до создания сессии Hermes.

## Roadmap

| шаг | действие | слой | сложность | приоритет |
|---|---|---|---|---|
| 1 | Зафиксировать один Hermes runtime и один gateway | архитектура | S | P0 |
| 2 | Ввести SQLite registry для `account/chat/topic → profile` | routing | M | P0 |
| 3 | Добавить update-дедупликацию и ownership claim | ingress | S | P0 |
| 4 | Добавить `is_bot`, self-message и allowlist фильтры | ingress | S | P0 |
| 5 | Включить mention-gating для групп | ingress | S | P0 |
| 6 | Ввести RESPOND/IGNORE/STOP до LLM | ingress | S | P0 |
| 7 | Добавить sliding window 20/60/60 и cooldown | ingress | S | P0 |
| 8 | Ограничить публичную отправку профилем координатора | egress | S | P0 |
| 9 | Описать character manifests и profile ACL | profiles | M | P0 |
| 10 | Разделить `room_id`, `session_id` и `task_id` | state model | M | P0 |
| 11 | Перенести Letta-style именованные memory blocks в файлы Hermes | memory | S | P1 |
| 12 | Добавить раздельный shared memory с owner/write mode | memory | S | P1 |
| 13 | Добавить topic-aware routing для forum groups | routing | M | P1 |
| 14 | Если понадобится память сверх встроенной — только локально на машине Князя; схему не проектировать здесь (отдельное исследование) | memory | M | отдельно |
| 15 | Не разворачивать полный ElizaOS/OpenClaw runtime на ВМ Hermes | deployment | S | P2 |
| 16 | Не разворачивать на ВМ Hermes Graphiti, Zep, [внешний провайдер] self-host, Hindsight local и Letta App Server | deployment | S | P2 |

## Целевая архитектура

```mermaid
flowchart TD
    TG[Telegram group or DM] --> GW[Hermes multiplexing gateway]

    GW --> DEDUP[Update deduplication]
    DEDUP --> ACL[Chat and sender ACL]
    ACL --> BOT{from.is_bot?}

    BOT -- yes, not allowlisted --> IGNORE[IGNORE]
    BOT -- no or allowlisted --> MENTION{Mention or command or owned reply?}

    MENTION -- no --> IGNORE
    MENTION -- yes --> LOOP[Pair loop guard 20/60/60]
    LOOP -- cooldown --> STOP[STOP]
    LOOP -- allowed --> OWNER[Message ownership claim]

    OWNER --> ROUTE[SQLite route registry]
    ROUTE --> COORD[Coordinator Hermes profile]
    ROUTE --> WORKER[Worker Hermes profile]

    COORD --> MEMORY[Hermes local memory]
    WORKER --> MEMORY

    COORD --> KANBAN[Kanban internal tasks]
    WORKER --> KANBAN
    KANBAN --> COORD

    COORD --> EGRESS[Telegram egress]
    EGRESS --> TG

    WORKER -. no direct public reply .-> KANBAN
```

## Источники

- https://github.com/NousResearch/hermes-agent/blob/v0.23.6/website/docs/user-guide/features/memory.md
- https://github.com/NousResearch/hermes-agent/blob/v0.23.6/website/docs/user-guide/features/memory-providers.md
- https://github.com/NousResearch/hermes-agent/blob/v0.23.6/website/docs/user-guide/messaging/telegram.md
- https://github.com/NousResearch/hermes-agent/blob/v0.23.6/website/docs/developer-guide/multiplexing-gateway.md
- https://github.com/elizaOS/eliza/blob/develop/packages/core/src/character-schema.vibe
- https://github.com/elizaOS/eliza/blob/develop/packages/core/src/types/agent.vibe
- https://github.com/elizaOS/eliza/blob/develop/packages/core/src/types/message-service.vibe
- https://github.com/elizaOS/eliza/blob/develop/packages/agent-host/src/conversation/message-service.vibe
- https://github.com/elizaOS/eliza/blob/develop/packages/plugin-telegram/src/index.vibe
- https://github.com/elizaOS/eliza/blob/develop/packages/plugin-telegram/src/bot-reliability.vibe
- https://github.com/elizaOS/eliza/blob/develop/packages/core/src/runtime/host.vibe
- https://github.com/elizaOS/eliza/tree/develop/packages/plugin-agent-orchestrator
- https://github.com/letta-ai/letta-code
- https://github.com/letta-ai/letta-code/blob/main/src/agent/prompts/letta.md
- https://docs.letta.com/v1-sdk/memory/memory-blocks
- https://docs.letta.com/self-hosting
- https://github.com/openclaw/openclaw/blob/main/docs/concepts/multi-agent.md
- https://github.com/openclaw/openclaw/blob/main/docs/channels/channel-routing.md
- https://github.com/openclaw/openclaw/blob/main/docs/concepts/session-tool.md
- https://github.com/openclaw/openclaw/blob/main/src/gateway/server-methods.ts
- https://github.com/openclaw/openclaw/blob/main/docs/tools/multi-agent-sandbox-tools.md
- https://github.com/openclaw/docs/blob/main/docs/channels/telegram/access-control.md
- https://github.com/openclaw/openclaw/blob/main/docs/channels/bot-loop-protection.md
- https://core.telegram.org/bots/faq
- https://core.telegram.org/bots/features
- https://core.telegram.org/bots/api
