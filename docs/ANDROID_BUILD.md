# Сборка APK для Android (Godot 4.3+)

Пошаговая инструкция для этого проекта. Проверено открытие проекта и настройки
сцены в Godot 4.3; саму сборку `.apk` я не выполнял (нет Android SDK в среде).

## 0. Что нужно установить

1. **Godot 4.3+** (стандартная версия, не .NET).
2. **Export Templates** для своей версии: меню `Editor → Manage Export Templates → Download and Install`.
3. **OpenJDK 17** (например, Temurin 17). Godot 4.3 требует JDK 17.
4. **Android SDK** через Android Studio или cmdline-tools:
   - Platform Tools (`adb`),
   - Build Tools 34,
   - Platform 34.

## 1. Указать пути в Godot

`Editor → Editor Settings → Export → Android`:

- `Java SDK Path` — папка JDK 17 (например `C:/Program Files/Eclipse Adoptium/jdk-17`).
- `Android SDK Path` — папка SDK (например `C:/Users/<user>/AppData/Local/Android/Sdk`).
- `Debug Keystore` — можно оставить пустым, Godot создаст отладочный ключ сам.
  На Windows путь по умолчанию: `C:/Users/<user>/AppData/Roaming/Godot/keystores/debug.keystore`.

Перезапусти Godot после смены путей.

## 2. Проверить настройки проекта (уже сделано)

- Экран 480x270, `stretch/mode = viewport`, nearest-фильтр, окно 1280x720.
- `window/handheld/orientation = 4` — поворот по датчику в ландшафте.
- Рендерер `gl_compatibility` — работает на старых телефонах, где нет Vulkan.
- Слои физики, ввод (WASD/JKL) и HUD (стик + A/B/C) уже настроены.

## 3. Ключ подписи (релиз)

Без подписи APK не поставится на телефон. Создай ключ один раз:

```bash
keytool -genkeypair -v -keystore bloodaxe.keystore \
  -alias bloodaxe -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass "ПАРОЛЬ" -keypass "ПАРОЛЬ" \
  -dname "CN=Blood Axe, OU=Game, O=Eys, L=City, S=Region, C=RU"
```

Пароли держи вне репозитория. `*.keystore` и `export_presets.cfg` уже в `.gitignore`:
файл пресета содержит пути и пароли ключа, поэтому он не коммитится.

## 4. Пресет экспорта

Готовый пресет лежит в `export_presets.cfg` (локальный файл, не в git).
Если файла нет — скопируй `docs/export_presets.example.cfg` в корень проекта
как `export_presets.cfg`.

Ключевые поля:

- `package/unique_name = "com.eys867.bloodaxe"` — должен быть уникальным,
  поменяй под себя.
- `version/code = 1`, `version/name = "0.1.0"` — увеличивай `code` с каждой сборкой.
- `architectures/arm64-v8a = true`, остальные `false` — современные телефоны,
  APK меньше.
- `package/signed = true` — подписывать.
- `gradle_build/use_gradle_build = false` — быстрая сборка без Gradle.

## 5. Экспорт

1. `Project → Export…` → выбери пресет **Android**.
2. Внизу: `Release`, укажи keystore и пароли (Release), если нужен подписанный релиз.
3. Проверь `Screen` и `Version`, затем `Export Project…`.
4. Для теста на телефоне хватит `Debug` + галочка `Use Debug` (подпись отладочным ключом).

APK появится в `build/blood_axe.apk`.

Установка:

```bash
adb install -r build/blood_axe.apk
```

Проверка логов с устройства:

```bash
adb logcat | grep -i godot
```

## 5.1 Ошибки, которые Godot не показывает понятно

Проверено на этом проекте:

1. `Cannot export project with preset "Android" due to configuration errors:` и пустой список.
   Причина: в `project.godot` нет `rendering/textures/vram_compression/import_etc2_astc=true`.
   Уже включено. Без этого Android-экспорт запрещён, а сообщение пустое.
2. `All located 'apksigner' tools ... failed to execute` → APK соберётся, но будет без подписи,
   и телефон его не поставит. `apksigner.bat` нужен `java` в `PATH`: задай `JAVA_HOME`
   и добавь `<JDK>/bin` в `PATH` перед запуском Godot.
3. `INSTALL_FAILED_USER_RESTRICTED: Install canceled by user` на Xiaomi/Redmi:
   включи в настройках разработчика «Установка через USB» (Install via USB).
   Без этого `adb install` не работает, но APK можно поставить вручную:
   `adb push build/blood_axe.apk /sdcard/Download/`, затем открыть файл на телефоне и нажать «Установить».

## 6. Проверка на телефоне

1. Запусти игру, проверь ландшафт и что HUD не перекрывает игрока.
2. Стик: 8 направлений, палец держится на месте.
3. Двойной тап по стику — бег. A — комбо, B — прыжок, C — магия.
4. Дойди до первой волны: камера запирается, враги атакуют по очереди.
5. Проверь посадку на ящера (B рядом) и сбивание с седла сильным ударом.
6. Если кнопки мелкие на маленьком экране — увеличь радиусы
   в `scripts/ui/touch_controls.gd` (`ATTACK_RADIUS`, `JUMP_RADIUS`, `MAGIC_RADIUS`)
   и сдвинь центры к краям.

## 7. Частые ошибки

| Ошибка | Причина и решение |
|---|---|
| `Android SDK path must be configured` | не задан путь в Editor Settings → Export → Android |
| `Android build template not installed` | включён `use_gradle_build`, но не установлен шаблон: `Project → Install Android Build Template` |
| `Missing export templates` | не скачаны Export Templates для версии Godot |
| `Keystore is not configured` | укажи keystore и пароли в окне Export для Release |
| Чёрный экран на телефоне | проверь `renderer/rendering_method = gl_compatibility` и обнови драйверы/прошивку |
| `adb: device unauthorized` | подтверди отладку по USB на телефоне |
| APK не ставится рядом со старой версией | `version/code` не увеличили или другой keystore |

## 8. Публикация в Google Play (позже)

Play требует формат `.aab` и Play App Signing:

1. В пресете: `gradle_build/use_gradle_build = true`, `gradle_build/export_format = 1` (AAB).
2. `Project → Install Android Build Template`.
3. `target_sdk` 34+, `min_sdk` 24.
4. Экспорт `.aab` и загрузка в консоль Play.

## 9. Что осталось для полного релиза

- Экономика/баланс: HP врагов, урон, тайминги волн.
- Звук: сейчас его нет совсем.
- Магазин/разрешения не нужны, сеть не требуется.
