> Черновик Апорта (частично): цифры не сверены. Импортировано без смысловых правок; названия отвергнутых внешних провайдеров заменены на «[внешний провайдер]». Решение Князя расходится с рекомендацией «старт без векторов» — см. docs/05 и docs/07.

# Агентская память и самообучение для Hermes Agent v0.23.6

> **Статус: частично, дополняется.** Срез: 7 декабря 2026, America/Los_Angeles (PST, UTC-8). Задача AllIN / Князь; внешние провайдеры памяти ([внешний провайдер], [внешний провайдер] и др.) отвергнуты — только локальная память.
>
> **Сборка этого захода:** пробный GPTP — ок (HTTP 200); fan-out GPTP — **ок 13/13** (укороченный, вместо ~20–25); terra — **ок 2/2** (части A и B, вход ≤30k, роль summary). Видео CS329Z не смотрели. Ничего не публиковалось и не пушилось; prod/ВМ не трогались.
>
> **Не доделано во втором заходе:** мини-замер RSS (sqlite FTS5 + sqlite-vec + маленькая ONNX-модель) на боксе; транскрипты YouTube (yt-dlp: HTTP 429 / «Sign in to confirm you’re not a bot»); узкая сверка цифр по html/pdf статей на arXiv; полный fan-out 20–25 запросов (в т.ч. отдельные запросы по ExpeL/AWM — в эту склейку их цифры почти не вошли); слайды лекций 1–3 курса разобраны неполно.

## Пять главных выводов

1. **CoALA:** четыре типа памяти — working, episodic, semantic, procedural; для Hermes v0.23.6 возможна локальная реализация через файлы и SQLite. **proof_status=confirmed/hypothesis**
2. **Reflexion:** HumanEval Python pass@1 — **80,1% → 91,0%**; улучшение без обновления весов через текстовую рефлексию. **proof_status=indirect**
3. **Generative Agents:** TrueSkill полной архитектуры — **29.89**, без reflection — **26.88**; разница **3.01**. **proof_status=indirect**
4. **Voyager:** **63** уникальных предмета за **160** prompting iterations; процедурная память хранится как библиотека исполняемых навыков. **proof_status=indirect**
5. **A-MEM:** LoCoMo Multi-Hop F1 для GPT-4o-mini — **25.02 → 27.02**; Temporal F1 — **18.41 → 45.85**. **proof_status=indirect**

## 1. Память агентов

### CoALA

CoALA определяет LLM-агента как когнитивную архитектуру, в которой память разделяется на четыре взаимодействующих типа. **proof_status=confirmed**  
URL: https://arxiv.org/abs/2309.02427  
HTML: https://arxiv.org/html/2309.02427v3

| Тип памяти | Назначение по CoALA | Проекция на Hermes v0.23.6 |
|---|---|---|
| Working memory | Текущие наблюдения, активные цели, промежуточные результаты рассуждения и извлечённые знания. **proof_status=confirmed** | История текущей сессии, активный план, состояние задачи и результаты последних инструментальных вызовов. Локальные файлы или SQLite. **proof_status=hypothesis** |
| Episodic memory | Конкретные события и последовательности действий: запросы, ответы инструментов, вызовы API, ошибки и траектории. **proof_status=confirmed** | Append-only журнал либо SQLite-таблица эпизодов с `agent_id`, `session_id`, временем, типом события и результатом. **proof_status=hypothesis** |
| Semantic memory | Абстрагированные факты, пользовательские предпочтения, свойства проекта и обобщённые правила. **proof_status=confirmed** | Локальные `MEMORY.md`, `USER.md` и SQLite-таблица фактов с источником, временем и уровнем доверия. **proof_status=hypothesis** |
| Procedural memory | Знание о выполнении действий; может быть неявным в весах LLM или явным в программах и процедурах. **proof_status=confirmed** | Каталог `skills/` с `SKILL.md`, скриптами, предусловиями, ограничениями и проверяемыми результатами выполнения. **proof_status=hypothesis** |

### Retrieval-augmented memory

CoALA описывает retrieval actions: агент извлекает релевантную информацию из долговременной памяти в working memory перед рассуждением или действием. **proof_status=confirmed**  
URL: https://arxiv.org/html/2309.02427v3

Для Hermes локальная схема может использовать SQLite как архив эпизодов и фактов, а файлы — как человекочитаемые профили и процедуры; удалённая модель получает только отобранные записи в текущем контексте. Это не требует [внешний провайдер], [внешний провайдер] или отдельного сервиса. **proof_status=hypothesis**

### Консолидация

CoALA рассматривает обновление episodic memory, semantic memory и кода агента на основе опыта. **proof_status=confirmed**  
URL: https://arxiv.org/html/2309.02427v3

Для Hermes консолидация может означать: после завершения задачи извлечь из эпизодов устойчивые факты, проверенные решения и процедуры; сохранить их отдельно от сырого журнала. Выполнять это можно фоновым вызовом удалённой модели либо по явному запуску, не размещая модель на ВМ с 1 CPU/2GB. **proof_status=hypothesis**

### Забывание

В предоставленных данных нет численной оценки политики забывания CoALA для Hermes, SQLite или ВМ с 1 CPU/2GB. **proof_status=confirmed**

Практическая политика: не удалять исходные эпизоды безусловно; понижать приоритет старых, дублирующих или опровергнутых записей, сохраняя источник и время. **proof_status=hypothesis**

## 2. Самообучение без дообучения весов

### Reflexion

Механизм: после неудачи агент получает обратную связь, формирует текстовую self-reflection и сохраняет её для следующей попытки; параметры модели не обновляются. **proof_status=confirmed**  
URL: https://arxiv.org/abs/2303.11366  
HTML: https://arxiv.org/html/2303.11366

- **HumanEval Python, pass@1:** GPT-4 — **80,1%**, Reflexion — **91,0%**; Section 4.3, Table 2. **proof_status=indirect**
- **AlfWorld:** около **75% → около 97%**, прирост около **22 процентных пунктов**; **134** среды, шесть типов задач; Section 4.1, Figure 3. **proof_status=indirect**
- **HotPotQA:** заявлено улучшение около **20%**; выборка **100** вопросов из distractor dataset; точные значения требуют сверки Figure 4. **proof_status=indirect**
- **Ограничение:** на WebShop существенное улучшение не показано; эксперименты остановлены после четырёх попыток. **proof_status=indirect**
- **Hermes:** применимы локальные журналы ошибок, результатов тестов и текстовых рефлексий; нужны лимит попыток и защита от повторения локальных минимумов. **proof_status=hypothesis**

### Generative Agents

Механизм: непрерывный memory stream на естественном языке, retrieval по recency, importance и relevance, а также reflection для синтеза высокоуровневых выводов. **proof_status=confirmed**  
URL: https://arxiv.org/abs/2304.03442  
HTML: https://arxiv.org/html/2304.03442

- **Smallville:** **25** агентов, **2** игровых дня. **proof_status=confirmed**
- **Интервью-оценка:** **100** Prolific evaluators; TrueSkill полной архитектуры — **29.89**, NoReflection — **26.88**, NoReflectionNoPlanning — **25.64**; Section 6.1–6.5. **proof_status=indirect**
- **Ограничение:** данные подтверждают архитектурный принцип и абляции Smallville, но не результат для Hermes или ВМ с 1 CPU/2GB. **proof_status=confirmed**
- **Hermes:** хранить события в JSONL или SQLite, извлекать по свежести, важности и релевантности; reflection запускать пакетно, а не для каждого сообщения. **proof_status=hypothesis**

### Voyager

Механизм: procedural memory в виде библиотеки повторно используемых исполняемых JavaScript-навыков, а не только текстовой истории. **proof_status=confirmed**  
URL: https://arxiv.org/abs/2305.16291  
Дополнительный URL: https://voyager.minedojo.org/

- **Minecraft exploration:** **63** уникальных предмета за **160** prompting iterations; заявлено преимущество **3,3 раза** над базлайнами; Figure 1. **proof_status=indirect**
- **Tech Tree Mastery:** Diamond Tools за **102** prompting iterations, успех в **1/3** запусков; ReAct, Reflexion, AutoGPT и Voyager без skill library — **0/3**; Table 1. **proof_status=indirect**
- **Zero-shot generalization:** Diamond Pickaxe — Voyager **19±3 (3/3)**, без Skill Library — **36 (2/3)**; Table 2. **proof_status=indirect**
- **Ограничение:** результаты относятся к Minecraft, MineDojo/Mineflayer и JavaScript-навыкам, не к Hermes. **proof_status=confirmed**
- **Hermes:** сохранять успешные процедуры как локальные проверяемые навыки с описанием, предусловиями, шагами и критериями успеха. **proof_status=hypothesis**

### MemGPT / Letta

MemGPT реализует virtual context management: ограниченный working context и внешние уровни памяти, между которыми LLM перемещает информацию через действия чтения и записи. **proof_status=confirmed**  
URL: https://arxiv.org/abs/2310.08560

- **Document QA:** **50** вопросов по Wikipedia; MemGPT использует archival storage и повторные поисковые обращения; точные числа Figure 5 в предоставленных данных не подтверждены. **proof_status=confirmed**
- **Nested key-value retrieval:** GPT-3.5 — **0%** при глубине **1**; GPT-4 и GPT-4 Turbo — **0%** при глубине **3**; MemGPT + GPT-4 показал устойчивое выполнение; Section 3.2.2, Figure 7. **proof_status=indirect**
- **Multi-Session Chat / DMR:** GPT-3.5 Turbo — **38,7% → 66,9%**; GPT-4 — **32,1% → 92,5%**; GPT-4 Turbo — **35,3% → 93,4%**; Table 2. **proof_status=indirect**
- **Letta:** поддерживаются self-hosted CLI и self-hosted App Server; минимальные требования RAM во входных данных не установлены. **proof_status=confirmed**  
  URL: https://docs.letta.com/self-hosting
- **Hermes:** реализовать рабочий контекст, архив эпизодов и адресный поиск через локальные файлы и SQLite; не утверждать, что Letta App Server гарантированно помещается в 2GB. **proof_status=hypothesis**

### A-MEM

Механизм: атомарные заметки с контекстом, ключевыми словами, тегами, embeddings и ссылками между воспоминаниями; новые записи могут инициировать link generation и memory evolution. **proof_status=confirmed**  
URL: https://arxiv.org/abs/2502.12110

- **LoCoMo, GPT-4o-mini, Multi-Hop F1:** LoCoMo — **25.02**, MemGPT — **26.65**, A-MEM — **27.02**; Table 1. **proof_status=indirect**
- **LoCoMo, GPT-4o-mini, Temporal F1:** LoCoMo — **18.41**, MemGPT — **25.52**, A-MEM — **45.85**; Table 1. **proof_status=indirect**
- **DialSim F1:** MemGPT — **1.18**, LoCoMo — **2.55**, A-MEM — **3.45**; Table 2. **proof_status=indirect**
- **Абляция Multi-Hop F1:** без link generation и memory evolution — **9.65**; без memory evolution — **21.35**; полная A-MEM — **27.02**; Table 3. **proof_status=indirect**
- **Масштабирование:** A-MEM — **1.46 MB** и **0.31 мкс** при **1 000** записях, **1464.84 MB** и **3.70 мкс** при **1 000 000** записей; Table 4. **proof_status=indirect**
- **Hermes:** хранить связи событий в облегчённом виде в SQLite; memory evolution запускать отложенно, чтобы не создавать постоянную нагрузку на ВМ. **proof_status=hypothesis**

### ExpeL

Во входных данных отсутствуют URL статьи ExpeL, описание механизма, бенчмарки и численные результаты. **proof_status=confirmed**

Применимость ExpeL к Hermes v0.23.6 и ВМ с 1 CPU/2GB по предоставленным данным не установлена. **proof_status=hypothesis**

### AWM

Во входных данных отсутствуют URL, механизм, бенчмарки и численные результаты AWM. **proof_status=confirmed**

Применимость AWM к Hermes v0.23.6 и ВМ с 1 CPU/2GB по предоставленным данным не установлена. **proof_status=hypothesis**

### MemoryOS

Механизм: иерархическая память из Short-Term Memory, Mid-Term Memory и Long-Term Personal Memory. **proof_status=confirmed**  
URL: https://arxiv.org/abs/2506.06326

- **LoCoMo и GVD:** заявленный средний прирост — F1 **+49,11%**, BLEU-1 **+46,18%**; Section 4.2, Table 1 и Table 2. **proof_status=indirect**
- **Ограничение:** результаты сравнивают MemoryOS с TiM, MemoryBank, MemGPT и A-Mem при GPT-4o-mini; результат для Hermes не приведён. **proof_status=confirmed**
- **Hermes:** трёхуровневая схема применима как локальная классификация данных: текущая сессия, недавние эпизоды, долговременные факты и навыки. **proof_status=hypothesis**

### Sleep-Time Compute

Механизм: часть рассуждений переносится на период между пользовательскими запросами; удалённая LLM заранее анализирует существующий контекст и сохраняет результаты. **proof_status=confirmed**  
URL: https://arxiv.org/abs/2504.13171

- **Stateful GSM-Symbolic и Stateful AIME:** около **5x** меньше test-time compute при сопоставимой accuracy; Section 1 и Section 5.1. **proof_status=indirect**
- **Ограничение:** приведённая цифра не является измерением Hermes, SQLite или ВМ с 1 CPU/2GB. **proof_status=confirmed**
- **Hermes:** выполнять консолидацию эпизодов, обновление фактов и подготовку кратких контекстов между запросами через удалённую модель; локальная ВМ хранит результаты. **proof_status=hypothesis**

## Таблица методов самообучения

| метод | статья URL | бенчмарк | цифра до/после | proof_status | применимость к Hermes 1CPU/2GB |
|---|---|---|---|---|---|
| Reflexion | https://arxiv.org/abs/2303.11366 | HumanEval Python pass@1 | 80,1% → 91,0% | indirect | Высокая: локально хранить ошибки и текстовые рефлексии |
| Reflexion | https://arxiv.org/abs/2303.11366 | AlfWorld, 134 задач | около 75% → около 97% | indirect | Высокая: цикл действие-ошибка-рефлексия с лимитом попыток |
| Generative Agents | https://arxiv.org/abs/2304.03442 | Interview evaluation, 100 evaluators | NoReflection 26.88 → Full 29.89 | indirect | Средняя: SQLite/JSONL, пакетный reflection |
| Voyager | https://arxiv.org/abs/2305.16291 | Minecraft exploration, 160 iterations | базлайны не указаны численно → 63 предмета | indirect | Высокая: локальная библиотека проверяемых процедур |
| Voyager | https://arxiv.org/abs/2305.16291 | Diamond Pickaxe, новые задачи | без Skill Library 36 (2/3) → 19±3 (3/3) | indirect | Высокая: повторное использование навыков |
| MemGPT | https://arxiv.org/abs/2310.08560 | Multi-Session Chat / DMR | GPT-4 32,1% → 92,5% | indirect | Высокая: SQLite-архив и адресный retrieval |
| MemGPT | https://arxiv.org/abs/2310.08560 | Nested key-value retrieval | GPT-4 0% при глубине 3 → устойчивое выполнение | indirect | Высокая: SQLite lookup и цикл инструментальных вызовов |
| A-MEM | https://arxiv.org/abs/2502.12110 | LoCoMo GPT-4o-mini Multi-Hop F1 | LoCoMo 25.02 → A-MEM 27.02 | indirect | Средняя: связи воспоминаний в SQLite |
| A-MEM | https://arxiv.org/abs/2502.12110 | LoCoMo GPT-4o-mini Temporal F1 | LoCoMo 18.41 → A-MEM 45.85 | indirect | Средняя: отложенная консолидация и связи событий |
| A-MEM | https://arxiv.org/abs/2502.12110 | DialSim F1 | MemGPT 1.18 → A-MEM 3.45 | indirect | Средняя: нужны структурированные записи и retrieval |
| ExpeL | URL не указан во входе | не указано во входе | не указано во входе | confirmed | Не установлена по предоставленным данным |
| AWM | URL не указан во входе | не указано во входе | не указано во входе | confirmed | Не установлена по предоставленным данным |
| MemoryOS | https://arxiv.org/abs/2506.06326 | LoCoMo и GVD | средний F1 +49,11%, BLEU-1 +46,18% | indirect | Высокая: локальная трёхуровневая память |
| Sleep-Time Compute | https://arxiv.org/abs/2504.13171 | Stateful GSM-Symbolic и Stateful AIME | около 5x меньше test-time compute при сопоставимой accuracy | indirect | Высокая: фоновая консолидация удалённой моделью |

## 3. CS329Z: память и контекст

Видео лекций не просмотрены. Субтитры не получены: `yt-dlp` вернул HTTP 429 / `Sign in to confirm you’re not a bot`. Ниже использован локальный outline, извлечённый из PDF через `pdftotext`; номера слайдов — из него.

| Лекция | Слайд № | Что сказано | URL | Как применить |
|---|---:|---|---|---|
| L06 — Agent Design Patterns & Scaffolds | 33–36 | ReAct: рассуждение перед действием; важность reasoning перед вызовом инструмента. | https://web.stanford.edu/class/cs329z/slides/lecture06.pdf | Разделить цикл агента на `retrieve/context → reason → tool/action → observe`; не сохранять каждое промежуточное рассуждение как долгосрочную память. |
| L06 | 37–40 | Reflexion: оценки и рефлексии превращаются в память-контекст для следующей попытки. | https://web.stanford.edu/class/cs329z/slides/lecture06.pdf | Записывать короткую рефлексию только после проверяемой ошибки, провала задачи или отрицательной оценки; не запускать рефлексию после каждого сообщения. |
| L06 | 55–61 | Context engineering; persistent event log и паттерны управления контекстом. | https://web.stanford.edu/class/cs329z/slides/lecture06.pdf | Держать append-only журнал событий отдельно от текущего prompt; собирать контекст на запросе, а не постоянно держать всю историю в окне модели. |
| L06 | 62–64 | Persistent event log; memory offloading через MemGPT: вынесение данных в память или файлы освобождает контекст. | https://web.stanford.edu/class/cs329z/slides/lecture06.pdf | Сохранять историю сессий в штатном SQLite Hermes; в prompt добавлять только отобранные результаты поиска и актуальное резюме. |
| L06 | 65 | Compaction: суммаризация предыдущего контекста. | https://web.stanford.edu/class/cs329z/slides/lecture06.pdf | Периодически создавать компактное Markdown-резюме активной задачи; исходные события не удалять до политики retention. |
| L06 | 66–68 | Observation masking: не все наблюдения должны попадать в контекст модели. | https://web.stanford.edu/class/cs329z/slides/lecture06.pdf | Маскировать шумные результаты инструментов; хранить полный вывод в журнале, а в рабочий контекст включать краткий результат и ссылку на запись. |
| L06 | 69–71 | Context isolation и progressive disclosure; стратегии совместимы. | https://web.stanford.edu/class/cs329z/slides/lecture06.pdf | Изолировать контекст по задаче и подключать инструкции skills, документы и результаты поиска только по необходимости. |
| L06 | 77–82 | Pi — минималистичный agent harness; ReAct-подобный цикл; агент работает с правами процесса. | https://web.stanford.edu/class/cs329z/slides/lecture06.pdf | Сохранять минимальный локальный harness: явные инструменты, явный журнал, контроль прав процесса и ограниченный набор загружаемого контекста. |
| L07 — Agent Memory Architectures | 14–20 | Типы памяти: working, episodic, semantic, procedural. Working memory обычно является context window; episodic — последовательности прошлого агента; semantic — факты о мире; procedural — правила выполнения. | https://web.stanford.edu/class/cs329z/slides/lecture07.pdf | Реализовать четыре логических слоя: текущий prompt и состояние задачи; журнал сессий; факты/предпочтения; skills с процедурами. Не требуются четыре отдельных сервиса. |
| L07 | 29–38 | Pattern 1: learning procedures from experience; Voyager; skill library; AWM workflows включаются в system prompt как контекст задачи. | https://web.stanford.edu/class/cs329z/slides/lecture07.pdf | Хранить проверенные повторяемые процедуры в локальных `SKILL.md`; подгружать выбранный skill только для соответствующей задачи. |
| L07 | 33 | Skill Library Voyager позволила создавать diamond tools за `102` prompt iterations. | https://web.stanford.edu/class/cs329z/slides/lecture07.pdf | Использовать только архитектурный принцип библиотеки навыков. Число `102` относится к Voyager/Minecraft и не переносится на Hermes. |
| L07 | 41 | Ограничение procedural memory stores. | https://web.stanford.edu/class/cs329z/slides/lecture07.pdf | Версионировать skills, отмечать область применимости и критерий успеха; не считать процедуру универсальной после одного успешного запуска. |
| L07 | 42–47 | Pattern 2: tiered memory; MemGPT даёт LLM инструменты для управления собственной памятью; write/replace для working context. | https://web.stanford.edu/class/cs329z/slides/lecture07.pdf | Ввести явные операции: добавить событие, обновить факт, заменить краткое резюме, архивировать устаревшее. Автоматическое изменение постоянной памяти должно быть ограничено правилами. |
| L07 | 50–56 | Pattern 3: reflective memory consolidation; Generative Agents. | https://web.stanford.edu/class/cs329z/slides/lecture07.pdf | Отдельный цикл консолидации: извлекать кандидаты в факты и уроки из завершённых задач, дедуплицировать и проверять конфликты до записи. |
| L07 | 57–64 | Pattern 4: memory maintenance; sleep-time compute; A-Mem; [внешний провайдер] и фоновый workflow для конфликтов. | https://web.stanford.edu/class/cs329z/slides/lecture07.pdf | Принцип фонового обслуживания применим локально: периодическая компакция, дедупликация, маркировка устаревания. [внешний провайдер] как сервис не используется. |
| L07 | 69–74 | LoCoMo и RAG-оценка: даже при нахождении правильных воспоминаний модель не всегда умеет их использовать. | https://web.stanford.edu/class/cs329z/slides/lecture07.pdf | Оценивать отдельно retrieval и использование найденного контекста: факт найден, факт добавлен в prompt, ответ действительно опирается на факт. |
| L07 | 75–80 | PersonaMem; память/RAG важны для предпочтений; ограничения реалистичности симулированных диалогов. | https://web.stanford.edu/class/cs329z/slides/lecture07.pdf | Хранить пользовательские предпочтения отдельно от технических фактов в `USER.md` или отдельной таблице; предусмотреть просмотр и исправление пользователем. |
| L07 | 81–86 | LongMemEval-v2; filesystem memory превосходит retrieval в указанном результате слайда; траектории агентов реалистичнее простых диалогов. | https://web.stanford.edu/class/cs329z/slides/lecture07.pdf | Сохранять файловые артефакты задачи и ссылки на них; не заменять файловую память только векторным поиском. |
| L07 | 87–94 | MemoryArena; memory controllers; хорошие оценки памяти должны быть реалистичными, long-context, сложными и проверяемыми. | https://web.stanford.edu/class/cs329z/slides/lecture07.pdf | Добавить локальный набор проверяемых сценариев: поиск факта, восстановление процедуры, конфликт фактов, устаревание, точность фильтрации по задаче. |
| L07 | 96–99 | Открытые проблемы: что помнить и забывать, будущая полезность неизвестна, доверие, приватность и пользовательский контроль. | https://web.stanford.edu/class/cs329z/slides/lecture07.pdf | В каждой записи хранить источник, дату, scope, уверенность и статус устаревания; дать пользователю возможность просматривать, исправлять и удалять память. |
| L03 — RAG + Agents: Chunking | 23–24 | Фиксированные чанки примерно `100–500` токенов; слишком маленькие и слишком большие чанки имеют ограничения. | https://web.stanford.edu/class/cs329z/slides/lecture03.pdf | Для журналов и документов сначала делить по сообщениям, заголовкам, задачам и результатам инструментов; фиксированный размер применять как запасной режим. |
| L02 — LLMs for Builders: Context Engineering | Номер слайда не извлечён в локальном outline | Тематика: context engineering. | https://web.stanford.edu/class/cs329z/slides/lecture02.pdf | Не дублировать системные инструкции, полную историю и необработанные tool outputs в каждом запросе к удалённой модели. |

### Статусы утверждений CS329Z

**confirmed**

- Номера и формулировки L06/L07 выше взяты из локального outline PDF.
- На локально извлечённом L07-33 присутствует формулировка: skill library Voyager позволяет создавать diamond tools за `102` prompt iterations.
- Плейлист содержит `18` видео; видео и субтитры в этом заходе не получены.

**indirect**

- Число `100–500` токенов для L03 получено из GPTP и не сверялось по HTML-статье в этом заходе.
- Внешние результаты Voyager, Reflexion, LoCoMo, PersonaMem, LongMemEval-v2 и MemoryArena не используются как количественные обоснования для Hermes без отдельной сверки первоисточников.

**hypothesis**

- Локальная файлово-реляционная память с FTS-поиском и выборочной загрузкой контекста должна быть достаточнее отдельного memory-сервиса на ВМ с `1 CPU / 2 GB RAM`; требуется эксплуатационная проверка.

---

## 4. Хранилища, эмбеддинги, память Hermes

RSS-замер не выполнялся. Поэтому фактическое потребление RAM процессами, latency и совместная нагрузка Hermes с удалённой моделью не установлены.

| Система | RAM / диск / зависимости | Вердикт для 2 ГБ |
|---|---|---|
| Hermes `MEMORY.md` и `USER.md` | **RAM:** RSS не измерялся. **Диск:** локальные файлы; лимиты `MEMORY.md` — `2200` символов, `USER.md` — `1375` символов. **Зависимости:** отдельный сервис не требуется. | **Основной слой постоянных кратких заметок.** Подходит для технических фактов, окружения и пользовательских предпочтений; не использовать как журнал всех событий. |
| Hermes `session_search` | **RAM:** RSS не измерялся. **Диск:** SQLite-история с FTS5. **Зависимости:** SQLite/FTS5, без отдельного memory API. | **Основной слой episodic memory.** Использовать для поиска по истории сессий по запросу. |
| Skills Hermes | **RAM:** RSS не измерялся. **Диск:** локальные документы `SKILL.md`. **Зависимости:** отдельный сервис не требуется. | **Основной слой procedural memory.** Загружать skill по необходимости, а не включать все процедуры в системный prompt. Статус документации skills — indirect: URL указывает на ветку `main`, не на тег `v0.23.6`. |
| SQLite FTS5 | **RAM:** RSS не измерялся. **Диск:** локальная SQLite БД и FTS-индекс; FTS5 поддерживает `detail=full`, `detail=column`, `detail=none`. В приведённом в документации примере: `743 MiB` при `detail=full`, `340 MiB` при `detail=column`, `134 MiB` при `detail=none`. **Зависимости:** SQLite; отдельный сервер не нужен. | **Рекомендуемый поисковый фундамент.** Использовать BM25 и полнотекстовый поиск до введения embeddings. |
| `sqlite-vec` | **RAM:** RSS не измерялся. **Диск:** размер индекса не установлен. **Зависимости:** C-расширение SQLite; проект заявляет отсутствие внешних runtime-зависимостей; есть Python-пакет. | **Опционально, P2.** Добавлять только если FTS5 не покрывает нужные запросы и есть подтверждённая польза от векторного поиска. |
| Chroma `PersistentClient` | **RAM:** RSS не измерялся. **Диск:** локальная persistence подтверждена; overhead не измерен. **Зависимости:** в основном Python-пакете присутствует `onnxruntime>=1.14.1`; PyTorch не указан среди обязательных зависимостей. По умолчанию embedding function использует `all-MiniLM-L6-v2`. | **Не базовый выбор.** Возможна embedded-эксплуатация без отдельного процесса, но обязательный dependency stack шире минимального SQLite-подхода. Не использовать default local embedding без отдельного решения. |
| LanceDB | **RAM:** RSS не измерялся. **Диск:** размер базы не измерен. **Зависимости:** обязательны `numpy`, `pyarrow`, `pydantic`, `tqdm`, `packaging`, `deprecated`; `torch` и `onnxruntime` не входят в обязательные зависимости основного пакета. | **Кандидат при обязательной векторной базе.** По составу обязательных зависимостей предпочтительнее Chroma, но без локального RSS-замера это не окончательный выбор. |
| `sentence-transformers/all-MiniLM-L6-v2` | **RAM:** RSS не измерялся. **Диск:** ONNX FP32 — `90.4 МБ`; отдельные ONNX INT8-файлы — `23 МБ`. **Зависимости:** для ONNX-варианта нужен ONNX Runtime. Размерность — `384`; модель англоязычная. | **Не для русскоязычной памяти по умолчанию.** Допустима только для англоязычного корпуса и при доказанной необходимости embeddings. |
| `BAAI/bge-small-en-v1.5` | **RAM:** RSS не измерялся. **Диск:** опубликованный ONNX `model.onnx` — `133 МБ`; в каталоге FastEmbed — `0,067 ГБ`. **Зависимости:** вариант FastEmbed указан как более лёгкий, чем полный PyTorch. Модель англоязычная, размерность `384`. | **Не базовый вариант для русского.** Не вводить без корпуса, где английский действительно преобладает. |
| `intfloat/e5-small` | **RAM:** RSS не измерялся. **Диск:** `model.safetensors` — `133 МБ`. **Зависимости:** конкретный runtime-профиль на этой ВМ не измерен. Модель англоязычная. | **Не базовый вариант для русского.** |
| `sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2` | **RAM:** RSS не измерялся. **Диск:** размер файла в полученных данных не установлен. **Зависимости:** runtime-профиль не измерен; поддерживает `50` языков, включая русский; размерность `384`. | **Кандидат для P2**, если локальные embeddings необходимы именно для русского и FTS5 недостаточен. Сначала нужен RSS/latency-замер на целевой ВМ. |
| [внешний провайдер] | **RAM / диск / зависимости:** не оценивались, поскольку сервис отвергнут. | **Отклонён как сервис.** Допустимы только локально реализованные принципы: дедупликация, обнаружение конфликтов, консолидация. |
| [внешний провайдер] | **RAM / диск / зависимости:** не оценивались, поскольку сервис отвергнут. | **Отклонён как сервис.** |

### Статусы утверждений о хранилищах и embeddings

**confirmed**

- В Hermes `v0.23.6` имеются локальные `MEMORY.md`, `USER.md` и встроенный инструмент memory.
- В Hermes `v0.23.6` `session_search` использует SQLite FTS5 для поиска по сохранённой истории.
- SQLite FTS5 поддерживает BM25.
- SQLite FTS5 поддерживает `detail=full`, `detail=column`, `detail=none`.
- Chroma документирует `PersistentClient` для локального сохранения.
- В основном Python-пакете Chroma указан `onnxruntime>=1.14.1`.
- В обязательных зависимостях LanceDB указаны `numpy`, `pyarrow`, `pydantic`, `tqdm`, `packaging`, `deprecated`; `torch` и `onnxruntime` не входят в этот список.
- `sqlite-vec` заявляет C-реализацию и отсутствие внешних runtime-зависимостей.

**indirect**

- Числовые размеры FTS5: `743 MiB`, `340 MiB`, `134 MiB`; они взяты из GPTP без новой сверки HTML-документации в этом заходе.
- Числа для embedding-моделей: `22,7 млн`, `384`, `90.4 МБ`, `23 МБ`, `133 МБ`, `0,067 ГБ`, `12` слоёв, `50` языков, а также метрики MTEB/MIRACL/Wikipedia.
- Данные о skills Hermes взяты из URL ветки `main`, а не из подтверждённого тега `v0.23.6`.
- Числа `2200` и `1375` подтверждены в находках GPTP по исходному коду, но в этом заходе исходник не открывался повторно.

**hypothesis**

- SQLite FTS5 с BM25 будет достаточным первым уровнем поиска для локальной памяти Hermes на данной ВМ.
- Векторный поиск следует вводить лишь после теста качества retrieval и RSS/latency-замера на целевой ВМ.
- Если embeddings окажутся необходимы для русскоязычной памяти, мультиязычная MiniLM — кандидат для отдельного теста, а не установленный выбор.

---

## Рекомендуемая архитектура

### Слои

1. **Working memory**
   - текущая задача;
   - короткое резюме сессии;
   - отобранные результаты поиска;
   - выбранный `SKILL.md`;
   - минимальный контекст для текущего шага.

2. **Episodic memory**
   - append-only event log;
   - штатная история Hermes в SQLite;
   - `session_search` через FTS5;
   - артефакты инструментов и файловые результаты.

3. **Semantic memory**
   - устойчивые факты, настройки среды, ограничения, источники и предпочтения;
   - краткие записи в `MEMORY.md` и `USER.md`;
   - при росте объёма — локальная SQLite-таблица с FTS5 и полями источника, времени, области применимости и статуса.

4. **Procedural memory**
   - локальная библиотека skills;
   - каждый skill содержит входные условия, шаги, ожидаемый результат, ограничения и критерий проверки;
   - skill подгружается прогрессивно, только для релевантной задачи.

5. **Maintenance and evaluation**
   - компакция завершённых сессий;
   - дедупликация фактов;
   - обнаружение конфликтов;
   - маркировка устаревания;
   - проверяемые сценарии retrieval и использования контекста.

```mermaid
flowchart TD
    User[Пользователь]
    Agent[HermesAgent]
    RemoteModel[УдаленнаяМодель]

    Working[WorkingMemory]
    Summary[SessionSummary]
    MemoryFiles[MEMORYmdUSERmd]

    EventLog[AppendOnlyEventLog]
    StateDB[HermesStateDB]
    FTS[SQLiteFTS5BM25]
    Files[TaskFilesArtifacts]

    Skills[SkillLibrary]
    SkillFile[SKILLmd]

    Retrieve[RetrieveAndAssembleContext]
    Act[ToolAction]
    Observe[ObservationFilter]
    Reflect[VerifiedReflection]
    Consolidate[MemoryMaintenance]
    Evaluate[MemoryEvaluation]

    User --> Agent
    Agent --> Retrieve
    Retrieve --> Working
    Retrieve --> Summary
    Retrieve --> MemoryFiles
    Retrieve --> FTS
    Retrieve --> Skills
    Skills --> SkillFile

    Working --> RemoteModel
    Summary --> RemoteModel
    MemoryFiles --> RemoteModel
    SkillFile --> RemoteModel
    RemoteModel --> Agent

    Agent --> Act
    Act --> Observe
    Observe --> EventLog
    Observe --> StateDB
    Observe --> Files
    EventLog --> FTS
    StateDB --> FTS

    Agent --> Reflect
    Reflect --> Summary
    Reflect --> Consolidate
    Consolidate --> MemoryFiles
    Consolidate --> FTS
    Consolidate --> Skills

    FTS --> Evaluate
    MemoryFiles --> Evaluate
    Skills --> Evaluate
```

### Циклы

- **Онлайн-цикл на задачу:** поиск → сборка минимального контекста → вызов удалённой модели → действие → фильтрация наблюдения → запись события.
- **Цикл рефлексии:** только после проверяемой ошибки, отрицательной оценки или завершения важной задачи.
- **Цикл консолидации:** извлечение кандидатов в факты и процедуры → проверка источника и конфликта → обновление краткой памяти либо skill.
- **Цикл оценки:** отдельно проверять поиск, включение найденного факта в prompt и корректное использование факта в ответе.

### Решения для ограничений ВМ

- Не добавлять [внешний провайдер] или [внешний провайдер] как сервисы.
- Не поднимать отдельную векторную БД на P0.
- Не держать embedding-модель в памяти без измерения RSS.
- Не включать полный event log, все skills и все результаты инструментов в каждый запрос к удалённой модели.
- Не заменять файловые артефакты только векторным индексом.

---

## Roadmap

### P0 — встроенная локальная память без embeddings

1. Использовать `MEMORY.md` для устойчивых технических фактов и ограничений среды.
2. Использовать `USER.md` только для предпочтений и явных пользовательских настроек.
3. Оставить Hermes `state.db` и `session_search` основой episodic memory.
4. Ввести append-only event log для задач, действий, результатов инструментов и файловых артефактов.
5. Создать локальную skill library из Markdown-файлов:
   - назначение;
   - условия применения;
   - последовательность шагов;
   - критерий успешного результата;
   - известные ограничения.
6. Добавить краткое резюме активной сессии и обновлять его при смене подзадачи или после завершения существенного этапа.
7. Добавить минимальные поля для каждой устойчивой записи: источник, дата, scope, статус, признак устаревания.
8. Включить ограниченное хранение завершённых сессий и периодическую очистку/обслуживание SQLite, используя документированные `retention_days`, `auto_prune`, `vacuum_after_prune`.

### P1 — локальный FTS5-слой и оценка качества

1. Создать отдельную SQLite-таблицу для semantic memory, если `MEMORY.md` и `USER.md` перестают покрывать объём устойчивых фактов.
2. Использовать FTS5/BM25 для поиска по фактам, заметкам, резюме и метаданным артефактов.
3. Проверить `detail=column` или `detail=none`, если размер FTS-индекса становится существенным.
4. Добавить явный retrieval budget: ограничение числа фрагментов, их размера и состава контекста.
5. Создать проверяемый набор сценариев:
   - поиск точного факта;
   - поиск предпочтения пользователя;
   - восстановление процедуры;
   - конфликт двух фактов;
   - устаревшая запись;
   - корректное игнорирование нерелевантной памяти.
6. Выполнить RSS-замер Hermes, SQLite и фоновой компакции на ВМ `1 CPU / 2 GB RAM`.

### P2 — векторный поиск только при подтверждённой необходимости

1. Сравнить FTS5-only с векторным retrieval на одном локальном наборе русскоязычных задач.
2. Измерить RSS, время индексации, время поиска и размер диска для каждого варианта.
3. При выборе векторной БД сравнить LanceDB и Chroma на целевой ВМ; не считать преимущество подтверждённым до замера.
4. При необходимости локальных русскоязычных embeddings протестировать `sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2`.
5. Рассмотреть `sqlite-vec` как вариант векторного слоя внутри SQLite.
6. Не внедрять постоянный embedding worker, если качество FTS5 удовлетворяет тестовые сценарии.

---

## Источники

- https://cs329z.stanford.edu/
- https://www.youtube.com/playlist?list=PLPRcF5HR02_U
- https://www.youtube.com/watch?v=qh5tP6PBZ6U
- https://www.youtube.com/watch?v=JC_pLC5EX_w
- https://web.stanford.edu/class/cs329z/slides/lecture02.pdf
- https://web.stanford.edu/class/cs329z/slides/lecture03.pdf
- https://web.stanford.edu/class/cs329z/slides/lecture06.pdf
- https://web.stanford.edu/class/cs329z/slides/lecture07.pdf
- https://raw.githubusercontent.com/NousResearch/hermes-agent/v0.23.6/tools/memory_tool_store.py
- https://raw.githubusercontent.com/NousResearch/hermes-agent/v0.23.6/tools/memory_tool.py
- https://raw.githubusercontent.com/NousResearch/hermes-agent/v0.23.6/tools/session_search_tool.py
- https://github.com/NousResearch/hermes-agent/blob/main/website/docs/user-guide/features/skills.md
- https://github.com/NousResearch/hermes-agent/blob/main/website/docs/user-guide/features/memory.md
- https://github.com/NousResearch/hermes-agent/blob/main/website/docs/user-guide/sessions.md
- https://www.sqlite.org/fts5.html
- https://sqlite.org/fts5.html
- https://github.com/asg017/sqlite-vec
- https://docs.trychroma.com/docs/run-chroma/clients
- https://github.com/chroma-core/chroma/blob/main/pyproject.toml
- https://docs.trychroma.com/docs/embeddings/embedding-functions
- https://github.com/lancedb/lancedb/blob/main/python/pyproject.toml
- https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2
- https://huggingface.co/BAAI/bge-small-en-v1.5
- https://huggingface.co/intfloat/e5-small
- https://huggingface.co/sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2
- https://arxiv.org/abs/2303.11366
- https://arxiv.org/abs/2305.16291

---

## Статусы и пробелы

### confirmed

- Локально извлечены outline L06 и L07; номера слайдов выше соответствуют этому outline.
- Видео не просмотрены.
- Субтитры не получены из-за HTTP 429 / bot check.
- Hermes `v0.23.6`, локальная память, ВМ `1 CPU / 2 GB RAM`, удалённая модель — принятые ограничения.
- [внешний провайдер] и [внешний провайдер] как сервисы отвергнуты.
- `session_search` Hermes основан на SQLite FTS5.
- SQLite FTS5 и локальные файлы Hermes не требуют отдельного memory-сервиса.

### indirect

- В этом заходе не сверялись HTML-статьи и model cards; численные результаты из GPTP помечены indirect.
- Не сверены численные результаты статей Voyager, Reflexion и исследований memory benchmarks.
- Не сверены числовые показатели и размеры embedding-моделей по HTML/model card.
- Skills-документация Hermes использует URL ветки `main`, а не непосредственно `v0.23.6`.
- Утверждения GPTP о сравнении Chroma, LanceDB и embedding-моделей не заменяют измерение на целевой ВМ.

### hypothesis

- P0 с Hermes local memory, SQLite FTS5, файловым event log, компактными резюме и skill library является предпочтительной стартовой архитектурой.
- FTS5/BM25 может исключить необходимость embeddings для части задач.
- LanceDB может оказаться предпочтительнее Chroma при обязательном переходе к векторному поиску, но это требует измерения на целевой ВМ.
- Мультиязычная MiniLM может быть кандидатом для русского векторного поиска, если FTS5 окажется недостаточным.

### Непокрытые пробелы

- RSS-замер не выполнялся.
- Нет субтитров и транскриптов видео.
- Видео лекций не просмотрены.
- Числа из статей не сверены по HTML в этом заходе.
- Выполнен fan-out `13` запросов.
- Нет benchmark Hermes с удалённой моделью на ВМ `1 CPU / 2 GB RAM`.
- Нет воспроизводимого сравнения FTS5, `sqlite-vec`, Chroma и LanceDB на целевой ВМ.
- Нет измерений latency, RAM, диска и качества retrieval для русскоязычного корпуса.
