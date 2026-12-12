# Исправления upstream и правила переноса

Дополнение Forma Shell к `dabstractor/quickshell-skill`, под LGPL-3.0. Это справка, а не QML-реализация.

## Важные уточнения

- Для настройки Wayland-свойств `PanelWindow` используй его attached API `WlrLayershell`, а не предполагай, что требуется отдельное окно. В [документации v0.2.1](https://quickshell.org/docs/v0.2.1/types/Quickshell.Wayland/WlrLayershell/) явно описан attached object. Snapshot показывает superclass `PanelWindow`, но не отражает attached-контракт в flags: одних метаданных генератора недостаточно. Проверяй правила конкретной установленной версии.
- `import Quickshell.Io` без номера **не закрепляет версию**. Воспроизводимость требует записи используемых версий Qt/Quickshell и их API.
- `id` не является глобальной ссылкой и не экспортируется из произвольного экземпляра компонента. Однако lexical/creation context и bound delegates допускают обращения к внешним id в определённых случаях. Утверждение «id никогда не пересекает Component» слишком категорично; предпочитай явные свойства/required properties.
- `pragma Singleton` не означает, что во всех случаях допустим только корневой `Quickshell.Singleton`: существуют Qt `QtObject`-singleton и правила модулей/qmldir. Используй механизм, подтверждённый окружением.
- Не импортируй все перечисленные upstream service modules «на всякий случай». Наличие модулей зависит от версии и сборки. UI Forma Shell не подключает системные сервисы напрямую.
- Не переносить state и системные Process в `shell.qml`, даже если это показано в учебном примере upstream.

## Сопоставление браузера и Qt Quick

| Browser | Направление переноса |
| --- | --- |
| Flex/grid | RowLayout/ColumnLayout/GridLayout с явными constraints, без конфликтующих anchors. |
| Content-based size | implicitWidth/implicitHeight, text metrics; отдельно preferred и ограничение окна. |
| CSS variables | Semantic theme properties через утверждённый crosswalk. |
| DOM events | Qt signals/input handlers с отдельным keyboard focus и доступными действиями. |
| CSS transitions | Behavior или States/Transitions; не включать оба для конкурирующего управления без проверки. |
| CSS alpha/easing/font metrics | Явное преобразование, не буквальная подстановка. |
| Window chrome/z-index | Реальные окна и Wayland layer/focus/exclusive-zone политика, не только Item.z. |
| backdrop-filter/shadow | Проверяемая платформенная возможность и Qt effect; не предполагать compositor blur везде. |

Layout, input и surface geometry проверяются раздельно. Тень не должна создавать неожиданную область ввода; невидимая поверхность не должна блокировать приложения. Масштаб Qt обычно уже учтён в логических размерах — не применяй DPR второй раз.

Сверяй browser/native в default, focused, pressed, disabled, unavailable, long-text и reduced-motion состояниях. Сохраняй перечень используемых файлов и лицензий ресурсов. Установка этого скилла не создаёт эти файлы и состояния.
