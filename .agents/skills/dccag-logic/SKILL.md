---
name: dccag-logic
description: Работа первого агента над логикой, ИИ, уровнями и тестами «Врат Бездны» в dccag_ai. Не применять для создания моделей и анимаций.
---

Отвечай по-русски. Из корня репозитория запусти `bash .agents/skills/dccag-logic/scripts/check.sh status`.
При возобновлении работы сверь AGENT_HANDOFF.md и согласованный этап ROADMAP.md. Для поиска точек входа используй rg по ARCHITECTURE.md и source. Для тактики смотри AI_DESIGN.md, для уровней начни с source/dungeon_gen.go и source/biomes.go.
Оставь модели и соседний dccag_3d второму агенту. Добавляй в Git только свои файлы по имени.
После изменений Go запусти `bash .agents/skills/dccag-logic/scripts/check.sh test`. Для выборки добавь после test аргументы go test, например -run TestCampaign. При сбое изучи нужный фрагмент сохранённого журнала. Этот запуск проверяет рабочую копию Go. Для интеграционных проверок следуй AGENT_HANDOFF.md с отдельным профилем и сохранением исходного бинарника.
