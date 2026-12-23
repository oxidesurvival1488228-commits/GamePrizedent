# CC0 asset manifest — IRON MANDATE

Бинарные файлы в Git не добавлены: скачайте архивы вручную, проверьте LICENSE.txt и положите выбранные файлы в указанные каталоги.

## Звуки
- Kenney RPG Audio (CC0 1.0): https://kenney.nl/assets/rpg-audio
  - Audio/footstep00.ogg → assets/audio/footstep00.ogg (ходьба)
  - Audio/footstep06.ogg → assets/audio/footstep06.ogg (бег)
  - Audio/metalClick.ogg → assets/audio/metalClick.ogg (перезарядка)
  - Audio/bookPlace1.ogg → assets/audio/bookPlace1.ogg (печать/подписание)
  - Audio/doorOpen1.ogg → assets/audio/doorOpen1.ogg (дверь)
- Kenney Interface Sounds (CC0): https://kenney.nl/assets/interface-sounds
  - любой короткий click OGG → assets/audio/ui_click.ogg
- Отдельные записи TODO, не подменять неподходящими звуками: gunshot.ogg (выстрел), siren.ogg (сирена), rain_loop.ogg (дождь), city_ambient.ogg (эмбиент). Искать на Freesound с фильтром лицензии CC0 1.0 и скачивать оригинал.
- Все назначенные AudioStreamPlayer пути централизованы в scripts/audio_asset_manager.gd.

## 3D-модели
- Quaternius Cars Pack (CC0): https://quaternius.com/packs/cars.html — FBX/OBJ/Blend, положить импортированные модели в assets/models/vehicles/. Пока машины процедурные, подключение модели TODO.
- Kenney City Kit Roads (CC0): https://kenney-assets.itch.io/city-kit-roads — 65+ моделей, ZIP 2.3 MB; распаковать в assets/models/city/. Пока не подключён.
- Kenney Blocky Characters (CC0): https://kenney.nl/assets/blocky-characters — персонажи для NPC, положить в assets/models/characters/. Пока не подключены.
- Здания: TODO, выбрать CC0 городской набор с модульными фасадами, assets/models/buildings/.
- Оружие: TODO, Kenney Blaster Kit https://kenney.nl/assets/blaster-kit (стилизованная модель, не реалистичный пистолет), assets/models/weapons/.
- Mixamo не маркируется здесь как CC0: бесплатность/royalty-free не равна CC0; применять только после отдельной проверки условий.

## PBR текстуры
- Poly Haven Asphalt 01 (CC0): https://polyhaven.com/a/asphalt_01 → скачать только 1K diffuse JPG в assets/textures/asphalt_01_diffuse.jpg.
- Poly Haven Concrete Pavement (CC0): https://polyhaven.com/a/concrete_pavement → скачать только 1K diffuse JPG в assets/textures/concrete_pavement_diffuse.jpg.
- Не использовать 8K ZIP в мобильной сборке; normal/roughness maps можно добавить позже после проверки памяти.
