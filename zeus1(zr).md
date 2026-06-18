# Zeus Rising — Bolt Reflection
## Полное описание игры для ИИ-агентов

> Этот файл — эталонный документ для воссоздания или продолжения разработки игры.  
> Прочитав его, ИИ-агент должен иметь возможность воссоздать проект с нуля или дополнить его новыми уровнями, ассетами и механиками.

---

## 1. Краткое описание

**Zeus Rising: Bolt Reflection** — статическая пазл-игра в греко-мифологическом сеттинге.  
Игрок направляет молнию Зевса через сетку-арену так, чтобы она попала в жертвенный алтарь.  
Движение молнии вычисляется мгновенно — анимация не обязательна для игрового процесса.

- **Платформа:** iOS (Flutter 3.4+, portrait-only)
- **Жанр:** Grid puzzle / logic
- **Тема:** Древняя Греция, Олимп, Зевс
- **Технологии:** Flutter, Dart, SharedPreferences (`shared_preferences`)

---

## 2. Структура экранов

```
LoadingScreen → HomeScreen → LevelSelectScreen → GameScreen
```

### 2.1 LoadingScreen
- Фоновое изображение арены (`arena_zeus.png`) на весь экран
- Логотип игры (`game_name.png`) по центру сверху
- Герой Зевс (`zeus_hero.webp`) в нижней части
- Анимированный прогресс-бар золотого цвета
- Предзагрузка всех ассетов (`precacheImage`) из `ZAssets.allGameplay`
- По завершении — переход на HomeScreen

### 2.2 HomeScreen
- Фон: `arena_zeus.png`
- Логотип + герой Зевс (аналогично LoadingScreen)
- Кнопка **PLAY** — переход на LevelSelectScreen
- Кнопка **HOW TO PLAY** — диалог с объяснением механики
- Общее количество звёзд у игрока (из `ProgressState`)

### 2.3 LevelSelectScreen
- Фон: `arena_zeus.png`
- Сетка уровней (5 колонок)
- Каждый тайл: номер уровня, состояние звёзд (0–3), иконка замка (если не открыт)
- Уровни открываются последовательно (нужно пройти предыдущий)
- Тап на открытый уровень → GameScreen

### 2.4 GameScreen
- **Хедер:** название уровня, счётчик щитов, кнопка подсказки (🌩️ + число жетонов)
- **Игровая сетка:** NxN ячеек, отрисовка через `CustomPainter`
- **Путь молнии:** `_BoltPainter` — внешнее свечение + средний штрих + белое ядро
- **Футер:** кнопки RESET и STRIKE
- **Оверлей победы:** `br_seal_victory.webp` + золотой текст + кнопка NEXT LEVEL
- **Оверлей провала (планируется):** `br_seal_failed.webp` после 3 неудачных ударов

---

## 3. Основная механика

### 3.1 Сетка (Grid)

Каждая ячейка — один из типов (`CellType`):

| Код | Тип | Описание |
|-----|-----|----------|
| `.` | `empty` | Пустая мраморная плитка — сюда можно ставить щит |
| `B` | `boulder` (variant 0) | Валун-препятствие |
| `1` | `boulder` (variant 1) | Валун, вариант 2 |
| `2` | `boulder` (variant 2) | Валун, вариант 3 |
| `3` | `boulder` (variant 3) | Валун, вариант 4 |
| `X` | `forbidden` | Запрещённая тёмная клетка — молния не проходит |
| `S` | `start` | Начало (туча Зевса), ровно одна на уровень |
| `A` | `altar` | Цель (алтарь), ровно одна на уровень |

Размеры сетки: **5×5** (лёгкие), **6×6** (средние), **7×7** (сложные).

### 3.2 Действия игрока

1. Тап на пустую ячейку → ставится зеркальный щит `/`
2. Повторный тап → щит поворачивается в `\`
3. Ещё один тап → щит убирается
4. Нельзя поставить щит в `boulder`, `forbidden`, `start`, `altar`
5. У каждого уровня есть `maxReflectors` (1–5) — максимум щитов одновременно
6. Кнопка **STRIKE** → молния моделируется от `start` по правилам отражения

### 3.3 Симуляция молнии (`simulateBolt()`)

Молния летит прямо (`BoltDir`: `right`, `left`, `up`, `down`).

Правила отражения:

| Щит | Направление до | Направление после |
|-----|---------------|------------------|
| `/` | right | up |
| `/` | left | down |
| `/` | up | right |
| `/` | down | left |
| `\` | right | down |
| `\` | left | up |
| `\` | up | left |
| `\` | down | right |

Молния останавливается с **провалом** если:
- Попадает в `boulder`
- Попадает в `forbidden`
- Выходит за пределы сетки
- Обнаружена петля (посещённая ячейка+направление повторяется)

Молния останавливается с **победой** если:
- Достигает ячейки `altar`

### 3.4 Визуальная обратная связь

- **Путь молнии:** `_BoltPainter` рисует polyline с тремя слоями:
  - Внешнее свечение: цвет `ZPalette.boltGlow` (#804BE8FF), stroke 12–14px
  - Средний штрих: `ZPalette.bolt` (#4BE8FF), stroke 5–6px  
  - Белое ядро: `Colors.white`, stroke 2px
- **Провал:** путь становится красным (`ZPalette.danger` #EF4444), продлевается на полклетки к блокеру
- **Победа:** алтарь меняет спрайт на `br_altar_charged.webp`, появляется оверлей победы

### 3.5 Звёзды

| Условие | Звёзды |
|---------|--------|
| Использовано ≤ 50% от `maxReflectors` | ⭐⭐⭐ |
| Использовано ≤ 80% от `maxReflectors` | ⭐⭐ |
| Использованы все щиты | ⭐ |

### 3.6 Система подсказок

- Начальный запас: **3 жетона** (хранятся в `SharedPreferences`)
- Стоимость: 1 жетон
- Алгоритм: перебор всех пустых ячеек × 2 ориентации щита → первый найденный победный вариант
- Не срабатывает, если лимит щитов уже заполнен

---

## 4. Уровни (10 штук, `kLevels`)

Уровни хранятся в `lib/game/level_data.dart` как `const LevelDef`.

| # | Название | Размер | maxReflectors | Начало | Направление | Особенность |
|---|----------|--------|---------------|--------|-------------|-------------|
| 1 | First Spark | 5×5 | 2 | (0,0) | right | Пустая арена, простейший поворот |
| 2 | Marble Path | 5×5 | 2 | (0,0) | right | Один валун по центру |
| 3 | Side Step | 5×5 | 2 | (0,1) | down | Старт сверху, валуны по бокам |
| 4 | Corner Shot | 5×5 | 2 | (0,0) | right | Алтарь не на диагонали |
| 5 | Forbidden Zone | 5×5 | 2 | (0,0) | right | Полоса X-клеток посередине |
| 6 | Diagonal Wall | 5×5 | 3 | (0,0) | right | Диагональная стена из валунов |
| 7 | Wider Arena | 6×6 | 2 | (0,0) | right | Первая 6×6, 2 валуна |
| 8 | Pillar Hall | 6×6 | 3 | (0,0) | right | 6×6 со смещёнными валунами |
| 9 | Grand Arena | 7×7 | 3 | (0,0) | right | Первая 7×7, 2 валуна на оси |
| 10 | Sacred Cross | 7×7 | 3 | (0,0) | right | X-крест по центру 7×7 |

### Правила добавления уровней

1. Добавить `const LevelDef(...)` в список `kLevels` в `level_data.dart`
2. `grid` — список строк длиной ровно `cols`, количество строк ровно `rows`
3. Ровно одна `S` и одна `A` на уровне
4. `maxReflectors` = минимально необходимое количество щитов (без запаса для 3 звёзд)
5. Проверить решаемость: `flutter test test/solvability_test.dart`

### Принципы сложных уровней (из GAME_SPEC.md)

- Алтарь **никогда** не стоит прямо в одной строке/столбце со стартом без блоков
- Основные очевидные пути блокируются валунами или X-клетками
- 6×6 и 7×7: минимум **3 поворота** для достижения алтаря
- `maxReflectors` = точно минимум, 3 звезды требуют точной игры

---

## 5. Цветовая палитра (`ZPalette`)

| Константа | HEX | Использование |
|-----------|-----|---------------|
| `deepNavy` | `#080C1E` | Фон игры (`gameBackground`) |
| `navy` | `#0D1530` | Тёмные панели |
| `cardNavy` | `#111B3A` | Карточки уровней |
| `panelNavy` | `#172048` | Панели интерфейса |
| `gold` | `#D4A017` | Акцентный золотой (кнопки, звёзды) |
| `goldLight` | `#EEC846` | Светлый золотой |
| `goldDark` | `#8C6A0A` | Тёмный золотой |
| `bolt` | `#4BE8FF` | Путь молнии |
| `boltDim` | `#1A8FA8` | Приглушённый голубой |
| `boltGlow` | `#804BE8FF` | Свечение молнии (50% opacity) |
| `marble` | `#E8E4D8` | Цвет мрамора |
| `marbleDim` | `#9B9688` | Приглушённый мрамор |
| `success` | `#4ADE80` | Успех |
| `danger` | `#EF4444` | Провал (красный путь) |
| `warn` | `#F97316` | Предупреждение |
| `textPrimary` | `#EEEADE` | Основной текст |
| `textSecondary` | `#8891B4` | Вторичный текст |
| `textMuted` | `#4A5275` | Приглушённый текст |
| `forbiddenTint` | `#88EF4444` | Оверлей запрещённой клетки |

---

## 6. Архитектура кода

```
lib/
├── main.dart                  — boot, глобальный ProgressState (ChangeNotifier)
├── app.dart                   — MaterialApp, маршруты
├── theme/
│   ├── palette.dart           — ZPalette (константы цветов)
│   └── asset_paths.dart       — ZAssets (пути к ассетам + список allGameplay)
├── core/
│   ├── save_store.dart        — SharedPreferences (префикс zr_)
│   └── progress_state.dart    — ChangeNotifier, звёзды, жетоны, открытые уровни
├── game/
│   ├── bolt_model.dart        — CellType, BoltDir, Reflector, simulateBolt()
│   └── level_data.dart        — LevelDef, kLevels (10 уровней)
└── screens/
    ├── loading_screen.dart    — предзагрузка ассетов, прогресс-бар
    ├── home_screen.dart       — кнопки PLAY и HOW TO PLAY
    ├── level_select_screen.dart — сетка уровней с состоянием
    └── game_screen.dart       — _BoltPainter, _GridCell, _ShieldCounter, оверлеи
```

### Хранение прогресса (`SharedPreferences`, префикс `zr_`)

| Ключ | Тип | Значение |
|------|-----|----------|
| `zr_stars_{i}` | int | Звёзды уровня i (0–3) |
| `zr_hints` | int | Оставшиеся жетоны подсказок |
| `zr_unlocked` | int | Индекс последнего открытого уровня |

---

## 7. Ассеты — полный список и промты для генерации

Все ассеты хранятся в `game/assets/`.  
Регистрируются в `pubspec.yaml` в секции `flutter.assets`.  
Централизованные пути — в `lib/theme/asset_paths.dart` (`ZAssets`).

---

### 7.1 Бренд (`assets/brand/`)

#### `game_name.png`
**Использование:** логотип на LoadingScreen и HomeScreen  
**Размер:** ~800×200px (широкоформатный лого)  
**Промт для генерации:**
```
Game logo for "ZEUS RISING" in ancient Greek style.
Text "ZEUS RISING" in bold serif uppercase font with lightning bolt
replacing the letter I in RISING. Gold and electric blue color scheme.
Dark navy background (#080C1E). Glowing electric blue outline effect.
Stone-carved texture on letters. PNG with transparency. Aspect ratio 4:1.
Style: epic fantasy game logo, Greek mythology aesthetic.
```

#### `icon.png`
**Использование:** иконка приложения (flutter_launcher_icons)  
**Размер:** 1024×1024px  
**Промт для генерации:**
```
App icon for a Greek mythology puzzle game. Zeus's face or lightning bolt
symbol in a circular medallion. Gold and deep navy color palette.
Ancient Greek ornamental border. Bold, recognizable at small sizes.
1024x1024px, PNG, no transparency (solid background).
Style: premium mobile game icon, flat with subtle gradients.
```

---

### 7.2 Геймплей (`assets/gameplay/`)

#### `arena_zeus.png`
**Использование:** полноэкранный фон на всех экранах  
**Размер:** 1290×2796px (iPhone Pro Max portrait)  
**Промт для генерации:**
```
Full-screen background for a Greek mythology mobile game.
Ancient Greek marble arena or amphitheater seen from above/angle.
Zeus standing on clouds in the distance, lightning crackling around him.
Dark dramatic sky with deep navy and purple tones (#080C1E base).
Gold accents on marble columns and floor tiles.
No UI elements, clean background. Vertical portrait orientation 9:19.5.
Style: painted game background art, epic and atmospheric.
```

#### `zeus_hero.webp`
**Использование:** герой Зевс на LoadingScreen и HomeScreen  
**Размер:** ~600×800px (portrait)  
**Промт для генерации:**
```
Hero character illustration of Zeus for a mobile game.
Zeus in ancient Greek armor, holding a glowing lightning bolt.
Dramatic electric blue glow from the lightning bolt (#4BE8FF).
Gold and white clothing, muscular, confident pose facing slightly left.
Transparent background (PNG/WEBP). No base or platform.
Style: 2D game character art, detailed painterly style, epic.
Size: approximately 600x800px portrait.
```

#### `boulder_a.webp`, `boulder_b.webp`, `boulder_c.webp`, `boulder_d.webp`
**Использование:** препятствия на сетке (4 варианта), назначаются через `boulderVariant`  
**Размер:** 128×128px (квадрат под ячейку сетки)  
**Промт для генерации (4 варианта — изменить форму/трещины):**
```
Game asset: ancient Greek marble boulder / rock obstacle for a grid puzzle game.
Square tile, 128x128px. Cracked marble texture, white-grey with gold veins.
Slight 3D perspective, top-down view. No background (transparent).
Style: mobile game tile asset, clean edges, slightly stylized.
Variant A: round boulder, single large crack.
Variant B: angular boulder, two crossing cracks.
Variant C: broken column fragment, cylindrical.
Variant D: jagged rock with gold mineral veins.
WEBP format, transparent background.
```

#### `br_grid_tile_marble.webp`
**Использование:** пустая ячейка сетки (фон под каждую клетку)  
**Размер:** 128×128px  
**Промт для генерации:**
```
Game tile asset: polished white marble square tile for a grid puzzle game.
128x128px. Subtle marble texture with faint grey/gold veining.
Slight inner shadow/bevel to suggest depth. Fits in a dark navy grid.
Clean edges, seamless tiling. Transparent PNG/WEBP.
Style: mobile game tile, slightly stylized, not photorealistic.
```

#### `br_grid_tile_forbidden.webp`
**Использование:** запрещённая клетка (молния не проходит)  
**Размер:** 128×128px  
**Промт для генерации:**
```
Game tile asset: forbidden / cursed dark tile for a Greek mythology grid puzzle.
128x128px. Dark obsidian or charred stone texture (#880000 to black gradient).
Red semi-transparent overlay hint. Ancient Greek curse rune or skull symbol subtly etched.
Darker than marble tile, feels dangerous. Transparent PNG/WEBP.
Style: mobile game tile, slightly stylized.
```

#### `br_storm_cloud_start.webp`
**Использование:** начальная ячейка (откуда выходит молния)  
**Размер:** 128×128px  
**Промт для генерации:**
```
Game tile asset: storm cloud start tile for a Zeus lightning puzzle game.
128x128px. Dark swirling storm cloud filling the square, electric blue glow (#4BE8FF)
emanating from center suggesting a lightning bolt about to fire.
Fits inside a marble grid tile as overlay. Transparent WEBP/PNG.
Style: mobile game tile, slightly stylized, dramatic.
```

#### `br_altar_empty.webp`
**Использование:** алтарь до попадания молнии  
**Размер:** 128×128px  
**Промт для генерации:**
```
Game tile asset: ancient Greek altar tile for a puzzle game. Empty state.
128x128px. Small stone altar / pedestal with unlit bowl or torch on top.
Marble and gold trim. Unlit, neutral state — waiting for lightning.
Transparent WEBP/PNG. Fits inside a marble grid cell.
Style: mobile game tile, slightly stylized, detailed.
```

#### `br_altar_charged.webp`
**Использование:** алтарь после победы (молния попала)  
**Размер:** 128×128px  
**Промт для генерации:**
```
Game tile asset: ancient Greek altar tile — charged / activated state.
128x128px. Same altar as empty state but now blazing with electric blue lightning fire (#4BE8FF).
Glowing dramatically, sparks flying, bowl/torch fully lit with lightning energy.
Transparent WEBP/PNG. Victory/success visual state.
Style: mobile game tile, slightly stylized, dramatic glow effect.
```

#### `br_reflector_shield_slash.webp`
**Использование:** зеркальный щит `/` (ставится игроком)  
**Размер:** 128×128px  
**Промт для генерации:**
```
Game tile asset: mirror shield reflector for a lightning bolt puzzle game.
128x128px. Ancient Greek round shield (aspis) cut diagonally, placed at 45°
(slash / orientation, bottom-left to top-right).
Polished bronze/gold surface, reflective. Lightning reflects off surface.
Transparent WEBP/PNG. Fits in a marble grid cell.
Style: mobile game tile asset, stylized, slightly 3D perspective.
```

#### `br_reflector_shield_backslash.webp`
**Использование:** зеркальный щит `\` (ставится игроком)  
**Размер:** 128×128px  
**Промт для генерации:**
```
Game tile asset: mirror shield reflector for a lightning bolt puzzle game.
128x128px. Same Greek shield as slash variant but mirrored — placed at 45°
(backslash \ orientation, top-left to bottom-right).
Polished bronze/gold surface, reflective.
Transparent WEBP/PNG. Fits in a marble grid cell.
Style: mobile game tile asset, stylized, slightly 3D perspective.
```

#### `br_lightning_horizontal.webp`  
**Использование:** декоративная рамка сетки — верхний и нижний края *(запланировано, не используется)*  
**Размер:** 256×64px (горизонтальная полоса)  
**Промт для генерации:**
```
Game border asset: horizontal lightning bolt strip for a Greek mythology grid frame.
256x64px wide horizontal strip. Electric lightning bolt texture running left-to-right.
Colors: electric blue (#4BE8FF) core, white highlights, subtle glow.
Seamlessly tileable horizontally. Transparent WEBP/PNG.
Style: mobile game decorative border, stylized lightning energy.
```

#### `br_lightning_vertical.webp`
**Использование:** декоративная рамка сетки — левый и правый края *(запланировано, не используется)*  
**Размер:** 64×256px (вертикальная полоса)  
**Промт для генерации:**
```
Game border asset: vertical lightning bolt strip for a Greek mythology grid frame.
64x256px tall vertical strip. Electric lightning bolt texture running top-to-bottom.
Colors: electric blue (#4BE8FF) core, white highlights, subtle glow.
Seamlessly tileable vertically. Transparent WEBP/PNG.
Style: mobile game decorative border, stylized lightning energy.
```

#### `br_lightning_corner.webp`
**Использование:** углы рамки сетки (поворачивается на 0°/90°/180°/270°) *(запланировано, не используется)*  
**Размер:** 64×64px  
**Промт для генерации:**
```
Game corner asset: lightning bolt corner piece for a Greek mythology grid frame.
64x64px square. Lightning bolt turning 90° — from horizontal to vertical direction,
bottom-left corner orientation (rotated via code for other corners).
Colors: electric blue (#4BE8FF) core, white highlights, glow.
Transparent WEBP/PNG.
Style: mobile game decorative corner, matches horizontal/vertical lightning strips.
```

#### `br_seal_victory.webp`
**Использование:** оверлей победы поверх сетки  
**Размер:** ~600×400px (широкоформатный)  
**Промт для генерации:**
```
Game overlay seal: victory / triumph seal for a Zeus lightning puzzle game.
Approximately 600x400px. Ancient Greek wax seal or medallion style.
Text "VICTORY" or "ZEUS APPROVES" in dramatic serif font.
Lightning bolts radiating outward, gold and electric blue (#4BE8FF) colors.
Eagle or thunderbolt symbol in the center. Glowing, celebratory feel.
Transparent background WEBP/PNG.
Style: epic mobile game victory screen element, ancient Greek aesthetic.
```

#### `br_seal_failed.webp`
**Использование:** оверлей провала после 3 неудачных попыток *(запланировано, не используется)*  
**Размер:** ~600×400px  
**Промт для генерации:**
```
Game overlay seal: failure / defeat seal for a Zeus lightning puzzle game.
Approximately 600x400px. Ancient Greek broken seal or shattered medallion.
Text "FAILED" or "ZEUS IS DISPLEASED" in bold serif font.
Cracked stone texture, red and dark tones, dramatic shadows.
Broken thunderbolt symbol. Ominous, disappointed mood.
Transparent background WEBP/PNG.
Style: epic mobile game failure screen element, ancient Greek aesthetic.
```

#### `bolt_frame1.webp`, `bolt_frame2.webp`, `bolt_frame3.webp`
**Использование:** декоративные кадры молнии (уголки экрана выбора уровня, анимация) *(запланировано, не используется)*  
**Размер:** 64×64px каждый  
**Промт для генерации:**
```
Game decoration asset: small lightning bolt frame/icon for UI decoration.
64x64px. Miniature stylized lightning bolt in Greek mythology style.
Three variants (frames 1-3) for subtle animation or use as decorative corners.
Frame 1: small compact bolt, slightly curved.
Frame 2: longer bolt, more angular.
Frame 3: forked bolt with two tips.
Electric blue (#4BE8FF), white core, subtle glow. Transparent WEBP/PNG.
Style: mobile game UI decoration, miniature, elegant.
```

---

## 8. Запланированные улучшения (из GAME_SPEC.md)

### 8.1 Рамка сетки из молний
Использовать `br_lightning_horizontal.webp`, `br_lightning_vertical.webp`, `br_lightning_corner.webp` для декоративной рамки вокруг игровой сетки.  
Реализация: `DecoratedBox` или дополнительный `CustomPainter`-слой вне `Stack` сетки.

### 8.2 Оверлей провала
Показывать `br_seal_failed.webp` после **3 подряд неудачных ударов** на одном уровне.  
Структура: аналогично victory-оверлею (полупрозрачный фон + картинка + кнопка RETRY).

### 8.3 Декоративные bolt-frame иконки
Использовать `bolt_frame1-3.webp` как:
- Маленькие угловые акценты на тайлах выбора уровня
- Анимированные угловые декорации хедера GameScreen

### 8.4 Перепроектирование уровней
Текущие уровни слишком простые. Нужны уровни где:
- Алтарь не достижим прямой линией от старта
- Очевидные пути заблокированы
- 6×6 и 7×7 требуют минимум 3 поворота
- `maxReflectors` = минимальное решение без запаса

---

## 9. Запуск и сборка

```bash
cd "/Users/artsiom/greensun/3_Zeus/Zeus Rising/game"
flutter pub get
flutter build ios --simulator --no-codesign

# Тест решаемости уровней
flutter test test/solvability_test.dart

# Все тесты
flutter test
```

---

## 10. Структура проекта (итоговая)

```
Zeus Rising/
├── zeus1(zr).md               ← этот файл
├── GAME_SPEC.md               ← техническое ТЗ для ИИ-агентов
└── game/                      ← Flutter проект
    ├── pubspec.yaml
    ├── lib/
    │   ├── main.dart
    │   ├── app.dart
    │   ├── theme/
    │   │   ├── palette.dart
    │   │   └── asset_paths.dart
    │   ├── core/
    │   │   ├── save_store.dart
    │   │   └── progress_state.dart
    │   ├── game/
    │   │   ├── bolt_model.dart
    │   │   └── level_data.dart
    │   └── screens/
    │       ├── loading_screen.dart
    │       ├── home_screen.dart
    │       ├── level_select_screen.dart
    │       └── game_screen.dart
    ├── assets/
    │   ├── brand/
    │   │   ├── game_name.png
    │   │   └── icon.png
    │   └── gameplay/
    │       ├── arena_zeus.png
    │       ├── zeus_hero.webp
    │       ├── bolt_frame1.webp
    │       ├── bolt_frame2.webp
    │       ├── bolt_frame3.webp
    │       ├── boulder_a.webp
    │       ├── boulder_b.webp
    │       ├── boulder_c.webp
    │       ├── boulder_d.webp
    │       ├── br_grid_tile_marble.webp
    │       ├── br_grid_tile_forbidden.webp
    │       ├── br_storm_cloud_start.webp
    │       ├── br_altar_empty.webp
    │       ├── br_altar_charged.webp
    │       ├── br_reflector_shield_slash.webp
    │       ├── br_reflector_shield_backslash.webp
    │       ├── br_lightning_horizontal.webp
    │       ├── br_lightning_vertical.webp
    │       ├── br_lightning_corner.webp
    │       ├── br_seal_victory.webp
    │       └── br_seal_failed.webp
    ├── test/
    │   ├── solvability_test.dart
    │   └── widget_test.dart
    └── ios/
        └── Runner/
            └── Assets.xcassets/
                ├── AppIcon.appiconset/
                └── LaunchImage.imageset/
```
