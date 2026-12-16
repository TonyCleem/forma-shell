# Верхняя панель Forma Shell — handoff и проверка

Реализовано 2026-12-13 для Quickshell 0.3.2 / Qt 6.12 / Hyprland 0.57.2. Текущая версия — компактные независимые острова без общего бара. Рабочие пространства и окна объединены в один Ambient-компонент.

## Файлы

```text
shell.qml
modules/bar/
├── Bar.qml
├── components/
│   ├── RingGauge.qml
│   ├── TelemetryMetric.qml
│   ├── TelemetryCriticalGlow.qml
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
├── SoftHalo.qml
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
- Медиа: 168 px (compact 132), круглая обложка 20 × 20 (R10) в круглой прогресс-рамке 26 × 26 (outer R13, stroke 2), заголовок 78 (compact 42), три кнопки по 16 px без зазора с hover-диском 18 px. Прогресс-рамка заполняется от 12 часов по часовой по данным MPRIS Position/Length; геометрия и слоты фиксированы.
- Ambient: число видимых окон не фиксировано. Капсула расширяется до естественной ширины всех окон, пока это помещается до safe gap соседних секций. На доступной границе включается Content Peek: содержимое обрезается по скруглённой внутренней капсуле, на скрытых краях видны половины соседних иконок. Стрелок и зарезервированных зон нет; wheel/тачпад и смена фокуса сохраняются.

## Границы ответственности

- `shell.qml` только создаёт `Bar` для каждого `Quickshell.screens`.
- `Bar.qml` владеет композицией островов и адаптивными порогами.
- `AmbientWorkspaces` владеет моделью workspace, раскладкой слотов, Pure Halo, внешним hover/click/wheel и композицией вложенной капсулы.
- `AmbientWindowStrip` владеет моделью окон, активной подложкой окна, Content Peek, скруглённым clip и внутренним wheel; наружу отдаёт `windowActivated(address, appId)`.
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
| `MediaService` | MPRIS + локальный 250 ms таймер позиции | событийно; таймер только при воспроизведении | player, title, artist, artUrl, playback, can*, `trackPosition`, `trackLength`, `progress` |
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
4. `AmbientLayout.peekLayout()` расширяет капсулу до естественной ширины окон, пока она не достигнет `maxWidth`; затем фиксирует границу, оставляет максимальный ряд полных иконок и показывает половины соседних на скрытых краях. Фиксированного числа окон нет.
5. Ширина Ambient анимируется её содержимым (slot widths + `ambientExpand`); Search следует за фактической шириной.
6. При отсутствии окон/на очень узкой панели остаётся компактная группа workspace + Search.

Adaptive Anchor не анимирует `x` отдельно: позиция группы пересчитывается от фактической ширины каждый кадр. Ширина и позиции слотов используют `ambientExpand` — 280 ms, `Easing.OutCubic`, поэтому группа остаётся центрированной без отставания и выбросов за границы.

## Media

- Капсула `SurfacePill` 168 × 32 (compact 132 × 32), radius 16, border 1, `horizontalPadding = mediaFrameInset = 3`.
- Слот обложки 26 × 32; круглая прогресс-рамка `Canvas` 26 × 26 (`mediaRingSize`), `stroke = 2`, outer R13; круглая обложка 20 × 20 (`mediaCover`, R10) центрирована в рамке. Концентричность: `ringRadius = coverRadius + coverInset` (13 = 10 + 3); R капсулы 16 − R рамки 13 = 3 = border 1 + видимый зазор 2; внутренний край штриха R11 и обложка R10 дают зазор 1 px.
- Прогресс-рамка рисует полную окружность трека `foreground × opacityTrack` и дугу `Theme.primary` от 12 часов по часовой; `progress = clamp(trackPosition / trackLength, 0, 1)`. Позиция синхронизируется по `positionChanged` / `trackChanged` / смене плеера, а во время воспроизведения продвигается таймером 250 ms; при 0 %/без плеера остаётся только трек.
- Обложка: fallback — круг 20 × 20 с градиентом `accent → primary` и иконкой `music` 11 px; artwork обрезается `ClippingWrapperRectangle` по радиусу 10.
- Заголовок: gap 8 от рамки, ширина 78 (compact 42), 12 px medium, elide справа; короткий заголовок выравнивается влево, обрезанный центрируется в слоте (видимый зазор до первого глифа ≈8 px, до рамки ≈10 px); вертикально центрирован.
- Кнопки: `mediaControl = 16`, `mediaControlGap = 0`, три ячейки 48 px (hit-area 16 × 32); `hover`/`pressed` диск 18 px radius 9 концентричен ячейке; иконки 16 px (`mediaControlIcon`). Сумма строки: `2*3 + 26 + 8 + 78 + 2 + 48 = 168` (compact `... + 42 + 2 + 48 = 132`), поэтому левый inset рамки и правый inset кнопок равны 3.
- Глифы `play` / `pause` / `previous` / `next` в `components/Icon.qml` перерисованы под macOS/SF-стиль: заполненные скруглённые формы в 24-сетке, масштаб 2/3 (Canvas antialias), общая высота 13 units ≈8.7 px (`y 5.5–18.5`). Play — широкий скруглённый треугольник 11.7 × 13 units (≈7.8 × 8.7 px), radius 1.4; pause — две полосы 3.7 units (≈2.5 px) с зазором 2.3 units (≈1.5 px), radius 1.7; previous/next — зеркальная пара (`x' = 24 − x`) шириной 14.7 units (≈9.8 px), полоса 3.7 units + скруглённый треугольник, radius 2.0. `roundedPoly` начинает новый путь (`beginPath`), поэтому смена glyph не оставляет следов предыдущей иконки.
- Геометрия кнопок: ячейки 16 × 32 px, центры через 16 px; оптические промежутки между глифами ≈8 px; внешние края группы совпадают с прежними (prev bbox x 140–149, pause 157–164, next 172–181 в offscreen-координатах). Hover/pressed: диск 18 px плавно появляется (opacity 0→1, scale `Metrics.mediaControlHoverScale` 0.80→1, `Theme.surfaceHover`), глиф переходит в `Theme.primary`; при нажатии фон `Theme.surfacePressed` и scale `Metrics.mediaControlPressedScale` 0.88; переходы `Motion.fast` 120 ms `OutCubic`. `Motion.reduceMotion` обнуляет длительности.
- Tooltip при hover кнопки: `Previous track`, `Next track`, `Pause`/`Play` (по `MediaService.isPlaying`), привязан к капсуле; disabled-кнопки не получают hover/клик/tooltip, курсор `ArrowCursor`.

## Telemetry

- Одна капсула `SurfacePill` 32/radius 16/border 1; три `TelemetryMetric` в `Row` с шагом 4.
- Каждая метрика: `RingGauge` 24 (видимое кольцо 22, outer R 11, stroke 2.0, иконка 12, полный круговой track с 12 часов по часовой, round caps) + фиксированный слот значения справа (`gaugeValueGap = 4`).
- `horizontalPadding = gaugeInset = (32 − 24) / 2 = 4`: центр первого кольца (16, 16) совпадает с центром левого торца капсулы; видимый зазор до border одинаков со всех сторон = 4 px (R капсулы 16 − R кольца 11 = 5 = border 1 + зазор 4).
- Справа: trailing spacer 4 + inset 4 = текстовый inset 8, как у TimeWeather; фактический правый зазор для `53°` ≈ 12 px, для `100°` ≈ 6 px без выхода за капсулу.
- Слоты: CPU 28, RAM 42, Temp 22; `tnum`, Open Sans 11 medium, `Theme.foreground`; недоступность — `—` цветом `foregroundMuted`.
- Значения: `TelemetryService.cpuValueText` (`27%`), `memoryValueText` (`8.8 GB`, использованная память), `temperatureValueText` (`53°`); подробные строки остаются для tooltip. Значения не двигают панель и центр: ширина капсулы фиксирована 196 px при любых показаниях.
- Hover применяется к целой метрике (кольцо + значение), tooltip прежний.
- Форма кольца ориентирована на PhoneBox / референсный лист: полный круг track, дуга от 12 часов по часовой, round caps, толщина 2.0 ≈ 9 % видимого диаметра 22.
- Критическое состояние: `TelemetryService` отдаёт `cpuCritical` / `ramCritical` / `temperatureCritical` по порогам 90 % / 90 % / 90 °C (только для готовых сенсоров). У критической метрики accent, iconColor и значение становятся `Theme.error`, а вокруг кольца появляется `TelemetryCriticalGlow`.
- `TelemetryCriticalGlow`: `SoftHalo` в режиме hollow, 30 × 30 px по центру кольца, inner R = `gaugeVisibleRadius` 11, outer R = `telemetryCriticalGlowRadius` 15; пиковая прозрачность `Theme.opacityTelemetryCritical` 0.40. Ореол — overlay: ширина капсулы 196 px, слоты и центры колец не меняются.
- Критическое мигание: одна общая `criticalPhase` в `Telemetry.qml` (`Motion.telemetryCriticalCycle` 2800 ms, `running: !reduceMotion && anyCritical`), дыхание `0.5 * (1 - cos(2π * phase))`; присутствие ореола плавно входит/уходит за `Motion.telemetryCriticalFade` 600 ms (`OutCubic`). При `reduceMotion` фаза не запускается, ореол статичен. `SoftHalo.qml` общий с `WorkspaceActivityGlow`.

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
| Content Peek | половина соседней иконки на скрытом крае |
| Clip содержимого | по скруглённой внутренней капсуле |
| Максимум видимых окон | динамически по доступной ширине, без фиксированного лимита |

- Формула естественной ширины вложенной капсулы: `2*(1+1) + count*22 + (count-1)*5`; при Content Peek к content-area добавляется `gap + 22/2` за каждый скрытый край.
- Итоговая ширина: `2*(padding+border) + fullCount*cell + (fullCount−1)*gap + peekWidths`, где `peekWidths` включает `gap + cell/2` только для скрытых сторон; ширина всегда ≤ `maxWidth`.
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
| Overflow | капсула на доступной границе; Content Peek половинами соседних иконок; wheel/touchpad и фокус |
| Край списка | на стороне без скрытых окон только стандартный внутренний padding |

### Анимации

| Токен | Значение | Использование |
| --- | --- | --- |
| `ambientExpand` | 280 ms | ширина слота и вложенной капсулы |
| `ambientFocus` | 260 ms | перемещение активной подложки окна и полосы окон |
| `ambientFade` | 180 ms | Pure Halo, точки, иконки, shell |

- Pure Halo — `Rectangle` с радиусом `width/2` и нейтральной заливкой `surfacePressed`: точка и круг имеют общий центр, размеры не анимируются, меняется только `opacity`.
- Содержимое вложенной капсулы скрыто под `contentReveal` (`Easing.InCubic`, 280 ms), пока капсула раскрывается; при деактивации оно гаснет с `OutCubic` 180 ms вместе с shell, а старый список окон сохраняется до конца сворачивания. Активная подложка скрывается, пока ширина капсулы не стабилизировалась, поэтому не бывает обрезанного полукруга. Existing icons не пересоздаются при изменении числа окон.
- При исчерпании доступной ширины капсула фиксируется на `maxWidth`. Ряд полных иконок остаётся с прежним шагом, а на скрытых краях добавляется `gap + cell/2` и содержимое обрезается по скруглённой внутренней капсуле через MultiEffect. На стороне без скрытых окон остаётся только стандартный внутренний padding. Ширина и позиция капсулы пересчитываются единым `peekLayout()`; отдельных зон, стрелок и edge-fade нет. Фокус плавно прокручивает контент так, чтобы активная иконка была полностью видна.
- `Behavior` продолжает анимацию из текущего значения при быстрой смене цели. При `reduceMotion` длительности 0.

### Ввод

- Внешняя капсула: `MouseArea.onWheel` на всей площади вне вложенной капсулы переключает workspace; клик по точке/промежутку активирует ближайший workspace.
- Внутренняя капсула: topmost wheel-overlay `MouseArea` с `acceptedButtons: Qt.NoButton`; переключает окна, всегда поглощает событие и автоматически прокручивает список так, чтобы активное окно было видимым. На границе списка событие не уходит наружу. Клики проходят к иконкам; колесо использует существующий `stepWindow()`, а прокрутка следует за фокусом.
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
5. Много окон при достаточном месте: все окна показаны полностью, Content Peek не включается; `content-peek-no-overflow.png`.
6. Overflow: при достижении `maxWidth` включается Content Peek. Проверены начало списка (половина следующей иконки справа), середина (половины с обеих сторон), конец (половина предыдущей слева), auto-reveal скрытого окна и отсутствие наложения; `content-peek-start.png`, `content-peek-middle.png`, `content-peek-end.png`.
7. Первое окно и закрытие последнего: переход Pure Halo ↔ вложенная капсула без скачка; `purehalo-transition-halo-*.png`.
8. Переход между занятым и пустым workspace: старая капсула сворачивается, Pure Halo проявляется, содержимое появляется fade; `purehalo-transition-halo-*.png`.
9. Hover неактивной точки: только контраст, диаметр 8 не меняется; соседние точки не смещаются; `purehalo-hover-dot.png`.
10. Клик по точке переключает workspace; клик по иконке фокусирует окно; клик по фону вложенной капсулы не переключает workspace.
11. Внешний wheel над точками переключает workspace; внутренний wheel переключает окна, прокручивает список и не меняет workspace, включая последнее окно.
12. Переполнение: внутренний wheel прокручивает список, active window автоматически остаётся видимым; при достижении конца событие поглощается.
13. Быстрая серия переключений 1→2→3→4→5→1→2→3→1 стабильна; `ambient-rapid.png`.
14. Фокус окна и переключение workspace сохраняют абсолютную позицию курсора: `cursor:no_warps` включается на время focus; проверено через точный путь `AppService → CompositorService → HyprlandAdapter`.
15. Wheel/touchpad: события `angleDelta` (80/120) и `pixelDelta` проверены через `wlr-virtual-pointer`; одно действие на непрерывный жест.
16. Adaptive Anchor: ширина Ambient и Search пересчитываются от фактических границ секций; число видимых окон и Content Peek пересчитываются по доступной ширине.
17. Telemetry: капсула 196 × 32 на HDMI scale 1 (x 169–364, y 7–38), левое кольцо центрировано в (185, 23) = центре левого торца, видимое кольцо 22 px, зазор 4 px слева/сверху/снизу; центры колец 185 / 245 / 319, значения `3%` / `7.7 GB` / `52°` (и предельные `100%` / `15.9 GB` / `100°`, и недоступные `—`) помещаются в фиксированные слоты без сдвига капсулы и без наложения; правый зазор текста ≈ 12 px (как у TimeWeather). Скриншот: `docs/screenshots/telemetry-values.png`.
18. Media: капсула 168 × 32 на HDMI scale 1; круглая обложка 20 × 20 (R10) и круглая рамка 26 × 26 (outer R13, stroke 2) с центрами на (16, 16), концентричны торцу капсулы (видимый зазор 2 px); трек и прогресс проверены при 0 / 50 / 100 %. Кнопки: три ячейки 16 × 32 px (центры через 16 px); иконки 16 px (24-сетка × 2/3), высота всех глифов 13 units ≈8.7 px; play ≈7.8 × 8.7 px, pause — полосы ≈2.5 px с зазором ≈1.5 px, previous/next ≈9.8 × 8.7 px; bbox в offscreen: prev 140–149, pause 157–164, next 172–181, оптические промежутки ≈8 px, правый inset 3 px. Offscreen-проверка Qt 6.12 (`QT_QPA_PLATFORM=offscreen`, `media_runner_check`): hover-диск 18 × 18 px, pressed-диск 16 × 16 px (scale 0.88), высота/центры глифов не меняются; `toggleCount=1`, `previousCount=1`, `nextCount=1`; tooltip `Pause`, `Play`, `Previous track`, `Next track`, disabled — без tooltip; промежуточные кадры hover монотонны, при `reduceMotion` кадры через 10 и 210 ms совпадают (mean diff 0.0). Кнопка play после переключения не содержит следов pause (`roundedPoly` с `beginPath`). Скриншоты: `docs/screenshots/media-progress.png`, `docs/screenshots/media-controls-states.png`.
19. Telemetry critical (лабораторные значения; CPU 97 %, RAM 93 % / 13.8 GB, температура 96 °C): пороги срабатывают раздельно и вместе; у критичной метрики красные кольцо/иконка/значение и мягкий ореол 30 × 30 px вокруг видимого кольца внутри капсулы; геометрия капсулы 196 × 32, слоты и центры колец не меняются. Полный цикл дыхания 2800 ms: красный excess в кольцевой полосе плавно 0 → пик → 0 без скачков; все три критические метрики синхронны. При `reduceMotion = true` два кадра с интервалом 1 s совпадают (mean diff 0.0), ореол статичен. Скриншот: `docs/screenshots/telemetry-critical.png`. Общий `SoftHalo` проверен отдельно на `WorkspaceActivityGlow` (жёлтый ореол вокруг точки).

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
