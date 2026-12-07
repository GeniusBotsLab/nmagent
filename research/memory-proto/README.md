# Прототип локальной памяти nmagent (проверено на обычной машине, не на ВМ)

- `schema.sql` — схема SQLite: записи, источники, связи, журнал, FTS5 (векторная таблица `mem_vec` создаётся отдельно, см. `test_schema.py`).
- `test_schema.py` — проверка схемы: дедупликация, изоляция namespace в FTS и в sqlite-vec, обновление индекса, скорость KNN на 2000 векторов.
- `emb.py` — замер локальной модели эмбеддингов `multilingual-e5-small` (int8, ONNX): размерность, задержка, пиковая память.

Зависимости: `sqlite-vec`, `onnxruntime`, `tokenizers`, `numpy`. Модель скачивается с Hugging Face (`Xenova/multilingual-e5-small`, файлы `onnx/model_int8.onnx`, `tokenizer.json`) в каталог `e5/`.
Описание и результаты: [docs/07-local-memory.md](../../docs/07-local-memory.md).
