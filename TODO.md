# TODO — IRON MANDATE

## Текущая ветка: Unity 6.3.11f1 / URP 17.3.0

### Подготовлено в исходниках
- [ГОТОВО] Unity project skeleton и manifest с URP 17.3.0 и Input System 1.11.2.
- [ГОТОВО] Editor importer для CC0 City Stack с копированием Assets и .meta-файлов.
- [ГОТОВО] Editor importer для Quaternius humanoid FBX, текстур, Humanoid rig и URP-материала.
- [ГОТОВО] Editor importer для Quaternius UAL1 animations и сборки Humanoid Blend Tree Idle/Walk/Sprint.
- [ГОТОВО] Создание player prefab с настоящим SkinnedMeshRenderer и CharacterController.
- [ГОТОВО] ThirdPersonMobileController: движение, гравитация, бег, клавиатура и параметр скорости Animator.
- [ГОТОВО] Импорт Quaternius Universal Animation Library (CC0), Humanoid retarget и Blend Tree Idle/Walk/Sprint.
- [ГОТОВО] ThirdPersonCameraRig с плавным follow и плечевым смещением.
- [ГОТОВО] Kenney luxury SUV prefab с Rigidbody, BoxCollider, камерой, входом/выходом и мобильным управлением.
- [ГОТОВО] LandscapeMobileHUD: сенсорное движение, бег и свайп камеры.
- [ГОТОВО] UnityProjectPipeline: аудит сцены, prefab, skinned mesh, Humanoid controller, UAL assets, SUV, URP, Input System, Android ID и Build Settings; Android build method.
- [ГОТОВО] Документация источников ассетов и ограничений миграции.

### Требует фактического запуска в Unity
- [НЕ ПРОВЕРЕНО] Открыть Unity 6.3.11f1, дождаться компиляции и исправить реальные compile errors.
- [НЕ ПРОВЕРЕНО] Проверить импорт UAL1_Standard.fbx, наличие Idle_Loop/Walk_Loop/Sprint_Loop и Animator Controller.
- [НЕ ПРОВЕРЕНО] Запустить импортёр CC0 City Stack и проверить сцену, материалы, коллизии и масштаб.
- [НЕ ПРОВЕРЕНО] Запустить импортёр Quaternius и проверить текстуры, Humanoid avatar, prefab и spawn point.
- [НЕ ПРОВЕРЕНО] Запустить Unity Project Audit; устранить все ошибки отчёта.
- [НЕ ПРОВЕРЕНО] Проверить камеру, сенсорное управление, HUD, посадку/выход и поведение SUV на Android.
- [НЕ СДЕЛАНО] Собрать APK и установить на физическое Android-устройство.

### Следующие игровые системы
- [НЕ ПРОВЕРЕНО] Проверить в Unity Editor retarget Humanoid клипов Idle/Walk/Sprint, плавность Blend Tree и root-motion.
- [НЕ СДЕЛАНО] Сделать полноценный Canvas UI вместо IMGUI-прототипа.
- [ЗАГЛУШКА] Один президентский SUV и базовая физика/посадка подготовлены в коде; нужны проверка масштаба, коллизий, подвески, колёс и дорожного поведения.
- [НЕ СДЕЛАНО] Полноценный автопарк, несколько классов транспорта, пассажиры и продвинутый vehicle physics.
- [НЕ СДЕЛАНО] Разместить транспорт и игровые точки интереса в городе; настроить навигацию и коллизии.
- [НЕ СДЕЛАНО] Перенести NPC, диалоги, охрану и поведение прохожих.
- [НЕ СДЕЛАНО] Перенести президентский терминал, 20 указов, рейтинг, журнал, телефон и сохранения.
- [НЕ СДЕЛАНО] Перенести боевую систему, оружие, противников, спецоперации и систему поражения.
- [НЕ СДЕЛАНО] Перенести кат-сцену кортежа и систему миссий.
- [НЕ СДЕЛАНО] Подключить лицензированные аудиоассеты, окружение и эффекты.
- [НЕ СДЕЛАНО] Оптимизировать город: LOD, occlusion culling, light baking, texture budgets, pooling и профили качества.

## Арт-пайплайн и ограничения
- [ГОТОВО] Запрет на процедурные примитивы в качестве финальных игровых моделей зафиксирован в требованиях.
- [ЗАГЛУШКА] Импортёры написаны, но сами бинарные FBX/текстуры появятся в проекте только после запуска Unity Editor и скачивания.
- [ЗАГЛУШКА] Quaternius humanoid rig и Blend Tree подготовлены в коде; фактический импорт FBX и визуальная проверка анимаций ещё не выполнены.
- [ЗАГЛУШКА] Городской набор стилизованный low-poly/CC0, не фотореалистичный.
- [НЕ СДЕЛАНО] Проверить лицензии и состав каждого импортируемого файла; сохранить источник и лицензию рядом с ассетами.

## CI и сборка
- [ГОТОВО] Добавлен Unity Editor audit/build entry point.
- [ГОТОВО] Добавлен ручной Unity Android CI workflow, использующий Unity 6.3.11f1 и Android Build Support.
- [НЕ ПРОВЕРЕНО] GitHub Actions Unity build требует корректных секретов UNITY_EMAIL, UNITY_PASSWORD и UNITY_LICENSE (Personal) либо UNITY_SERIAL (Pro/Plus).
- [НЕ ПРОВЕРЕНО] Unity build workflow не запускался; нет подтверждённого Unity APK.
- [ЗАГЛУШКА] Старый Godot-проект сохранён в корне репозитория как legacy prototype.

## Критерии готовности
- [НЕ СДЕЛАНО] Unity Editor открывает проект без ошибок компиляции.
- [НЕ СДЕЛАНО] Городская сцена и humanoid prefab импортированы и визуально проверены.
- [НЕ СДЕЛАНО] Аудит UnityProjectPipeline проходит без [FAIL].
- [НЕ СДЕЛАНО] Android APK собирается с итогом BuildResult.Succeeded.
- [НЕ СДЕЛАНО] APK устанавливается и проходит тест запуска, управления, сохранения и производительности на устройстве.
