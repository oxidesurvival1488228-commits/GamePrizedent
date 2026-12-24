# Сборка IRON MANDATE — Unity Android

## Требования
- Unity **6.3.11f1**.
- Android Build Support, Android SDK & NDK Tools и OpenJDK, установленные через Unity Hub.
- Импортированные городская сцена и Quaternius humanoid assets.
- Editor setup автоматически включает Input System Package (New); при первом импорте Unity может запросить перезапуск Editor.
- Для GitHub Actions: секреты UNITY_EMAIL, UNITY_PASSWORD и UNITY_LICENSE (Personal) либо UNITY_SERIAL (Pro/Plus).

## Подготовка проекта
1. Откройте UnityPort в Unity Hub и дождитесь импорта пакетов. Editor setup автоматически включает Active Input System; после первого запуска перезапустите Editor, если Unity запросит это.
2. Запустите IRON MANDATE → Install CC0 City Assets (90 MB).
3. После завершения откройте меню IRON MANDATE → Import CC0 Humanoid Characters. Импортёр скачает Quaternius UAL1, создаст Blend Tree Idle/Walk/Sprint и prefab президентского SUV из импортированного Kenney City Kit.
4. Запустите IRON MANDATE → Quality → Run Project Audit.
5. Проверьте Builds/Reports/project-audit.txt. Сборка запрещена, если аудит находит ошибки.
6. Проверьте сцену Assets/Scenes/Novograd_Playable.unity вручную в Editor: масштаб автомобиля, коллизии, точку посадки и управление.

## Локальная сборка
Запустите метод IronMandate.Editor.UnityProjectPipeline.BuildAndroid из Unity Editor/командной строки.

Выходной путь:
UnityPort/Builds/Android/IRON-MANDATE.apk

Параметры Android:
- Package ID: com.ironmandate.veloria
- Ориентация: Landscape
- Целевая платформа: Android
- Тип артефакта: APK

## GitHub Actions
Workflow .github/workflows/unity-android-build.yml запускается вручную через Actions → Unity Android build → Run workflow. Перед запуском добавьте Unity license credentials в Settings → Secrets and variables → Actions. Workflow использует Unity 6.3.11f1 и вызывает тот же audit/build method, что и локальная сборка.

## Важные ограничения
- Импортёры скачивают внешние CC0-ассеты; пока они не были выполнены в Unity Editor, нужных FBX/текстур/сцены в проекте нет.
- GitHub Actions не может заменить ручную визуальную проверку сцены и тест на физическом Android-устройстве.
- APK считается готовым только после успешного BuildReport и проверки установки/запуска.
- Старый project.godot относится к предыдущему Godot-прототипу и не используется для текущей Unity APK.

## Диагностика
- Compile errors: откройте Console и исправьте первую ошибку по порядку.
- Audit failures: следуйте подсказкам в Builds/Reports/project-audit.txt.
- Missing Android module: установите Android Build Support через Unity Hub для точной версии Editor.
- Missing imported assets: повторите соответствующий importer в Unity Editor.
