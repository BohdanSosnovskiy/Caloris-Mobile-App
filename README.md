# Умная тарелка / Smart Plate

Кроссплатформенное **offline-first** приложение (Flutter: Android + iOS + macOS) для ненапряжного планирования рациона, БЖУ, соли и сахара с **авторасчетом порций**, опциональной синхронизацией (Node.js + Express + MongoDB) и **MCP-сервером** для полного управления через локальную ИИ.

## Структура монорепозитория
- `mobile/` — Flutter-приложение (SQLite, Riverpod, локализация `RU` + `EN` через ARB).
- `shared/seed/` — мультиязычная стартовая база продуктов (`products.json`) и шаблонов категорий (`categories.json`).
- `backend/` — Node.js + Express + MongoDB API оффлайн-синхронизации (`/api/sync/push`, `/api/sync/pull`) и мост к локальной LLM.
- `mcp-server/` — MCP-сервер (`@modelcontextprotocol/sdk`), позволяющий локальной ИИ (LM Studio, Ollama/OpenWebUI, Claude Desktop, Cursor) управлять планом питания и сохранять новые блюда из текстового описания в локальную базу.

## 1. Запуск мобильного приложения (полностью оффлайн)
```bash
cd mobile
flutter pub get
flutter gen-l10n
flutter run
```

## 2. Запуск бэкенда синхронизации (опционально)
Через Docker Compose (поднимает MongoDB + API на порту `3000`):
```bash
docker compose up -d
```
Или локально при запущенной MongoDB:
```bash
cd backend
cp .env.example .env
npm install
npm run dev
```
В приложении на вкладке **«История и Sync»** укажите адрес вашего компьютера в локальной сети (например `http://192.168.1.10:3000`) и нажмите **«Синхронизировать сейчас»**.

## 3. Подключение локальной ИИ через MCP-сервер
Соберите MCP-сервер:
```bash
cd mcp-server
npm install
npm run build
```
Добавьте конфигурацию в ваш MCP-клиент (LM Studio / Claude Desktop / Cursor / OpenWebUI):
```json
{
  "mcpServers": {
    "smart-plate": {
      "command": "node",
      "args": ["/Users/user/Projects/Calories/mcp-server/dist/index.js"],
      "env": {
        "SMART_PLATE_API_URL": "http://127.0.0.1:3000",
        "SMART_PLATE_API_TOKEN": ""
      }
    }
  }
}
```
Доступные MCP-инструменты:
- `create_food_from_description` — оценить КБЖУ, соль и сахар блюда по описанию и **сохранить его в базу** (после синхронизации появляется в списке выбора на телефоне).
- `update_food_item` — уточнить КБЖУ, соль, сахар, порцию или название уже существующего блюда в базе.
- `search_or_list_foods` — поиск по базе продуктов.
- `get_day_plan` — чтение рациона и остатков КБЖУ/соли/сахара на дату.
- `plan_day_meals` — составление меню на день с автоматическим расчетом граммовок.
- `adjust_meal_entry` — коррекция съеденной порции и мгновенный пересчет остатка дня.
- `get_history_analytics` — аналитика за 7–60 дней.
- `update_user_profile` — обновление параметров и пересчет норм Миффлина–Сан Жеора.
