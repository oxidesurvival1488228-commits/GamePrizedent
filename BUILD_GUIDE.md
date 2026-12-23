# Сборка Android APK

## Требования
- Godot 4.x (рекомендуется актуальная стабильная версия 4.x).
- Совпадающие Export Templates для установленной версии Godot.
- Android SDK: Platform Tools, Build Tools и Android Platform.
- JDK 17 (проверьте требования конкретной версии Godot).
- Для release-сборки — собственный keystore. Не добавлять keystore и пароли в Git.

## Настройка Godot
1. Откройте Project Manager → Import и выберите `project.godot`.
2. Откройте проект и убедитесь, что главная сцена запускается без ошибок.
3. Установите Export Templates через Editor → Manage Export Templates.
4. Откройте Editor Settings → Export → Android и укажите пути к Android SDK и JDK.
5. Откройте Project → Export, добавьте Android preset (если он отсутствует) и проверьте параметры.
6. Для первого теста используйте debug APK и архитектуру arm64-v8a.
7. Установите APK на устройство и проверьте управление, ориентацию, звук и стабильность.

## Настройки проекта
- Ориентация: landscape.
- Renderer: Compatibility (мобильный профиль).
- Архитектура для современных Android-устройств: arm64-v8a.
- Package name должен быть уникальным перед публикацией.
- Release APK должен быть подписан собственным keystore.

## Текущее состояние
Экспортный preset — стартовая конфигурация, не подтверждённая фактической сборкой. Android SDK/JDK и Export Templates в репозитории не хранятся. APK не считается готовым, пока он не собран и не проверен на устройстве.

## Типовые проблемы
- Ошибка шаблонов: установите Export Templates той же версии, что и редактор Godot.
- Ошибка SDK/JDK: перепроверьте пути и совместимость версий.
- APK не устанавливается: проверьте архитектуру, подпись и package name.
- Чёрный экран/низкий FPS: проверьте Renderer Compatibility, освещение, текстуры и логи Android.
