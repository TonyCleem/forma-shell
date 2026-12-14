# Верхняя панель Forma Shell — handoff и проверка

Реализовано 2026-12-13 для Quickshell 0.3.2 / Qt 6.12 / Hyprland 0.57.2. Текущая версия — компактные независимые острова без общего бара. Рабочие пространства и окна объединены в один Ambient-компонент.

## Файлы

```text
shell.qml
modules/bar/
├── Bar.qml
├── components/
│   ├── RingGauge.qml
│   ├── CenterGroup.qml
│   └── AmbientWindowStrip.qml
└── widgets/
    ├── TimeWeather.qml
    ├── Telemetry.qml
    ├── AmbientWorkspaces.qml
    ├── Search.qml
    ├── MediaPlayer.qml
    ├── SystemTray.qml
    ├── Notifications.qml
    └── ControlCenter.qml
components/
├── Icon.qml
├── SurfacePill.qml
├── IconButton.qml
├── CircleButton.qml
└── Tooltip.qml
utils/
└── AmbientLayout.js
services/
├── ClockService.qml
├── TelemetryService.qml
├── WeatherService.qml
├── SystemService.qml
├── MediaService.qml
├── NotificationService.qml
├── CompositorService.qml
├── AppService.qml
└── IconResolver.qml
compositors/hyprland/HyprlandAdapter.qml
theme/{Theme,Colors,Typography,Metrics,Motion}.qml
config/{Appearance,ShellConfig}.qml
```

## Композиция

- Общей подложки/фона панели нет. `PanelWindow` прозрачный; каждый визуальный остров — отдельный `SurfacePill`/`CircleButton` с собственной границей.
- Три области: слева время+погода и телеметрия; в центре Ambient-капсула (workspace + окна) и поиск; справа медиа, системные индикаторы, уведомления и центр управления.
- Левая и правая секции anchored к краям; CenterGroup вычисляет доступную область по фактическим `leftSection.x + width` и `rightSection.x`, а не по фиксированному полю или процентам экрана.
- Внутри области зазор 6 px; safe gap до боковых секций — 8 px. Ambient-капсула центрируется как единый блок в доступной области и ограничивается её границами.
- Все острова высотой 32 px, радиус 16; иконки интерфейса 15, приложений в Ambient — 18; кнопки 32/26.
- Медиа: 168 px, обложка 26; кнопки 17 px с зазором 2 px. В compact-режиме (`tiny`) ширина 132 px, заголовок сокращается.
- Ambient: число видимых окон не фиксировано. Капсула заполняет доступную ширину до safe gap соседних секций; когда очередное окно уже не помещается, резервируются две краевые зоны, при hover появляются минималистичные шевроны, а скрытые края содержимого затухают. Список также прокручивается колесом/тачпадом.

## Границы ответственности

- `shell.qml` только создаёт `Bar` для каждого `Quickshell.screens`.
- `Bar.qml` владеет композицией островов и адаптивными порогами.
- `AmbientWorkspaces` владеет моделью workspace, раскладкой слотов, Pure Halo, внешним hover/click/wheel и композицией вложенной капсулы.
- `AmbientWindowStrip` владеет моделью окон, активной подложкой окна, hover-шевронами, краевой alpha-маской и внутренним wheel; наружу отдаёт `windowActivated(address, appId)`.
- `HyprlandAdapter` — единственное место с `Quickshell.Hyprland`; `CompositorService` нормализует workspace-слоты, активный window address и список окон активного workspace.
- Виджеты получают данные из сервисов и отправляют действия в сервисы; не запускают процессы, не читают sysfs, D-Bus или Hyprland.
- `services/` не импортирует UI; `theme/` не импортирует сервисы/UI; `components/` не знают о модулях и сервисах.

## Данные и состояния

| Сервис | Источник | Обновление | Данные/состояния |
| --- | --- | --- | --- |
| `ClockService` | `SystemClock` (Minutes) | по минутной границе | `timeText`, `dateText` |
| `TelemetryService` | `/proc/stat`, `/proc/meminfo`, `thermal_zone0/temp` | Timer 2 s + FileView.reload | CPU/RAM/температура, детали hover, NaN/unavailable |
| `WeatherService` | `curl` + `wttr.in`, город из `/etc/localtime` | старт + 900 s | температура, код условия, location, stale/unavailable |
| `SystemService` | NetworkManager, BlueZ, PipeWire, UPower, sysfs | событийно + FileView watch | сеть, Bluetooth, громкость/mute, яркость, батарея/заряд |
| `MediaService` | MPRIS | событийно | player, title, artist, artUrl, playback, can* |
| `NotificationService` | `NotificationServer` | событийно | tracked count, DND; IPC `forma.notifications` |
| `CompositorService` | `HyprlandAdapter` | workspace и window events + refresh | 5-слотовое окно, occupied/active, окна активного workspace с пространственным порядком |
| `AppService` | `DesktopEntries`, `IconResolver` | по смене набора окон | одно окно = один entry: address, app id/class, title, icon URL; focused address |
| `IconResolver` | hicolor/pixmaps/Adwaita + Qt provider | один `find` при старте | имя иконки → файловый URL |

Погода использует один `Process`; телеметрия — единственный регулярный polling (2 s), потому что `/proc` и sysfs не дают событий. Иконки — единственный дополнительный стартовый процесс (однократный индекс).

## Adaptive Anchor

Логика централизована в `modules/bar/components/CenterGroup.qml`:

1. `L = leftSection.x + leftSection.width + 8`, `R = rightSection.x - 8`; доступная ширина — `R - L`.
2. `searchWidth` и `Metrics.itemGap` вычитаются из доступной ширины; остаток передаётся Ambient как `maxWidth`.
3. Ambient-капсула и Search центрируются как одна группа; при нехватке места `x` зажимается в `[L, R - groupWidth]`.
4. `AmbientLayout.layout()` показывает максимум окон, помещающихся в `maxWidth`; при исчерпании ширины резервирует две краевые зоны по 16 px, не расширяя группу за `maxWidth`.
5. Ширина Ambient анимируется её содержимым (slot widths + `ambientExpand`); Search следует за фактической шириной.
6. При отсутствии окон/на очень узкой панели остаётся компактная группа workspace + Search.

Adaptive Anchor не анимирует `x` отдельно: позиция группы пересчитывается от фактической ширины каждый кадр. Ширина и позиции слотов используют `ambientExpand` — 280 ms, `Easing.OutCubic`, поэтому группа остаётся центрированной без отставания и выбросов за границы.

## Ambient Workspaces

### Геометрия

| Элемент | Значение |
| --- | --- |
| Общая капсула | 32 px, radius 16, border 1, padding 10 |
| Контурный inset активной капсулы у края | 3 = (32 − 26) / 2 |
| Точка | 8 px, всегда; состояние только в контрасте |
| Зазор между слотами | 10 px |
| Pure Halo disc | 16 px, `surfacePressed`, overlay |
| Активный пустой слот | 8 px (равен точке; Halo не входит в layout) |
| Вложенная капсула | 26 px, radius `min(width,height)/2`, border 1, padding 1, `surfaceHover` |
| Ячейка окна | 22 px; активная подложка | 26 px, `surfacePressed` |
| Зазор между окнами | 5 px |
| Иконка приложения | 18 px |
| Краевая зона overflow | 16 с каждой стороны, только при переполнении |
| Шеврон | 10 × 10, stroke 1.5, round caps/joins; hit-area 16 × 24 |
| Краевая alpha-маска | 14 |
| Максимум видимых окон | по фактической ширине, без фиксированного лимита |

- Формула ширины вложенной капсулы без controls: `2*(1+1) + visible*22 + (visible-1)*5`.
- С overflow-зонами: `2*(1+1) + 2*16 + visible*22 + (visible-1)*5`; viewport начинается после `padding + border + 16`.
- Для точек и Pure Halo крайний inset — 11 px. Активная капсула окон в начале/конце использует `capsuleContourInset = 3 px`, чтобы её контур совпадал с верхним/нижним зазором; расстояние до соседней точки остаётся 10 px.
- Активная подложка окна — 26 px, заполняет внутреннюю капсулу; зазор до точки 10 px. Layout-ячейка 22 px не меняется. Pure Halo — 16 px, толщина 4 px.
- Общая ширина: `2*edgeInset + sum(slotWidths) + (slotCount-1)*10`.
- Pure Halo — сплошной круг 16 px с центром на точке 8; слот остаётся 8 px, поэтому круг не влияет на ширину и не сдвигает соседей.
- Вложенная капсула: `x = slotX`, `y = 3`, height 26, radius 13. Вертикальный зазор 3 px; горизонтальный крайний inset — 3 px у активной капсулы у края, 11 px для точек/Pure Halo.
- Активная подложка 26 = высота/ширина внутренней капсулы, `y = 0`, центр совпадает с иконкой; перемещается через `ambientFocus`.
- `ShellConfig.workspaceWindow` задаёт число слотов (по умолчанию 5). Компонент адаптируется и к 7 слотам из референсной доски без изменения кода.

### Состояния

| Состояние | Индикатор |
| --- | --- |
| Неактивное пустое | точка 8, `foreground` × `Theme.opacityWorkspaceEmpty` (0.10) |
| Неактивное занятое | точка 8, `foreground` × `Theme.opacityWorkspaceOccupied` (0.30) |
| Активное пустое | точка 8 `foreground` + Pure Halo disc 16 |
| Активное занятое | вложенная капсула `surfaceHover`; активная подложка 26 `surfacePressed` |
| Hover неактивной точки | только контраст `Theme.opacityHover` (0.90); диаметр 8 не меняется |
| Focus active window | одна нейтральная подложка 26 `surfacePressed`, плавное перемещение |
| Overflow | все помещающиеся окна; при исчерпании ширины — hover-шевроны в краевых зонах, edge fade и wheel/touchpad |
| Hover шеврона | яркость 0.72 → 1.0, без подложки и изменения layout |

### Анимации

| Токен | Значение | Использование |
| --- | --- | --- |
| `ambientExpand` | 280 ms | ширина слота и вложенной капсулы |
| `ambientFocus` | 260 ms | перемещение активной подложки окна и полосы окон |
| `ambientFade` | 180 ms | Pure Halo, точки, иконки, shell |
| `ambientChevronIn` | 140 ms | появление шеврона |
| `ambientChevronOut` | 120 ms | исчезновение шеврона |
| `ambientChevronHover` | 100 ms | яркость шеврона |
| `ambientEdgeFade` | 150 ms | появление/исчезновение краевой маски |

- Pure Halo — `Rectangle` с радиусом `width/2` и нейтральной заливкой `surfacePressed`: точка и круг имеют общий центр, размеры не анимируются, меняется только `opacity`.
- Содержимое вложенной капсулы скрыто под `contentReveal` (`Easing.InCubic`, 280 ms), пока капсула раскрывается; при деактивации оно гаснет с `OutCubic` 180 ms вместе с shell, а старый список окон сохраняется до конца сворачивания. Активная подложка скрывается, пока ширина капсулы не стабилизировалась, поэтому не бывает обрезанного полукруга. Existing icons не пересоздаются при изменении числа окон.
- При исчерпании доступной ширины внутри капсулы резервируются две зоны по 16 px: одна в начале, одна в конце списка. Шевроны 10 × 10 (stroke 1.5) находятся в отдельном слое, видны только при hover и только для доступного направления; на краю списка соответствующий шеврон исчезает. Они не меняют ширину капсулы, не сдвигают иконки/Search и работают вместе с внутренним wheel/touchpad. Клик по шеврону прокручивает видимый диапазон ровно на одну позицию, не меняя фокус окна. Краевая alpha-маска 14 px применяется только к содержимому viewport; подложка, border и шевроны не затухают.
- `Behavior` продолжает анимацию из текущего значения при быстрой смене цели. При `reduceMotion` длительности 0.

### Ввод

- Внешняя капсула: `MouseArea.onWheel` на всей площади вне вложенной капсулы переключает workspace; клик по точке/промежутку активирует ближайший workspace.
- Внутренняя капсула: topmost wheel-overlay `MouseArea` с `acceptedButtons: Qt.NoButton`; переключает окна, всегда поглощает событие и автоматически прокручивает список так, чтобы активное окно было видимым. На границе списка событие не уходит наружу. Клики проходят к иконкам и шевронам; шевроны используют отдельный `scrollBy()`, колесо — существующий `stepWindow()`.
- Click-catcher на фоне вложенной капсулы не даёт клику переключить workspace; иконки находятся выше.
- Дискретный `angleDelta` обрабатывается первым; `pixelDelta` тачпада накапливается. Одно действие на непрерывный жест (idle 300 ms).
- Focus выполняется через `AppService.activateWindow`; на время `hl.dsp.focus` включается `cursor:no_warps`, затем восстанавливается прежнее значение.

## Blur

Выбран нативный Hyprland-механизм, проверенный по wiki 0.57 и stubs 0.57.2:

```lua
hl.layer_rule({
    name = "forma-bar-blur",
    match = { namespace = "^forma-bar$" },
    blur = true,
    ignore_alpha = 0.1,
})

hl.layer_rule({
    name = "forma-tooltip-blur",
    match = { namespace = "^forma-tooltip$" },
    blur = true,
    ignore_alpha = 0.1,
})
```

Слой панели прозрачен в промежутках; `ignore_alpha` оставляет эти зоны неразмытыми, а сами острова получают blur. Это проще и надёжнее, чем `Quickshell.Wayland.BackgroundEffect`: последний существует, но требует ручного blur-region для поверхности; правило Hyprland применяется композитором к целому слою и уже учитывает альфу.

## Автозапуск

`~/.config/hypr/config.d/autostart.lua`:

```lua
hl.on("hyprland.start", function()
    hl.exec_cmd("qs -p '/home/tony/Projects/Forma Shell' --no-duplicate -d")
end)
```

Проверено: повторный запуск завершается сообщением «An instance of this configuration is already running»; других оболочек/автозапусков не обнаружено. Резервная копия: `~/.config/hypr/backups/forma-shell-20261213-003821/`. `hyprctl reload` выполнен, `hyprctl configerrors` пуст.

## Проверка

Среда: Quickshell 0.3.2, Qt 6.12.1, Hyprland 0.57.2. Основной экран — eDP-1 1920×1080 scale 1.5 (1280×720 logical). В ходе проверки подключён HDMI-A-1 1920×1080 scale 1.0; панели на обоих экранах работают независимо. Финальные проверки Ambient выполнялись на eDP-1; HDMI-A-1 и пользовательские окна на нём не затрагивались.

Выполнено:

1. Запуск после редизайна; QML-журнал без ошибок, `hyprctl configerrors` пуст.
2. Пустое активное workspace: точка 8 px + сплошной круг Pure Halo 16 px, крайний inset 11 px; на eDP-1 проверено визуально. `purehalo-halo-end.png`.
3. Одно окно: вложенная капсула 26×26, нейтральная активная подложка 26; у края контурный inset 3 px, вертикальный зазор 3 px; для точек — 11 px. `purehalo-active-start.png`, `purehalo-active-middle.png`.
4. Два окна: вложенная капсула 53×26, два независимых тайла, активная подложка под выбранным окном. `purehalo-active-middle.png`, `purehalo-active-window-chatgpt.png`.
5. Много окон: капсула по-прежнему заполняет доступную ширину и показывает все помещающиеся тайлы; геометрия overflow не изменялась.
6. Overflow: при исчерпании `maxWidth` резервируются краевые зоны и при hover появляются шевроны; клики прокручивают диапазон на одну позицию, внутренний wheel сохраняет прежнее поведение. Проверены состояния «только справа», «оба», «только слева», idle и отсутствие overflow; `ambient-hover-reveal-*.png`.
7. Первое окно и закрытие последнего: переход Pure Halo ↔ вложенная капсула без скачка; `purehalo-transition-halo-*.png`.
8. Переход между занятым и пустым workspace: старая капсула сворачивается, Pure Halo проявляется, содержимое появляется fade; `purehalo-transition-halo-*.png`.
9. Hover неактивной точки: только контраст, диаметр 8 не меняется; соседние точки не смещаются; `purehalo-hover-dot.png`.
10. Клик по точке переключает workspace; клик по иконке фокусирует окно; клик по фону вложенной капсулы не переключает workspace.
11. Внешний wheel над точками переключает workspace; внутренний wheel переключает окна, прокручивает список и не меняет workspace, включая последнее окно.
12. Переполнение: внутренний wheel прокручивает список, active window автоматически остаётся видимым; при достижении конца событие поглощается.
13. Быстрая серия переключений 1→2→3→4→5→1→2→3→1 стабильна; `ambient-rapid.png`.
14. Фокус окна и переключение workspace сохраняют абсолютную позицию курсора: `cursor:no_warps` включается на время focus; проверено через точный путь `AppService → CompositorService → HyprlandAdapter`.
15. Wheel/touchpad: события `angleDelta` (80/120) и `pixelDelta` проверены через `wlr-virtual-pointer`; одно действие на непрерывный жест.
16. Adaptive Anchor: ширина Ambient и Search пересчитываются от фактических границ секций; число видимых окон максимально для доступной ширины, затем включаются краевые зоны и hover-шевроны.

Не проверено фактически:

- физический тачпад (wheel проверен виртуальным указателем; `pixelDelta`-путь проверен по коду и той же логике);
- полный сценарий горячего отключения HDMI и переноса workspace между экранами;
- недоступность NetworkManager/BlueZ/UPower;
- реальный повторный вход в сессию Hyprland;
- панели уведомлений и центра управления;
- клавиатурная навигация/accessibility-фокус;
- приложения с иконками только в нестандартной теме могут получить fallback Qt-провайдера;
- wallpaper-derived palette engine.

## Ограничения среды

Quickshell собран против Qt 6.12.0, в системе Qt 6.12.1; выдаётся предупреждение о необходимости пересборки пакета. Это не ошибка QML, но для стабильной эксплуатации пакет следует пересобрать.

## Запуск вручную

```bash
qs -p "/home/tony/Projects/Forma Shell"
```

Логи:

```bash
qs log --pid $(pgrep -x qs)
```
