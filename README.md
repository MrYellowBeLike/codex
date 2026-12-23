# The Last Elevator

Снимок 29 скриптов Luau из Roblox Studio для поиска кода и анализа зависимостей. Place ID `114883102490240`. Изменения в Studio не синхронизируются автоматически. Геометрия, дочерние модели и прочие ресурсы остаются в плейсе.

## С чего начать

- Сервер и запуск забега — ServerMain, LobbyService, ElevatorService.
- Этажи и мебель — FloorGenerator, Suite, Storage, Passage.
- Задания и щиток — ObjectiveService, FuseBoard, InteractionFX.
- Монстры — MonsterService и CreatureMotion.
- Интерфейс и фонарик — ClientMain, UIController, HandLamp.

## Скрипты и прямые импорты

Таблица учитывает простые вызовы require. Связи через MeridianBus, теги и атрибуты нужно проверять отдельно.

| Скрипт | Строк | require |
|---|---:|---|
| [MeridianArrival](src/ReplicatedFirst/MeridianArrival.client.luau) | 68 | — |
| [AudioController](src/StarterPlayer/StarterPlayerScripts/MeridianClient/AudioController.luau) | 82 | — |
| [UIController](src/StarterPlayer/StarterPlayerScripts/MeridianClient/UIController.luau) | 613 | HandLamp |
| [ClientMain](src/StarterPlayer/StarterPlayerScripts/MeridianClient/ClientMain.client.luau) | 4 | UIController, AudioController |
| [CreatureMotion](src/StarterPlayer/StarterPlayerScripts/MeridianClient/CreatureMotion.client.luau) | 545 | — |
| [CabinReflection](src/StarterPlayer/StarterPlayerScripts/MeridianClient/CabinReflection.client.luau) | 122 | — |
| [InteractionFX](src/StarterPlayer/StarterPlayerScripts/MeridianClient/InteractionFX.client.luau) | 335 | — |
| [GuardCall](src/StarterPlayer/StarterPlayerScripts/MeridianClient/GuardCall.client.luau) | 49 | — |
| [GalleryPreload](src/StarterPlayer/StarterPlayerScripts/MeridianClient/GalleryPreload.client.luau) | 10 | — |
| [HandLamp](src/StarterPlayer/StarterPlayerScripts/MeridianClient/HandLamp.luau) | 105 | — |
| [Architecture](src/ServerScriptService/MeridianEngine/Architecture.luau) | 191 | — |
| [DifficultyService](src/ServerScriptService/MeridianEngine/DifficultyService.luau) | 24 | — |
| [FloorGenerator](src/ServerScriptService/MeridianEngine/FloorGenerator.luau) | 217 | Architecture, Passage |
| [DataService](src/ServerScriptService/MeridianEngine/DataService.luau) | 183 | — |
| [InventoryService](src/ServerScriptService/MeridianEngine/InventoryService.luau) | 41 | — |
| [HealthService](src/ServerScriptService/MeridianEngine/HealthService.luau) | 127 | Architecture |
| [MonsterService](src/ServerScriptService/MeridianEngine/MonsterService.luau) | 379 | Architecture, DataService, HealthService, Passage |
| [LootService](src/ServerScriptService/MeridianEngine/LootService.luau) | 59 | Architecture, DataService, HealthService, InventoryService, MonsterService, Storage |
| [AnomalyService](src/ServerScriptService/MeridianEngine/AnomalyService.luau) | 66 | Architecture, MonsterService |
| [ShopService](src/ServerScriptService/MeridianEngine/ShopService.luau) | 47 | Architecture, InventoryService |
| [ObjectiveService](src/ServerScriptService/MeridianEngine/ObjectiveService.luau) | 289 | Architecture, Storage, FuseBoard |
| [ElevatorService](src/ServerScriptService/MeridianEngine/ElevatorService.luau) | 338 | Architecture, DataService, DifficultyService, FloorGenerator, HealthService, InventoryService, LootService, MonsterService, ObjectiveService, AnomalyService, ShopService, Suite |
| [LobbyService](src/ServerScriptService/MeridianEngine/LobbyService.luau) | 213 | Architecture, DifficultyService, DataService |
| [ServerMain](src/ServerScriptService/MeridianEngine/ServerMain.server.luau) | 189 | Architecture, DataService, DifficultyService, LobbyService, ElevatorService |
| [Suite](src/ServerScriptService/MeridianEngine/Suite.luau) | 181 | Architecture, HealthService, Storage |
| [Storage](src/ServerScriptService/MeridianEngine/Storage.luau) | 203 | Architecture, InventoryService, MonsterService |
| [Passage](src/ServerScriptService/MeridianEngine/Passage.luau) | 122 | Architecture |
| [LobbySeating](src/ServerScriptService/MeridianEngine/LobbySeating.server.luau) | 21 | — |
| [FuseBoard](src/ServerScriptService/MeridianEngine/FuseBoard.luau) | 104 | Architecture |
