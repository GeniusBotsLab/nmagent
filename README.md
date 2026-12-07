# nmagent v1 Frankenstein — собираем на базе Hermes Agent, диджей-подход

Продукт nmagent (neuromedia agent), версия 1 — Frankenstein. Собирается на базе Hermes Agent, но будет сильно доработан — от Гермеса ничего не останется. Диджей-подход: берём лучшие куски отовсюду (ElizaOS, Letta, OpenClaw, grok-bots, CS329Z).

nmagent — это установка Hermes Agent (автор — Nous Research, MIT) на виртуальной машине **hermes-lab-nous**. В Telegram отвечает как nmagent.

Модель по умолчанию: `gpt-5.6-terra` через провайдера **neuromedia**. Также доступна `gpt-6-luna`.

Этот репозиторий — документация и план переноса команды Grok-ботов (AllIN, Программист, Апорт, Лин) в Hermes. Код и секреты сюда не кладём. Изменения — ветка и pull request, в `main` не пушим напрямую, мержить только после явного «да» Князя.

## Документы

| Файл | О чём |
|---|---|
| [docs/01-migration-plan.md](docs/01-migration-plan.md) | План переноса стека Grok-ботов в Hermes и дополнение: что добавляют Апорт и Программист |
| [docs/02-aport-research.md](docs/02-aport-research.md) | Исследование Апорта: сравнение Hermes и Grok-ботов, пробелы, CS329Z, ограничения |
| [docs/03-programmer-architecture.md](docs/03-programmer-architecture.md) | Архитектура Программиста: профили, шина, лимиты, этапы и решения для Князя |
| [docs/04-frankenstein-plan.md](docs/04-frankenstein-plan.md) | План сборки nmagent v1 Frankenstein: этапы, конфиг, cron, решения для Князя |
| [docs/04b-programmer-frankenstein.md](docs/04b-programmer-frankenstein.md) | Полный план Программиста по nmagent v1 Frankenstein |
| [docs/04-stanford-cs329z.md](docs/04-stanford-cs329z.md) | Курс Stanford CS329Z: как nmagent разбирать лекции по транскриптам |
| [docs/05-understanding.md](docs/05-understanding.md) | Понимание: проактивная помощь Князю, долгая память, девиз «Чтоб заебись было» |
| [docs/06-infra-notes.md](docs/06-infra-notes.md) | Ресурсы ВМ, пределы встроенной памяти Hermes, что усилить |
| [logos/README.md](logos/README.md) | Логотипы будут позже |

## Логотипы

Логотипы будут позже. См. [logos/README.md](logos/README.md).

## Правила

- Секреты, ключи, токены, идентификаторы Telegram и реквизиты доступа к машине в репозиторий не класть.
- Папку `bots/seller/` и прод не трогать.
- Публикации, письма, оплаты, мерж в `main` — только после явного «да» Князя.
