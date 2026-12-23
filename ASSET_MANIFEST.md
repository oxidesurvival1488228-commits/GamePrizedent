# CC0 asset manifest — IRON MANDATE

## Как импортировать
1. Скачайте ZIP по ссылкам ниже, проверьте лицензию в архиве.
2. Распакуйте OGG в assets/audio/; GLB/GLTF/TS​​CN — в соответствующую папку assets/models/.
3. Для моделей предпочтителен .glb/.gltf или сцена Godot .tscn. FBX/OBJ/Blend при необходимости откройте в Blender и экспортируйте в glTF Binary (.glb).
4. После копирования файлов откройте проект в Godot и дождитесь импорта. Запуск проекта с отсутствующими файлами использует процедурные заглушки.

## Звуки — Kenney, CC0 1.0
- RPG Audio — https://kenney.nl/assets/rpg-audio
- Прямой ZIP: https://kenney.nl/media/pages/assets/rpg-audio/8e99002d76-1677590336/kenney_rpg-audio.zip
- Interface Sounds — https://kenney.nl/assets/interface-sounds
- Прямой ZIP: https://kenney.nl/media/pages/assets/interface-sounds/fa43c1dd4d-1677589452/kenney_interface-sounds.zip
- Из RPG Audio подберите оригинальные OGG; подходящие файлы (footstep00.ogg, footstep06.ogg, metalClick.ogg, bookPlace1.ogg, doorOpen_1.ogg) скопируйте в assets/audio/.
- footstep00.ogg — ходьба; footstep06.ogg — бег; metalClick.ogg — перезарядка; bookPlace1.ogg — печать; doorOpen_1.ogg — дверь.
- gunshot.ogg, siren.ogg, rain_loop.ogg и city_ambient.ogg — отдельные CC0-записи пока не выбраны; не переименовывайте неподходящий звук вместо них.
- click_001.ogg — короткий клик из Interface Sounds.
- Freesound CC0 search: https://freesound.org/search/?q=rain&f=license:%22Creative+Commons+0%22 — проверить лицензию каждого конкретного файла.

## 3D-модели — CC0
- Quaternius Cars Pack: https://quaternius.com/packs/cars.html — CC0, FBX/OBJ/Blend. Альтернативная страница: https://quaternius.itch.io/lowpoly-cars. Экспортировать выбранные машины в GLB и положить в assets/models/vehicles/.
- Kenney Blocky Characters: https://kenney.nl/assets/blocky-characters — CC0, модели персонажей. Экспортировать GLB в assets/models/characters/.
- Kenney City Kit Roads: https://kenney-assets.itch.io/city-kit-roads — CC0; экспортировать GLB в assets/models/city/.
- Kenney Blaster Kit: https://kenney.nl/assets/blaster-kit — CC0, стилизованное оружие; GLB в assets/models/weapons/.
- Здания: конкретный проверенный CC0-набор пока не выбран; фасады остаются процедурными.

## PBR
- Poly Haven Asphalt 01: https://polyhaven.com/a/asphalt_01 — CC0. Скачать 1K diffuse JPG в assets/textures/asphalt_01_diffuse.jpg.
- Poly Haven Concrete Pavement: https://polyhaven.com/a/concrete_pavement — CC0. Скачать 1K diffuse JPG в assets/textures/concrete_pavement_diffuse.jpg.
- Не брать 8K на мобильный проект. Normal/roughness maps подключать после проверки памяти.

## Runtime model loader
scripts/asset_model_loader.gd загружает первый подходящий .glb, .gltf или .tscn из папки. Если имя файла содержит подсказку роли (limo, police, hospital, bandit, bodyguard), загрузчик предпочитает его. Если подходящей сцены нет, используется процедурная модель.
Файлы-модели должны иметь корректный масштаб, ориентацию (вперёд по -Z) и корневой Node3D. Текущая версия выбирает первый совпавший файл в категории; для разных машин и ролей лучше класть отдельные сцены с характерными именами.

## Встроенные Godot-сцены (добавлены в репозиторий)
Следующие ресурсы — авторские low-poly Godot PackedScene, описанные текстом в .tscn и не требующие Blender или стороннего ZIP:
- assets/models/vehicles/: limo, police_sedan, suv, sedan, ambulance, press_van.
- assets/models/characters/: bandit, bodyguard, police_officer, civilian.
- assets/models/buildings/: hospital, police_station, office, committee.
- assets/models/city/: road_barrier, street_lamp.
- assets/models/weapons/: service_pistol.
Загрузчик регистрирует точные пути в MODEL_FILES, а игровые системы используют их с fallback. Эти сцены не являются копиями ассетов Kenney/Quaternius и не заявляются как скачанные CC0-модели. Это геометрические прототипы для раннего тестирования; финальные модели, UV, текстуры, коллизии и анимации персонажей ещё потребуются.
