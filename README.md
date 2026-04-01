# cash_clone

Flutter nutrition tracker with local auth/state sync and LogMeal meal analysis through the Node backend.

## LogMeal setup

1. Copy `backend/.env.example` to `backend/.env`.
2. Set `LOGMEAL_COMPANY_TOKEN` for the recommended multi-user setup.
3. Or set `LOGMEAL_API_USER_TOKEN` as a quick-start fallback for a shared testing user.
4. Start the backend from `backend/` on Node 18+.
5. Run Flutter with `--dart-define=BACKEND_URL=http://localhost:4000` if you use a custom backend URL.

## What the integration does

- The Flutter app sends the selected image to the local backend, not directly to LogMeal.
- The backend keeps LogMeal tokens server-side and calls `POST /v2/image/segmentation/complete`.
- It then calls `POST /v2/nutrition/recipe/nutritionalInfo` and returns calories, protein, carbs, and fats to the app.
- The detected meal is added to the existing journal and remains part of the same app state sync flow.
