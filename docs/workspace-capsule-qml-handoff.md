# Workspace capsule — QML handoff

Утверждённые макеты: `previews/workspace-stack/index.html` (галерея капсулы) и
`previews/shell-direction/index.html` (сценарии drag). Компонент перенесён в QML
и встроен в Ambient вместе с переносом окон и перестановкой внутри капсулы.

## Назначение

Горизонтальная капсула предпросмотра приложений пространства. Используется как
ghost при перетаскивании пространства. Номер, счётчик и подписи не показываются.
Максимум пять приложений, без наложений.

## Файлы

- `modules/bar/components/WorkspaceCapsule.qml` — компонент капсулы и ghost.
- `modules/bar/components/WindowDragGhost.qml` — ghost одного окна (26 px).
- `modules/bar/components/DragGhostWindow.qml` — отдельная click-through
  overlay-поверхность 160 × 40 для ghost (не расширяет бар и не попадает под
  blur-правило `forma-bar`).
- `modules/bar/widgets/AmbientWorkspaces.qml` — пространства, окна, drag-состояния
  и пунктирные цели.
- `modules/bar/components/AmbientWindowStrip.qml` — лента окон активного
  пространства, лоток вставки и притухание источника.
- `modules/bar/Bar.qml` — расширенная поверхность и слой ghost поверх бара.
- `theme/Metrics.qml` — `workspaceCapsuleMaxApps`, `workspaceCapsuleEmptyDot`,
  `workspaceDrop*`.
- `theme/Theme.qml` — `opacityDragGhost`, `opacityWorkspaceSource`,
  `opacityDropFill`.
- `tests/workspace-capsule/` — native-проверка капсулы 1×/4×/ghost.
- `tests/ambient-drag/` — автоматическая проверка ширины ленты, состояний
  reorder/outside и геометрии лотка (54 assert).

## Геометрия

| Параметр | Значение |
| --- | --- |
| Высота капсулы | `Metrics.capsuleHeight` = 26 |
| Радиус | 13 |
| Ячейка приложения | `Metrics.ambientWindowCell` = 22 |
| Иконка | `Metrics.ambientWindowIcon` = 18 |
| Зазор | `Metrics.ambientWindowGap` = 5 |
| Шаг | `cell + gap` = 27 |
| Крайний inset | `ambientNestedPadding + borderWidth` = 2 |
| Ширина | `2 * inset + n * cell + (n - 1) * gap` = `27n - 1` |
| 1–5 приложений | 26 / 53 / 80 / 107 / 134 |
| Пусто | капсула 26, точка 6 |
| Ghost | 70 % (`Theme.opacityDragGhost`) |
| Источник | 35 % (`Theme.opacityWorkspaceSource`) |
| Лоток вставки | 22 × 22, пунктир `1.5 / 2`, заливка 8 % |

Видимые границы: `borderWidth` входит в inset. Ячейки прижаты к внутренней
границе на 2 px, между иконками ровно 5 px. Никаких наложений и z-порядка.

## Состояния

- empty — капсула 26 с точкой 6 px, `opacitySubtle`;
- 1–5 приложений — ряд иконок; ширины 26–134;
- больше пяти — показываются первые пять без цифр и счётчиков;
- ghost — та же капсула с `opacity` 0.70; источник в Ambient притухает отдельно;
- reorder — источник скрыт, остальные иконки сдвигаются на шаг 27, в месте
  вставки появляется пунктирный лоток 22 px; ширина ленты не меняется;
- outside rail — reorder выключен, лоток скрыт, источник остаётся скрытым;
- пунктирная цель пространства — кольцо 16 px на точке или контур 26 px на
  активной капсуле.

## Данные и контракт drag

`property var apps`: массив записей `AppService.runningWindowsFor` —
`{address, appId, title, iconSource, iconRect}`. Порядок массива сохраняется,
показываются первые пять. Иконки — реальные системные; fallback — `Icon` с
именем `app`.

Команды проходят по цепочке `AmbientWorkspaces` → `AppService` →
`CompositorService` → `HyprlandAdapter`; UI не импортирует адаптер:

- `AppService.moveWindowToWorkspace(address, workspaceId)` —
  `hl.dsp.window.move({ workspace, window, follow = false })` (Lua) или
  `movetoworkspacesilent`; вызов уходит напрямую через `Quickshell.execDetached`
  без очереди фокуса и без `no_warps`: фокус, курсор и активное пространство не
  меняются. `CompositorService` сразу применяет оптимистичное перемещение
  (`pendingMoves`), поэтому точка занятости и лента обновляются в кадре drop;
- `AppService.reorderWindow(screen, address, insertion)` — сервис читает
  пространственный порядок, строит цепочку соседних обменов и сразу сохраняет
  оптимистичный порядок (`pendingOrders`), чтобы бар не ждал ~500 мс анимации
  раскладки;
- `HyprlandAdapter.reorderWindow(address, targets)` — один
  `hyprctl eval` с `hl.config({ cursor = { no_warps = true } })` и вызовами
  `hl.dispatch(hl.dsp.window.swap({ window = "address:0x…", target =
  "address:0x…" }))`. Явный source/target не требует фокуса: активное окно,
  скроллинг и курсор не меняются. `no_warps` снимается таймером после
  завершения анимации (~900 мс), чтобы Hyprland не варпил указатель при
  перекладке;
- `AppService.activateWindow` / `dispatchWorkspace` — Lua-вызов
  `hl.config(no_warps) + hl.dispatch(focus)` в одном eval; действие происходит
  сразу (≈15 мс вместо ~200 мс), восстановление `no_warps` отложено на 250 мс
  и не блокирует следующий клик;
- `dragThreshold` остаётся 6 px; ghost следует за указателем без задержки.

Оптимистичные `pendingMoves`/`pendingOrders` живут 1.8 с и затем снимаются,
когда Hyprland уже отдаёт актуальные позиции/пространства. Порядок окон в
Ambient — пространственный (x, затем y); обмены соседями дают ровно ту вставку,
которую показывает лоток.

Правый drag пространства меняет реальные ID в Hyprland:
`AmbientWorkspaces.finishWorkspaceDrag` → `AppService.swapWorkspaces` →
`CompositorService.swapWorkspaces` → `HyprlandAdapter.swapWorkspaceIds`.
Два существующих workspace обмениваются ID через временный ID. Drop на пустой
слот не создаёт новый workspace: `HyprlandAdapter.moveWorkspaceToEnd` сдвигает
диапазон существующих ID влево, а источник ставит на старший ID. Набор ID не
меняется, поэтому модель Quickshell остаётся стабильной, а источник оказывается
непосредственно перед пустым слотом. Во всех случаях ID сфокусированного окна
пересчитывается и фокус возвращается на него в том же Lua-eval. После операции
`workspaceRefresh` обновляет модель; активное пространство выводится из
workspace сфокусированного окна, потому что `monitor.activeWorkspace` в
Quickshell не обновляется после `change_id`.

## Исправленные причины деформации и задержек

- `DragHandler` по умолчанию двигает родительский Item. Без `target: null` слот
  и плитка окна смещались обработчиком, ломая x-binding, и оставались
  смещёнными после жеста. Оба `DragHandler` теперь имеют `target: null`.
- `slotWindows` был копией, которую перезаписывали `Timer`/`onActiveChanged`,
  что уничтожало binding после первого переноса. Теперь это чистый binding на
  `root.allWindows`; ширина ленты и `scroll` пересчитываются сразу.
- `movetoworkspacesilent` заменён Lua-вызовом с `follow = false`: при переносе
  окно не утаскивает фокус и активное пространство на цель.
- Прямоугольник `iconRect` больше не хранится ролью `ListModel` (числовые
  `iconX/iconY/iconW/iconH`), поэтому предупреждение
  `Can't create role for unsupported data type` исчезло.
- Активная подложка скрывается, когда перетаскивается именно сфокусированное
  окно, и следует за визуальной позицией остальных плиток при reorder.
- **Задержка drag:** раньше поверхность бара на время drag расширялась до всего
  экрана (1908 × 1074) и попадала под Hyprland blur-правило `forma-bar`;
  каждый кадр перерисовывал и размывал полный экран. Теперь бар всегда 34 px, а
  ghost живёт в отдельной overlay-поверхности 160 × 40 (`forma-drag`,
  `ExclusionMode.Ignore`, пустой input-mask). Она не расширяется, не попадает
  под blur, двигается через layer-shell margins без пересоздания (Layer ID
  остаётся тем же), центр совпадает с указателем с точностью ≤ 0.5 px.
- **Задержка после drop:** порядок окон в Hyprland меняется по IPC только после
  ~500 мс анимации, а фокусные вызовы ждали 150 мс перед dispatch. Добавлены
  оптимистичные `pendingMoves`/`pendingOrders` (бар обновляется через 2 мс) и
  прямые Lua-dispatch без предварительного sleep.
- **Синхронизация с горячими клавишами:** `movewindow` в scrolling layout может
  не давать события геометрии, а `activewindowv2` приходит сразу. Адаптер
  делает toplevel-refresh через 8 мс, затем сравнивает подпись
  адрес/workspace/x/y и поднимает `workspaceActivity` через 12 мс только при
  реальном изменении. Полоса обновляется примерно за 16 мс вместо ~435 мс;
  периодический fallback 250 мс остаётся для изменений без события, но не
  вызывает лишних пересборок при неизменной подписи.
- **Поведение окон при reorder:** раньше окно фокусировалось, затем шла серия
  `window.swap` с паузами 140 мс, из-за чего менялся фокус, прокручивалась
  лента и курсор варпился к центру активного окна. Теперь один eval с явными
  `window`/`target`, без смены фокуса; `no_warps` защищает курсор на время
  анимации раскладки.

## Проверка

- `tests/workspace-capsule/run.sh` — native grab капсулы (26/53/80/107/134,
  ghost 70 %, без наложений);
- `tests/ambient-drag/run.sh` — 54 assert: ширины, шаг 27, reorder-раскладка
  `source 0 → insertion 2` (визуальные индексы `2,0,1,3`, лоток x = 54,
  источник opacity 0), состояние outside rail, активная подложка, ширины
  `WorkspaceCapsule`;
- синтетические сценарии на живом экране HDMI-A-1 (отдельные экземпляры
  Quickshell, временное тестовое окно kitty, затем закрыто; окна пользователя
  и порядок восстановлены):
  - слой бара остаётся 1908 × 34 на протяжении всего drag; ghost-слой 160 × 40
    (`forma-drag`) движется без пересоздания, Layer ID неизменен, один
    `openlayer`/`closelayer` на drag; центр ghost совпадает с точкой указателя
    (delta ≤ 0.5 px), после drop слой скрывается;
  - 120 синтетических обновлений точки за 1920 мс (интервал 16 мс) — без
    задержек JS; Лоток/плитки сохраняют шаг 27, ширина 107/80;
  - E2E сервисов: reorder в баре `dt = 2 мс` (оптимистично), активное окно и
    фокус не меняются, курсор не смещается, `no_warps` возвращается в false;
    moveOut/moveBack обновляют бар за 2 мс / сервис за 13–22 мс, активное
    пространство не меняется; клик фокуса ~15–17 мс;
  - раскладка после анимации Hyprland (≈500 мс) и снятия optimistic override
    (1.8 с) совпадает с показанной, без отката;
- журналы тестовых экземпляров без TypeError/ReferenceError/binding loop и без
  предупреждения о роли `ListModel`;
- `qmllint` в окружении отсутствует.

## Ограничения

- Реальный жест указателем не автоматизирован: в окружении нет инъекции
  (`ydotool`/`wlrctl` отсутствуют, `wtype` только вводит текст). Проверены
  свойства состояний, геометрия слоёв и сервисные вызовы на реальном
  композиторе.
- Click-through overlay опирается на пустой input-region (`Region { 0×0 }`) и
  Wayland implicit grab во время удержания кнопки; проверены только свойства и
  отсутствие ошибок QML.
- Оптимистичный порядок действует 1.8 с; если пользователь изменит раскладку
  другим способом в это же окно, возможен короткий возврат к фактическому
  порядку после снятия override.
- Тень из HTML-макета не перенесена: острова текущей QML-панели без тени.
- `grim`/`hyprshot` отсутствуют; снимки получены `Item.grabToImage`.
