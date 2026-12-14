# Дизайн-скиллы Forma Shell

Подготовлено 2026-12-12. Установлено семь скиллов в `.opencode/skills/`; шесть адаптированы из внешних источников, `ui-geometry-audit` — оригинальный скилл проекта. Они предназначены для будущих задач на дизайн и реализацию; установка не создаёт интерфейс, тему, прототипы или QML-компоненты.

**OpenCode распознаёт все семь скиллов.** Python API lookup проверен. **Node.js отсутствует**, поэтому runtime Visual Companion не запускался; выполнена только статическая проверка его кода. Зависимости не устанавливались.

## Установленный набор

| ID / каталог | Назначение | Оригинальный источник | Основные изменения |
| --- | --- | --- | --- |
| `forma-design-brief` | Требования, сценарии UX, альтернативы и согласование брифа. | [obra/superpowers — brainstorming](https://github.com/obra/superpowers/blob/522986dabe61efd8bee711a6ffe30df679cf6195/skills/brainstorming/SKILL.md) | Desktop-поверхности, фокус, мониторы, состояние сервисов; убраны обязательные субагенты, коммиты и вызов отсутствующего `writing-plans`. |
| `forma-ui-design` | Современный UI/UX, типографика, роли цвета, иерархия, геометрия, пропорции, состояния и анимации. | [Anthropic — frontend-design](https://github.com/anthropics/skills/blob/c82f95bc9d46711013adb11f692bcd915f559ce0/skills/frontend-design/SKILL.md) | Сохранены предметный подход, двухпроходное планирование, осмысленная типографика и сдержанное движение; сайт/hero/mobile-first заменены desktop-сценариями, DPR, кириллицей и Qt/Wayland-ограничениями. |
| `forma-design-tokens` | Дизайн-система, семантические токены, компонентные геометрические наборы, единый источник и соответствие CSS/QML. | [OpenDesign — token-map](https://github.com/nexu-io/open-design/blob/5898d2fe6b4fe3696dac5b813a52a2ddeabbff45/plugins/_official/atoms/token-map/SKILL.md), [design-system-anatomy](https://github.com/nexu-io/open-design/blob/5898d2fe6b4fe3696dac5b813a52a2ddeabbff45/.claude/skills/od-contribute/references/design-system-anatomy.md) | Сохранены семантические основания, unmatched и collisions; убрана зависимость от OD daemon/GenUI. Добавлены `theme/`, единицы, alpha, font metrics и motion-токены. |
| `forma-html-prototype` | Интерактивные HTML-прототипы и сравнение вариантов в браузере. | [obra/superpowers — visual-companion](https://github.com/obra/superpowers/blob/522986dabe61efd8bee711a6ffe30df679cf6195/skills/brainstorming/visual-companion.md) | Сохранены сервер, helper и frame. Пути перенесены в `previews/`; исключены внешний брендинг и запуск команд, сервер ограничен loopback. Есть самостоятельный HTML-режим без сервера. |
| `forma-design-review` | Визуальное ревью, свидетельства, приоритеты исправлений, проверка native parity; для QML — совместно с `ui-geometry-audit`. | [OpenDesign — critique](https://github.com/nexu-io/open-design/blob/5898d2fe6b4fe3696dac5b813a52a2ddeabbff45/design-templates/critique/SKILL.md) | Сохранены пять измерений и Keep/Fix/Quick wins; вместо презентаций и обязательного radar HTML — desktop-состояния и Markdown. Для непроверенного допускается `N/A`, а не выдуманная оценка. |
| `forma-qml-handoff` | Перенос утверждённых макетов в Quickshell / Qt Quick / QML с обязательным геометрическим контрактом. | [dabstractor/quickshell-skill](https://github.com/dabstractor/quickshell-skill/blob/d3b231ca358e045df79cab560f41660772fb32be/SKILL.md), [Chaldea — widget guide](https://github.com/Aleph1-9012/Chaldea/blob/0c0f0568555f77ec6ce4766ad192881cd3f41d00/docs/widget-guide.md) | Сохранены offline API lookup, JSON типов и генератор-декодер. Добавлены handoff, границы модулей, проверка версий, browser/native parity; исключены starter shell, чужие виджеты и прямые compositor API в UI. |
| `ui-geometry-audit` | Обязательный перед завершением QML аудит геометрии: видимые отступы и симметрия, центрирование, радиусы, DPR, чёткость иконок, состояния и анимации. | Оригинальный скилл Forma Shell, внешний upstream отсутствует. | Написан под реальные QML/Wayland-проверки: измерения по скриншотам в исходном разрешении, матрица состояний, animation frames, обязательный цикл исправления и повторного измерения. |

Все активные инструкции переведены и адаптированы под проект. Это производные от перечисленных существующих материалов, а не новый набор без источников. В каждом каталоге `SOURCES.json` закрепляет upstream commit, пути файлов и изменения; исходные инструкции сохранены без изменений в `upstream/*.txt` для сверки.

## Разделение ответственности и порядок работы

```text
forma-design-brief
        ↓
forma-ui-design ↔ forma-design-tokens
        ↓
forma-html-prototype
        ↓
forma-design-review → исправления и повторная проверка
        ↓
утверждение конкретной версии макета
        ↓
forma-qml-handoff — только по поручению на handoff/реализацию
        ↓
ui-geometry-audit — обязательные измерения, состояния, анимации
        ↓
forma-design-review — проверка native parity
```

Это рекомендуемый процесс для существенной новой поверхности. Для любого QML-изменения `ui-geometry-audit` обязателен перед завершением.

- **Бриф** определяет задачу; **UI-дизайн** — визуальные и поведенческие решения.
- **Токены** владеют именами, значениями и преобразованиями; UI-дизайн не создаёт независимую копию системы.
- **HTML** отвечает за проверяемый прототип; **QML-handoff** — за его native-перенос.
- **Ревью** оценивает результат и не меняет концепцию без поручения.
- Типографика, цвет, геометрия и motion объединены в одном скилле UI-дизайна: отдельных конкурирующих скиллов с теми же обязанностями нет.

Для будущего явного вызова в OpenCode можно упомянуть `@forma-design-brief`, `@forma-html-prototype` и другие ID из таблицы.

## Изученные источники и решения по отбору

1. **[nexu-io/open-design](https://github.com/nexu-io/open-design)** — изучены дерево репозитория, лицензия, `frontend-design`, `token-map`, anatomy, `web-prototype` с шаблоном/справочниками и `critique`. В набор взяты token-map/anatomy и critique. `web-prototype` не установлен: его seed и layouts ориентированы на landing/marketing, навязывают serif display и содержат лишнюю для оболочки структуру. Вместо него выбран Visual Companion.
2. **[open-design.ai/skills](https://open-design.ai/skills/)** — изучен каталог, категории, ссылки на upstream и предупреждение о mixed terms. Это навигационный каталог, а не единая лицензия. Сторонние навыки с неясными/ограниченными условиями, мобильные, маркетинговые, презентационные и video-production навыки не импортировались.
3. **[PythonOtakus/OpenDesign/frontend-design](https://github.com/PythonOtakus/OpenDesign/tree/main/skills/frontend-design)** — файл на ревизии `12d970eacc8971150e3c76470d2a9afe16dc2ed1` побайтово совпал с версией nexu-io на указанной выше ревизии. Это адаптация Anthropic; отдельная установка дублировала бы ответственность.
4. **[anthropics/skills/frontend-design](https://github.com/anthropics/skills/tree/main/skills/frontend-design)** — выбран непосредственный первоисточник для единственного скилла UI-дизайна; его локальная лицензия Apache-2.0 сохранена.
5. **[obra/superpowers/brainstorming](https://github.com/obra/superpowers/tree/main/skills/brainstorming)** — взят контекстный подход к требованиям и выбору решения, без обязательной установки всего Superpowers и его цепочки скиллов.
6. **[visual-companion.md](https://github.com/obra/superpowers/blob/main/skills/brainstorming/visual-companion.md)** — выделен в самостоятельный скилл прототипирования с необходимым runtime. Shell-launcher и stop-скрипт изучены, но не установлены: запуском управляет OpenCode, автоматическое открытие браузера и рекурсивная очистка `/tmp` не нужны.
7. **[dabstractor/quickshell-skill](https://github.com/dabstractor/quickshell-skill)** — изучены основной скилл, объявление лицензий, CLI-reference и lookup/generator. Включена только необходимая справочная часть. Starter QML, рецепты системных служб и избыточная копия API в Markdown исключены. Qt-derived `qml-*.md` под GFDL-1.3 не включены; используются ссылки на официальную Qt-документацию.
8. **[Aleph1-9012/Chaldea](https://github.com/Aleph1-9012/Chaldea)** — изучены README, структура и документация авторинга/лицензирования. Готовых `SKILL.md` в исследованной ревизии нет: это библиотека интерактивных виджетов и QML-экспорта. Сохранены только документы, полезные для parity и происхождения; код виджетов, native exports, приложение и build toolchain не копировались.

Полные репозитории в проект не загружались. Временные исследовательские загрузки находятся вне проекта, в `/tmp/opencode/forma-design-sources/`.

## Файлы и вспомогательные материалы

Адаптированные из внешних источников скиллы содержат `SKILL.md`, `SOURCES.json`, лицензию и архив исходной инструкции. Оригинальный `ui-geometry-audit` состоит только из `SKILL.md` и не требует внешней лицензии. Дополнительно:

```text
forma-design-tokens/
└── references/semantic-inference-before-after.json

forma-html-prototype/
├── visual-companion.md
└── scripts/
    ├── server.cjs
    ├── helper.js
    └── frame-template.html

ui-geometry-audit/
└── SKILL.md

forma-qml-handoff/
├── NOTICE.md
├── assets/quickshell-types.json
├── scripts/
│   ├── qs_lookup.py
│   └── generate_type_reference.py
├── references/porting.md
└── licenses/
    ├── LGPL-3.0.txt
    ├── GPL-3.0.txt
    └── Chaldea-Apache-2.0.txt
```

Архивы `.txt` не регистрируются как дополнительные скиллы и не являются действующими проектными инструкциями. Ссылки и команды внутри архивов описывают оригинальное окружение и могут указывать на намеренно исключённые части upstream.

Frame — сохранённый общий шаблон инструмента сравнения, а не разработанный интерфейс Forma Shell. Значения из примерного token-map также не являются палитрой проекта.

## Лицензии

| Материал | Проверенные условия | Сохранение |
| --- | --- | --- |
| Brainstorming / Visual Companion | MIT, файл `LICENSE` obra/superpowers с copyright upstream. | В обоих соответствующих каталогах. |
| Anthropic frontend-design | Apache-2.0, локальный `skills/frontend-design/LICENSE.txt`. | `forma-ui-design/LICENSE.txt`. |
| OpenDesign token-map, anatomy, critique | Apache-2.0 корневого репозитория; сохранено указание авторов Open Design contributors. Critique отмечает вдохновение huashu-design; атрибуция сохранена. | `LICENSE` и `SOURCES.json` в соответствующих каталогах. |
| Quickshell skill и type data | README автора объявляет GNU LGPL-3.0; отдельного LICENSE в исследованном репозитории скилла нет. Type data объявлены производными от Quickshell headers. | Исходное объявление в `upstream/README.txt`, LGPL-3.0 и GPL-3.0 из upstream Quickshell, `NOTICE.md`. |
| Документы Chaldea | Apache-2.0; `docs/licensing.md` явно распространяет её на документацию. | Оригинал лицензии и лицензионного пояснения. |

Изменённые файлы отмечены как адаптации, версии и характер изменений записаны. Персональная лицензия всего проекта Forma Shell не назначалась. Условия исходных виджетов Chaldea (0BSD и отдельные third-party terms) не подменены Apache; сами виджеты не распространяются этим набором.

## Проверка безопасности

Проверены полные тексты включённых исполняемых файлов и их локальные зависимости.

### Visual Companion

В оригинальном сервере обнаружены внешний URL бренд-изображения и опциональный запуск browser command через `child_process`, включая `BRAINSTORM_OPEN_CMD`. В адаптации:

- удалены внешний брендинг и чтение manifest всего Superpowers;
- полностью удалён запуск браузера и shell-команд сервером;
- адрес принудительно `127.0.0.1`, настройка внешнего bind исключена;
- сохранены случайный session key, проверка HTTP/WebSocket-аутентификации, проверка WebSocket Origin и owner-only права;
- сохранён отказ обслуживать symlink/hardlink, скрытые имена и файлы вне content directory;
- добавлены явные пути session/content, PID для управления собственным процессом и корректная остановка по SIGTERM/SIGINT;
- helper нормализует явный выбор к сохраняемому полю `choice`;
- frame уважает reduced-motion;
- `.companion/` добавлен в `.gitignore`, поскольку state содержит ключ подключения и события.

Сервер обслуживает доверенный локальный HTML и добавляет JS-helper; это **не sandbox для чужого активного HTML**. Статический аудит не равен полной проверке безопасности. HTTP/WebSocket, файловые границы и остановка ещё требуют smoke-test в среде с Node.js.

Shell-обёртки upstream не включены. В частности, stop-скрипт upstream содержит рекурсивное удаление временного session directory; для проектного процесса оно не требуется.

### Quickshell lookup

`qs_lookup.py` читает bundled JSON и импортирует локальный `generate_type_reference.py` для декодирования type links. Оба используют Python stdlib, не выполняют сетевые запросы или subprocess.

Lookup запускается с `python3 -B`, чтобы не создавать `__pycache__`. Прямой вызов генератора, в отличие от lookup, **записывает** два файла назначения; он нужен только при осознанном обновлении snapshot. Сборка исходных typegen-данных потребует отдельного окружения Quickshell docs и не входит в эту установку.

## Среда исполнения

| Возможность | Требуется | Состояние при проверке |
| --- | --- | --- |
| Обнаружение скиллов | OpenCode с project skill discovery. | Подтверждено в 2.5.0. |
| Бриф, UI-спецификация, токены и текстовый отчёт | Файловые инструменты агента. | Дополнительный runtime не нужен. |
| Самостоятельный HTML-прототип | Современный браузер. | Прототип на этом этапе не создавался, браузерный рендер не проверялся. |
| Visual Companion | Node.js 18+ и браузер; npm-пакеты не нужны. | `node`/`nodejs` отсутствуют. Runtime и JS syntax-check не выполнены. |
| Offline Quickshell API lookup | Python 3, stdlib. | Проверен на Python 3.14.10. |
| Проверка QML | Quickshell, совместимый Qt 6, Wayland-сеанс; `qmllint` для статической проверки. | `qs --version`: 0.3.2, Arch Linux; `qmllint` отсутствует. Оболочка не запускалась. |

Снапшот API содержит 18 модулей и 148 типов. Upstream не указал версию Quickshell в JSON, поэтому его нельзя считать точным API установленной 0.3.2. В `references/porting.md` зафиксированы уточнения про attached API, id scopes, singleton и незакреплённые версии импортов.

## Проверка OpenCode

Формат проверен по [официальной документации V2](https://opencode.ai/docs/skills):

- каждый каталог имеет `SKILL.md` с frontmatter `name` и `description`;
- ID задаётся именем каталога; выбраны уникальные `forma-*`;
- вспомогательные файлы находятся рядом с скиллом;
- дополнительные plugins, agents и project config не нужны;
- внутри `.opencode/skills/` нет лишних root Markdown-файлов, которые могли бы стать случайными скиллами.

Выполнена реальная проверка регистрации через API сервиса с указанием рабочего каталога:

```bash
opencode api get '/api/skill?location%5Bdirectory%5D=%2Fhome%2Ftony%2FProjects%2FForma%20Shell'
```

Ответ содержит все семь ID из таблицы, непустые описания/тела и пути именно из текущего проекта. Harness также добавил их в список доступных скиллов. Это подтверждает discovery, а не только правильное написание YAML.

Повторная проверка в другом окружении выполняется с его абсолютным `location[directory]`. Если после переноса скилл не появился, сначала проверь путь, permissions и дубликаты ID; при необходимости используй `/reload`.

## Обновление

1. Выбери новый upstream commit, не заменяй текущие адаптации слепым копированием.
2. Сравни исходники и лицензионные условия с `SOURCES.json` и архивами.
3. Перенеси релевантные изменения с сохранением границ ответственности Forma Shell.
4. Повтори аудит изменённых скриптов, проверку локальных зависимостей и runtime-check в доступной среде.
5. Обнови provenance, отметки адаптаций и этот документ; проверь discovery в OpenCode.

Обновление скиллов не разрешает разработку интерфейса, создание агентов или изменение пользовательской системной конфигурации.
