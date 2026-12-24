# IRON MANDATE

**Жанр:** 3D open-world action / симулятор президента  
**Платформа:** Android, альбомная ориентация  
**Текущий движок:** Unity 6.3.11f1, URP 17.3.0  
**Язык:** русский  
**Сеттинг:** Республика Велория, столица Новоград

> **Текущий статус:** Unity-порт находится на этапе подготовки импортируемого контента и playable-сцены. В репозитории есть Editor-инструменты для импорта CC0-города и humanoid-персонажа, мобильный контроллер, камера, HUD и аудит сборки. Импорт ассетов, запуск Unity Editor, компиляция и Android APK пока не подтверждены. Не считайте APK готовым до успешного Unity build и проверки на устройстве.

## Что уже подготовлено в UnityPort

- Unity project settings под Unity 6.3.11f1 и URP 17.3.0.
- Импортёр CC0 City Stack: загрузка и установка исходного Unity-проекта города с сохранением .meta-файлов.
- Импортёр Quaternius humanoid: FBX-модели, текстуры, Humanoid rig, URP-материал и prefab игрока.
- Импортёр Quaternius Universal Animation Library: Humanoid clips Idle/Walk/Sprint и Blend Tree контроллер.
- Third-person mobile controller: CharacterController, движение, бег, гравитация и управление камерой.
- Third-person camera rig с плечевым смещением и плавным следованием.
- Quaternius UAL1 Humanoid Blend Tree: Idle/Walk/Sprint.
- Первое управляемое транспортное средство: Kenney luxury SUV prefab, Rigidbody-контроллер, вход/выход и мобильная кнопка взаимодействия.
- Landscape HUD: экранные кнопки движения, бег и свайп для поворота камеры.
- Unity Project Pipeline: аудит сцены, prefab, skinned mesh, URP, Android package ID и Build Settings; отдельная команда Android APK build.
- Документация по источникам ассетов, лицензиям и миграции.

## Первый запуск Unity-порта

Требуется Unity **6.3.11f1** с модулем Android Build Support (SDK/NDK и OpenJDK). Editor setup включает Input System Package (New); после первого запуска перезапустите Editor, если Unity запросит это.

1. Склонируйте репозиторий и откройте папку UnityPort через Unity Hub.
2. Дождитесь импорта пакетов и компиляции Editor-скриптов.
3. В меню Unity выберите **IRON MANDATE → Install CC0 City Assets (90 MB)**. Дождитесь окончания загрузки и импорта городской сцены.
4. Не закрывая импортированную городскую сцену, выберите **IRON MANDATE → Import CC0 Humanoid Characters**. Дождитесь создания FBX, материалов, prefab игрока и playable-сцены.
5. Запустите **IRON MANDATE → Quality → Run Project Audit**. Отчёт сохраняется в Builds/Reports/project-audit.txt.
6. Исправьте все [FAIL] в отчёте. Затем откройте Assets/Scenes/Novograd_Playable.unity и проверьте сцену вручную.

Импортёры загружают внешние CC0-ассеты при запуске меню. Эти бинарные модели и текстуры не присутствуют в Git до выполнения импорта и отдельного коммита результатов.

## Управление прототипом

- Удержание и перемещение пальца в левой зоне — движение виртуальным стиком.
- Свайп в правой половине экрана — поворот камеры.
- Удержание нижней правой зоны — бег.
- Подойдите к SUV и нажмите «СЕСТЬ В АВТО»; левая зона управляет газом/реверсом и рулём, правая — камерой; кнопка меняется на «ВЫЙТИ ИЗ АВТО». Скорость отображается в HUD.
- В Editor: WASD/стрелки, Shift и движение мыши при зажатой правой кнопке.
- В Unity Editor доступно управление клавиатурой и мышью.

Текущая реализация HUD использует IMGUI как прототип. Контроллер персонажа подключает Blend Tree Idle/Walk/Sprint, но импорт и визуальная проверка клипов ещё не выполнены. Финальный Canvas UI, vehicle controller, NPC AI, миссии и игровые системы из исходного Godot-прототипа ещё не перенесены в Unity.

## Сборка Android APK

После успешного импорта ассетов и прохождения аудита:

1. Установите Android Build Support для Unity 6.3.11f1.
2. Убедитесь, что в Build Settings включена сцена Assets/Scenes/Novograd_Playable.unity.
3. Запустите **IRON MANDATE → Quality → Build Android APK**.
4. Выходной файл: UnityPort/Builds/Android/IRON-MANDATE.apk.

Для GitHub Actions предусмотрен ручной workflow Unity Android build. В настройках репозитория должны быть заданы секреты UNITY_LICENSE (Personal) либо UNITY_EMAIL, UNITY_PASSWORD и UNITY_SERIAL (Pro/Plus). Workflow не заменяет проверку APK на реальном Android-устройстве.

## Исходный Godot-прототип

Корневые project.godot, scenes/, scripts/ и assets/ — сохранённая предыдущая версия игры на Godot. Она оставлена для справки и переноса игровых систем. Её старый Android export workflow больше не является сборкой текущего Unity-проекта.

## Источники и лицензии

Список источников, прямых ссылок и условий использования: UnityPort/ASSET_SOURCES.md.

- Городской набор: Community Core Stack City 01, основанный на CC0-ресурсах Kenney.
- Персонажи: Quaternius Universal Base Characters, CC0.

## Документация

- План миграции: UnityPort/MIGRATION_PLAN.md
- Источники ассетов: UnityPort/ASSET_SOURCES.md
- Инструкция по сборке: BUILD_GUIDE.md
- Текущий список задач: TODO.md
- История изменений: CHANGELOG.md

## Правила качества

- Не подменять персонажей, здания и транспорт кубами, капсулами или другими примитивными заглушками.
- Не объявлять импорт, компиляцию, runtime или APK проверенными без фактического запуска Unity.
- Не коммитить пароли, keystore и секреты CI.
- Отмечать неперенесённые игровые системы как незавершённые.
