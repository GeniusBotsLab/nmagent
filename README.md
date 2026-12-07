# Нейромес — агент «ноунейм» (NM)

Нейромес — это установка [Hermes Agent](https://github.com/NousResearch/hermes-agent) (Nous Research) на виртуальной машине **hermes-lab-nous**. Агент называется **ноунейм** (NM). В Telegram отвечает как нейромес / ноунейм.

Модель по умолчанию: `gpt-5.6-terra` через провайдера **neuromedia**. Также доступна `gpt-6-luna`.

Этот репозиторий — документация и план переноса команды Grok-ботов (AllIN, Программист, Апорт, Лин) в Hermes. Код и секреты сюда не кладём. Изменения — ветка и pull request, в `main` не пушим напрямую, мержить только после явного «да» Князя.

## Документы

| Файл | О чём |
|---|---|
| [docs/01-migration-plan.md](docs/01-migration-plan.md) | План переноса стека Grok-ботов в Hermes и дополнение: что добавляют Апорт и Программист |
| [docs/02-aport-research.md](docs/02-aport-research.md) | Исследование Апорта: сравнение Hermes и Grok-ботов, пробелы, CS329Z, ограничения |
| [docs/03-programmer-architecture.md](docs/03-programmer-architecture.md) | Архитектура Программиста: профили, шина, лимиты, этапы и решения для Князя |
| [docs/04-frankenstein-plan.md](docs/04-frankenstein-plan.md) | План сборки «Франкенштейн» для агента «ноунейм»: этапы, конфиг, cron, решения для Князя |
| [docs/04b-programmer-frankenstein.md](docs/04b-programmer-frankenstein.md) | Полный план Программиста по «Франкенштейну» |
| [docs/04-stanford-cs329z.md](docs/04-stanford-cs329z.md) | Курс Stanford CS329Z: как нейромесу разбирать лекции по транскриптам |
| [docs/05-understanding.md](docs/05-understanding.md) | Понимание: проактивная помощь Князю, долгая память, девиз «Чтоб заебись было» |
| [docs/06-infra-notes.md](docs/06-infra-notes.md) | Ресурсы ВМ, пределы встроенной памяти Hermes, что усилить |
| [logos/README.md](logos/README.md) | Ранние эскизы логотипа Нейромеса (4 варианта) |
| [logos/noname/README.md](logos/noname/README.md) | Знак агента «ноунейм» (NM): три варианта SVG/PNG |

## Логотипы

Знак «ноунейм» — в [logos/noname/](logos/noname/). Ранние эскизы Нейромеса — в [logos/](logos/) и [logos/nm/](logos/nm/).

## Правила

- Секреты, ключи, токены, идентификаторы Telegram и реквизиты доступа к машине в репозиторий не класть.
- Папку `bots/seller/` и прод не трогать.
- Публикации, письма, оплаты, мерж в `main` — только после явного «да» Князя.
