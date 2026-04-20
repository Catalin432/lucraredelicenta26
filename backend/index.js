import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import dotenv from 'dotenv';
import express from 'express';
import cors from 'cors';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import sqlite3 from 'sqlite3';
import { open } from 'sqlite';

const rootDir = process.cwd();
const dataDir = path.join(rootDir, 'data');
const dbPath = path.join(dataDir, 'app.db');

if (!fs.existsSync(dataDir)) {
  fs.mkdirSync(dataDir, { recursive: true });
}

dotenv.config();

const app = express();
app.use(cors());
app.use(express.json({ limit: '10mb' }));

const PORT = process.env.PORT ? Number(process.env.PORT) : 4000;
const JWT_SECRET = process.env.JWT_SECRET || 'dev_secret_change_me';
const LOGMEAL_API_BASE_URL =
  (process.env.LOGMEAL_API_BASE_URL || 'https://api.logmeal.com/v2').replace(/\/+$/, '');
const LOGMEAL_COMPANY_TOKEN = process.env.LOGMEAL_COMPANY_TOKEN?.trim() || '';
const LOGMEAL_API_USER_TOKEN = process.env.LOGMEAL_API_USER_TOKEN?.trim() || '';
const LOGMEAL_DEFAULT_LANGUAGE = process.env.LOGMEAL_DEFAULT_LANGUAGE || 'en';
const LOGMEAL_DEFAULT_COUNTRY = process.env.LOGMEAL_DEFAULT_COUNTRY || 'US';
const OPENAI_API_KEY = process.env.OPENAI_API_KEY?.trim() || '';
const OPENAI_VISION_MODEL = process.env.OPENAI_VISION_MODEL || 'gpt-4.1-mini';

const db = await open({
  filename: dbPath,
  driver: sqlite3.Database,
});

await db.exec(`
  PRAGMA foreign_keys = ON;
  CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    username TEXT UNIQUE,
    first_name TEXT,
    last_name TEXT,
    email TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    created_at TEXT NOT NULL
  );

  CREATE TABLE IF NOT EXISTS user_state (
    user_id INTEGER PRIMARY KEY,
    state_json TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
  );
`);

const userColumns = await db.all(`PRAGMA table_info(users)`);
const ensureUserColumn = async (columnName, definition) => {
  if (!userColumns.some((column) => column.name === columnName)) {
    await db.exec(`ALTER TABLE users ADD COLUMN ${columnName} ${definition}`);
  }
};

await ensureUserColumn('logmeal_user_id', 'TEXT');
await ensureUserColumn('logmeal_user_token', 'TEXT');
await ensureUserColumn('logmeal_created_at', 'TEXT');

const signToken = (userId) => jwt.sign({ userId }, JWT_SECRET, { expiresIn: '7d' });

const authMiddleware = async (req, res, next) => {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) {
    return res.status(401).json({ error: 'Missing token' });
  }
  try {
    const payload = jwt.verify(token, JWT_SECRET);
    req.userId = payload.userId;
    return next();
  } catch (err) {
    return res.status(401).json({ error: 'Invalid token' });
  }
};

const normalizeEmail = (value) => value.trim().toLowerCase();
const normalizeLogMealLabel = (value) =>
  String(value ?? '')
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_');

const firstNonEmptyString = (...values) => {
  for (const value of values) {
    if (typeof value === 'string' && value.trim()) {
      return value.trim();
    }
  }
  return null;
};

const firstDefinedValue = (...values) => {
  for (const value of values) {
    if (value !== undefined && value !== null) {
      return value;
    }
  }
  return null;
};

const toFiniteNumber = (value) => {
  if (typeof value === 'number' && Number.isFinite(value)) {
    return value;
  }
  if (typeof value === 'string') {
    const normalized = value.trim().replace(',', '.');
    if (!normalized) {
      return null;
    }
    const parsed = Number(normalized);
    if (Number.isFinite(parsed)) {
      return parsed;
    }
  }
  return null;
};

const firstNonEmptyIdentifier = (...values) => {
  for (const value of values) {
    if (typeof value === 'string' && value.trim()) {
      return value.trim();
    }
    if (typeof value === 'number' && Number.isFinite(value)) {
      return String(value);
    }
  }
  return null;
};

const walkJson = (node, visitor, pathTokens = []) => {
  visitor(node, pathTokens);
  if (Array.isArray(node)) {
    node.forEach((value, index) => walkJson(value, visitor, [...pathTokens, String(index)]));
    return;
  }
  if (!node || typeof node !== 'object') {
    return;
  }
  Object.entries(node).forEach(([key, value]) => {
    walkJson(value, visitor, [...pathTokens, key]);
  });
};

const parseJsonSafely = async (response) => {
  const text = await response.text();
  if (!text) {
    return null;
  }
  try {
    return JSON.parse(text);
  } catch (_) {
    return { message: text };
  }
};

const logMealErrorMessage = (payload, fallback) => {
  if (!payload) {
    return fallback;
  }
  if (typeof payload === 'string' && payload.trim()) {
    return payload.trim();
  }
  if (typeof payload.message === 'string' && payload.message.trim()) {
    return payload.message.trim();
  }
  if (typeof payload.error === 'string' && payload.error.trim()) {
    return payload.error.trim();
  }
  if (typeof payload.msg === 'string' && payload.msg.trim()) {
    return payload.msg.trim();
  }
  return fallback;
};

const logMealUrl = (endpoint) => `${LOGMEAL_API_BASE_URL}${endpoint.startsWith('/') ? endpoint : `/${endpoint}`}`;

const callLogMeal = async ({ endpoint, token, method = 'GET', json, formData }) => {
  const headers = {
    Authorization: `Bearer ${token}`,
  };

  const options = {
    method,
    headers,
  };

  if (json) {
    headers['Content-Type'] = 'application/json';
    options.body = JSON.stringify(json);
  } else if (formData) {
    options.body = formData;
  }

  const response = await fetch(logMealUrl(endpoint), options);
  const payload = await parseJsonSafely(response);

  if (!response.ok) {
    const fallback = `LogMeal request failed (${response.status}).`;
    throw new Error(logMealErrorMessage(payload, fallback));
  }

  return payload ?? {};
};

const callOpenAIResponses = async ({ imageBase64 }) => {
  if (!OPENAI_API_KEY) {
    return null;
  }

  const response = await fetch('https://api.openai.com/v1/responses', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${OPENAI_API_KEY}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      model: OPENAI_VISION_MODEL,
      input: [
        {
          role: 'user',
          content: [
            {
              type: 'input_text',
              text:
                'Analyze the plated meal in this photo. Estimate the main dish name, visible ingredients, total portion weight in grams, calories, protein, carbs, and fats for the visible serving only. Return only the requested structured data.',
            },
            {
              type: 'input_image',
              image_url: `data:image/jpeg;base64,${imageBase64}`,
              detail: 'high',
            },
          ],
        },
      ],
      text: {
        format: {
          type: 'json_schema',
          name: 'meal_analysis',
          strict: true,
          schema: {
            type: 'object',
            additionalProperties: false,
            properties: {
              dish_name: { type: 'string' },
              visible_ingredients: {
                type: 'array',
                items: { type: 'string' },
              },
              estimated_total_grams: { type: 'integer' },
              estimated_calories: { type: 'integer' },
              estimated_protein_g: { type: 'integer' },
              estimated_carbs_g: { type: 'integer' },
              estimated_fats_g: { type: 'integer' },
            },
            required: [
              'dish_name',
              'visible_ingredients',
              'estimated_total_grams',
              'estimated_calories',
              'estimated_protein_g',
              'estimated_carbs_g',
              'estimated_fats_g',
            ],
          },
        },
      },
    }),
  });

  const payload = await parseJsonSafely(response);
  if (!response.ok) {
    const fallback = `OpenAI request failed (${response.status}).`;
    throw new Error(logMealErrorMessage(payload, fallback));
  }

  return payload ?? {};
};

const extractOpenAIJson = (payload) => {
  const candidates = [];

  if (typeof payload?.output_text === 'string' && payload.output_text.trim()) {
    candidates.push(payload.output_text);
  }

  walkJson(payload, (value) => {
    if (typeof value === 'string' && value.trim().startsWith('{') && value.trim().endsWith('}')) {
      candidates.push(value.trim());
    }
  });

  for (const candidate of candidates) {
    try {
      return JSON.parse(candidate);
    } catch (_) {}
  }

  return null;
};

const analyzeMealWithOpenAI = async ({ imageBase64 }) => {
  const payload = await callOpenAIResponses({ imageBase64 });
  if (!payload) {
    return null;
  }

  const parsed = extractOpenAIJson(payload);
  if (!parsed || typeof parsed !== 'object') {
    throw new Error('OpenAI returned an invalid meal analysis payload.');
  }

  const title = firstNonEmptyString(parsed.dish_name, 'Detected meal') || 'Detected meal';
  const detectedItems = Array.isArray(parsed.visible_ingredients)
    ? parsed.visible_ingredients
        .map((item) => String(item).trim())
        .filter((item) => item && isFoodLikeName(item))
    : [];

  return {
    imageId: '',
    title,
    calories: Math.max(0, Math.round(toFiniteNumber(parsed.estimated_calories) ?? 0)),
    protein: Math.max(0, Math.round(toFiniteNumber(parsed.estimated_protein_g) ?? 0)),
    carbs: Math.max(0, Math.round(toFiniteNumber(parsed.estimated_carbs_g) ?? 0)),
    fats: Math.max(0, Math.round(toFiniteNumber(parsed.estimated_fats_g) ?? 0)),
    grams: Math.max(0, Math.round(toFiniteNumber(parsed.estimated_total_grams) ?? 0)),
    detectedItems,
    provider: 'openai',
  };
};

const buildLogMealUsername = (user) => {
  const base = firstNonEmptyString(user.username, user.email?.split('@')[0], `user_${user.id}`) || `user_${user.id}`;
  return `${base.replace(/[^a-zA-Z0-9._-]/g, '_')}_${user.id}`.slice(0, 50);
};

const buildLogMealUserPayloads = (user) => {
  const username = buildLogMealUsername(user);
  const email = normalizeEmail(user.email);
  const password = crypto.randomBytes(18).toString('base64url');

  return [
    {
      username,
      email,
      password,
      language: LOGMEAL_DEFAULT_LANGUAGE,
      country: LOGMEAL_DEFAULT_COUNTRY,
    },
    {
      username,
      email,
      password,
    },
  ];
};

const extractTokenFromPayload = (payload) => {
  let found = firstNonEmptyString(
    payload?.token,
    payload?.userToken,
    payload?.apiUserToken,
    payload?.accessToken,
  );

  if (found) {
    return found;
  }

  walkJson(payload, (value) => {
    if (found || !value || typeof value !== 'object') {
      return;
    }
    found = firstNonEmptyString(
      value.token,
      value.userToken,
      value.apiUserToken,
      value.accessToken,
    );
  });
  return found;
};

const extractUserIdFromPayload = (payload) => {
  let found = firstDefinedValue(
    payload?.userId,
    payload?.id,
    payload?.user_id,
  );

  if (found !== null) {
    return String(found);
  }

  walkJson(payload, (value) => {
    if (found !== null || !value || typeof value !== 'object') {
      return;
    }
    const candidate = firstDefinedValue(value.userId, value.id, value.user_id);
    if (candidate !== null) {
      found = String(candidate);
    }
  });
  return found === null ? null : String(found);
};

const updateLogMealProfile = async (token) => {
  try {
    await callLogMeal({
      endpoint: '/users/modifyUserProfileInfo',
      token,
      method: 'POST',
      json: {
        language: LOGMEAL_DEFAULT_LANGUAGE,
        country: LOGMEAL_DEFAULT_COUNTRY,
      },
    });
  } catch (error) {
    console.warn('LogMeal profile update skipped:', error.message);
  }
};

const createLogMealUserForUser = async (user) => {
  if (!LOGMEAL_COMPANY_TOKEN) {
    return null;
  }

  let lastError = null;
  for (const payload of buildLogMealUserPayloads(user)) {
    try {
      const response = await callLogMeal({
        endpoint: '/users/signUp',
        token: LOGMEAL_COMPANY_TOKEN,
        method: 'POST',
        json: payload,
      });
      const userToken = extractTokenFromPayload(response);
      if (!userToken) {
        throw new Error('LogMeal signUp response did not return an APIUser token.');
      }

      await updateLogMealProfile(userToken);

      return {
        logmealUserId: extractUserIdFromPayload(response),
        logmealUserToken: userToken,
        logmealCreatedAt: new Date().toISOString(),
      };
    } catch (error) {
      lastError = error;
    }
  }

  throw lastError || new Error('Failed to create the LogMeal APIUser.');
};

const resolveLogMealToken = async (user) => {
  if (user.logmeal_user_token) {
    return user.logmeal_user_token;
  }

  if (LOGMEAL_COMPANY_TOKEN) {
    try {
      const created = await createLogMealUserForUser(user);
      if (created?.logmealUserToken) {
        await db.run(
          `
            UPDATE users
            SET logmeal_user_id = ?, logmeal_user_token = ?, logmeal_created_at = ?
            WHERE id = ?
          `,
          [created.logmealUserId, created.logmealUserToken, created.logmealCreatedAt, user.id],
        );
        return created.logmealUserToken;
      }
    } catch (error) {
      if (!LOGMEAL_API_USER_TOKEN) {
        throw error;
      }
      console.warn('LogMeal APIUser creation failed, falling back to shared token:', error.message);
    }
  }

  if (LOGMEAL_API_USER_TOKEN) {
    return LOGMEAL_API_USER_TOKEN;
  }

  throw new Error(
    'LogMeal is not configured. Set LOGMEAL_COMPANY_TOKEN or LOGMEAL_API_USER_TOKEN in backend/.env.',
  );
};

const extractImageId = (payload) => {
  let imageId = firstNonEmptyIdentifier(
    payload?.imageId,
    payload?.image_id,
    payload?.id,
  );

  if (imageId) {
    return imageId;
  }

  walkJson(payload, (value) => {
    if (imageId || !value || typeof value !== 'object') {
      return;
    }
    imageId = firstNonEmptyIdentifier(value.imageId, value.image_id, value.id);
  });

  return imageId;
};

const looksLikeNutrientObject = (value) =>
  value &&
  typeof value === 'object' &&
  firstNonEmptyString(
    value.code,
    value.name,
    value.label,
    value.nutritional_indicator,
    value.nutritionalIndicator,
    value.nutrient,
  ) !== null &&
  toFiniteNumber(firstDefinedValue(
    value.value,
    value.amount,
    value.quantity,
    value.qty,
    value.total,
  )) !== null;

const isBetterPathForTotals = (pathTokens) => {
  const path = pathTokens.map((token) => normalizeLogMealLabel(token));
  if (path.some((token) => token.includes('per_item'))) {
    return false;
  }
  return path.some((token) =>
    ['nutritional_info', 'nutritionalinfo', 'nutrition', 'summary', 'total'].includes(token),
  );
};

const extractNutritionCollection = (payload) => {
  let directCollection = null;

  if (Array.isArray(payload?.nutritional_info)) {
    return payload.nutritional_info;
  }

  walkJson(payload, (value, pathTokens) => {
    if (directCollection || !Array.isArray(value) || value.length === 0) {
      return;
    }
    if (value.every((item) => looksLikeNutrientObject(item)) && isBetterPathForTotals(pathTokens)) {
      directCollection = value;
    }
  });

  return directCollection;
};

const nutrientValueFromCollection = (collection, matchers) => {
  if (!Array.isArray(collection)) {
    return null;
  }

  for (const item of collection) {
    const label = normalizeLogMealLabel(
      [
        item.code,
        item.name,
        item.label,
        item.nutritional_indicator,
        item.nutritionalIndicator,
        item.nutrient,
      ]
        .filter(Boolean)
        .join(' '),
    );

    if (!matchers.some((matcher) => label.includes(matcher))) {
      continue;
    }

    const value = toFiniteNumber(
      firstDefinedValue(item.value, item.amount, item.quantity, item.qty, item.total),
    );
    if (value !== null) {
      return Math.round(value);
    }
  }

  return null;
};

const sumNutrientValuesFromCollections = (payload, matchers) => {
  let total = 0;
  let found = false;

  walkJson(payload, (value) => {
    if (!Array.isArray(value) || value.length === 0) {
      return;
    }
    if (!value.every((item) => looksLikeNutrientObject(item))) {
      return;
    }

    for (const item of value) {
      const label = normalizeLogMealLabel(
        [
          item.code,
          item.name,
          item.label,
          item.nutritional_indicator,
          item.nutritionalIndicator,
          item.nutrient,
        ]
          .filter(Boolean)
          .join(' '),
      );

      if (!matchers.some((matcher) => label.includes(matcher))) {
        continue;
      }

      const numericValue = toFiniteNumber(
        firstDefinedValue(item.value, item.amount, item.quantity, item.qty, item.total),
      );
      if (numericValue === null) {
        continue;
      }

      total += numericValue;
      found = true;
    }
  });

  return found ? Math.round(total) : null;
};

const findDirectNumericValue = (payload, matchers) => {
  let found = null;

  walkJson(payload, (value, pathTokens) => {
    if (found !== null) {
      return;
    }
    const numericValue = toFiniteNumber(value);
    if (numericValue === null) {
      return;
    }
    const current = normalizeLogMealLabel(pathTokens[pathTokens.length - 1] || '');
    if (matchers.some((matcher) => current.includes(matcher))) {
      found = Math.round(numericValue);
    }
  });

  return found;
};

const extractMacros = (payload) => {
  const collection = extractNutritionCollection(payload);

  return {
    calories:
      nutrientValueFromCollection(collection, ['calor', 'kcal', 'enerc']) ??
      sumNutrientValuesFromCollections(payload, ['calor', 'kcal', 'enerc']) ??
      findDirectNumericValue(payload, ['calor', 'kcal', 'energy', 'enerc']) ??
      0,
    protein:
      nutrientValueFromCollection(collection, ['protein', 'procnt']) ??
      sumNutrientValuesFromCollections(payload, ['protein', 'procnt']) ??
      findDirectNumericValue(payload, ['protein', 'procnt']) ??
      0,
    carbs:
      nutrientValueFromCollection(collection, ['carb', 'carbo', 'chocdf']) ??
      sumNutrientValuesFromCollections(payload, ['carb', 'carbo', 'chocdf']) ??
      findDirectNumericValue(payload, ['carb', 'carbo', 'chocdf']) ??
      0,
    fats:
      nutrientValueFromCollection(collection, ['fat', 'lipid']) ??
      sumNutrientValuesFromCollections(payload, ['fat', 'lipid']) ??
      findDirectNumericValue(payload, ['fat', 'lipid']) ??
      0,
  };
};

const FOOD_STOPWORDS = [
  'protein',
  'proteins',
  'carb',
  'carbs',
  'carbohydrate',
  'carbohydrates',
  'fat',
  'fats',
  'lipid',
  'lipids',
  'energy',
  'calorie',
  'calories',
  'kcal',
  'fiber',
  'fibre',
  'sugar',
  'sugars',
  'added_sugars',
  'saturated_fats',
  'monounsaturated_fats',
  'polyunsaturated_fats',
  'trans_fat',
  'cholesterol',
  'calcium',
  'caffeine',
  'iron',
  'folic_acid',
  'folate',
  'food',
  'equivalent',
  'folate_equivalent_total',
  'glycemic_load',
  'potassium',
  'magnesium',
  'niacin',
  'phosphorus',
  'riboflavin',
  'thiamin',
  'vitamin_a',
  'vitamin_b12',
  'vitamin_b6',
  'vitamin_c',
  'vitamin_d',
  'vitamin_e',
  'vitamin_k',
  'zinc',
  'omega_3_ala',
  'omega_3_epa',
  'omega_3_dha',
  'sodium',
  'alcohol',
  'nutrition',
  'nutritional_info',
  'total',
  'grams',
  'gram',
  'milliliters',
  'milliliter',
  'ml',
  'tablespoons',
  'tablespoon',
  'tbsp',
  'portions',
  'portion',
  'slices',
  'slice',
];

const isFoodLikeName = (value) => {
  const normalized = normalizeLogMealLabel(value).replace(/^_+|_+$/g, '');
  if (!normalized) {
    return false;
  }
  if (FOOD_STOPWORDS.includes(normalized)) {
    return false;
  }
  const parts = normalized.split('_').filter(Boolean);
  if (parts.length === 0) {
    return false;
  }
  if (parts.every((part) => FOOD_STOPWORDS.includes(part))) {
    return false;
  }
  return true;
};

const foodNameScore = (value) => {
  const normalized = normalizeLogMealLabel(value).replace(/^_+|_+$/g, '');
  const parts = normalized.split('_').filter(Boolean);
  let score = 0;
  if (parts.length >= 2) {
    score += 4;
  }
  if (value.length >= 8) {
    score += 2;
  }
  if (
    ['dish', 'meal', 'burger', 'pizza', 'pasta', 'salad', 'sandwich', 'soup'].some((token) =>
      normalized.includes(token),
    )
  ) {
    score += 3;
  }
  if (
    ['meat', 'egg', 'dairy_products', 'noodles_pasta'].includes(normalized)
  ) {
    score -= 2;
  }
  return score;
};

const NUTRITION_FALLBACK_PROFILES = [
  {
    title: 'spaghetti carbonara',
    matchers: ['spaghetti carbonara', 'carbonara'],
    per100: { calories: 210, protein: 8, carbs: 20, fats: 11 },
  },
  {
    title: 'burger',
    matchers: ['cheeseburger', 'burger', 'hamburger'],
    per100: { calories: 250, protein: 13, carbs: 20, fats: 13 },
  },
  {
    title: 'pizza',
    matchers: ['pizza'],
    per100: { calories: 266, protein: 11, carbs: 33, fats: 10 },
  },
  {
    title: 'pasta',
    matchers: ['noodles/pasta', 'pasta', 'spaghetti'],
    per100: { calories: 160, protein: 6, carbs: 30, fats: 2 },
  },
];

const estimateFallbackMacros = ({ title, detectedItems, grams, calories }) => {
  const haystack = [title, ...(detectedItems || [])]
    .filter(Boolean)
    .map((value) => normalizeLogMealLabel(value))
    .join(' ');

  const profile = NUTRITION_FALLBACK_PROFILES.find((item) =>
    item.matchers.some((matcher) => haystack.includes(normalizeLogMealLabel(matcher))),
  );
  if (!profile) {
    return null;
  }

  const effectiveGrams = grams && grams > 0 ? grams : 100;
  const scale = effectiveGrams / 100;
  let protein = profile.per100.protein * scale;
  let carbs = profile.per100.carbs * scale;
  let fats = profile.per100.fats * scale;
  const estimatedCalories = profile.per100.calories * scale;

  if (calories && calories > 0 && estimatedCalories > 0) {
    const correction = calories / estimatedCalories;
    protein *= correction;
    carbs *= correction;
    fats *= correction;
  }

  return {
    title: profile.title,
    protein: Math.max(0, Math.round(protein)),
    carbs: Math.max(0, Math.round(carbs)),
    fats: Math.max(0, Math.round(fats)),
  };
};

const extractFoodNames = (payload) => {
  const names = new Set();

  const pushName = (value) => {
    if (typeof value !== 'string') {
      return;
    }
    const normalized = value.trim();
    if (!normalized) {
      return;
    }
    if (normalized.length < 2 || normalized.length > 80) {
      return;
    }
    if (!isFoodLikeName(normalized)) {
      return;
    }
    names.add(normalized);
  };

  if (Array.isArray(payload?.foodNames)) {
    payload.foodNames.forEach(pushName);
  }

  walkJson(payload, (value, pathTokens) => {
    const lastToken = normalizeLogMealLabel(pathTokens[pathTokens.length - 1] || '');

    if (typeof value === 'string') {
      if (
        ['foodname', 'food_name', 'dishname', 'dish_name', 'name', 'label'].includes(lastToken)
      ) {
        pushName(value);
      }
      return;
    }

    if (!value || typeof value !== 'object') {
      return;
    }

    pushName(value.foodName);
    pushName(value.food_name);
    pushName(value.dishName);
    pushName(value.name);
    pushName(value.label);
  });

  return [...names].sort((left, right) => foodNameScore(right) - foodNameScore(left));
};

const buildMealTitle = (...payloads) => {
  const names = payloads.flatMap((payload) => extractFoodNames(payload));
  if (names.length === 0) {
    return 'Detected meal';
  }
  return names.slice(0, 2).join(', ');
};

const extractServingGrams = (...payloads) => {
  const ignoreTokens = ['protein', 'carb', 'fat', 'lipid', 'kcal', 'calor', 'energy'];
  const candidateTokens = ['gram', 'grams', 'gr', 'weight', 'portion', 'serving', 'quantity'];

  for (const payload of payloads) {
    let found = null;

    walkJson(payload, (value, pathTokens) => {
      if (found !== null || typeof value !== 'number' || value <= 0) {
        return;
      }

      const normalizedPath = pathTokens.map((token) => normalizeLogMealLabel(token));
      const joined = normalizedPath.join('_');

      if (ignoreTokens.some((token) => joined.includes(token))) {
        return;
      }

      if (!candidateTokens.some((token) => joined.includes(token))) {
        return;
      }

      found = Math.round(value);
    });

    if (found !== null) {
      return found;
    }
  }

  return null;
};

const sumIngredientWeights = (payload) => {
  let total = 0;

  walkJson(payload, (value, pathTokens) => {
    if (!value || typeof value !== 'object') {
      return;
    }

    const current = normalizeLogMealLabel(pathTokens[pathTokens.length - 1] || '');
    if (!['weight', 'grams', 'quantity', 'qty', 'amount'].includes(current)) {
      return;
    }

    const numericValue = toFiniteNumber(
      firstDefinedValue(value, value?.value, value?.amount, value?.quantity, value?.qty),
    );
    if (numericValue === null || numericValue <= 0) {
      return;
    }

    total += numericValue;
  });

  return total > 0 ? Math.round(total) : null;
};

const extractRecipeIngredientsForCompute = (payload) => {
  const ingredients = [];
  const seen = new Set();

  walkJson(payload, (value) => {
    if (!value || typeof value !== 'object' || Array.isArray(value)) {
      return;
    }

    const ingredientName = firstNonEmptyString(
      value.ingredientName,
      value.ingredient_name,
      value.foodName,
      value.food_name,
      value.name,
      value.label,
    );
    const ingredientId = toFiniteNumber(
      firstDefinedValue(value.ingredientId, value.ingredient_id),
    );
    const ingredientAmount = toFiniteNumber(
      firstDefinedValue(
        value.weight,
        value.grams,
        value.amount,
        value.quantity,
        value.qty,
        value.value,
      ),
    );

    if ((ingredientName == null || !isFoodLikeName(ingredientName)) && ingredientId === null) {
      return;
    }
    if (ingredientAmount === null || ingredientAmount <= 0) {
      return;
    }

    const item = ingredientId !== null
      ? {
          ingredientId: Math.round(ingredientId),
          ingredientAmount: Math.round(ingredientAmount),
        }
      : {
          ingredientName,
          ingredientAmount: Math.round(ingredientAmount),
        };

    const key = JSON.stringify(item);
    if (seen.has(key)) {
      return;
    }
    seen.add(key);
    ingredients.push(item);
  });

  return ingredients;
};

const computeRecipeNutrients = async ({ imageId, ingredientsPayload, token }) => {
  const ingredients = extractRecipeIngredientsForCompute(ingredientsPayload);
  if (ingredients.length === 0) {
    return null;
  }

  try {
    return await callLogMeal({
      endpoint: '/nutrition/recipe/compute_nutrients',
      token,
      method: 'POST',
      json: {
        imageId,
        ingredients,
      },
    });
  } catch (_) {
    try {
      return await callLogMeal({
        endpoint: '/nutrition/recipe/compute_nutrients',
        token,
        method: 'POST',
        json: {
          image_id: imageId,
          ingredients,
        },
      });
    } catch (_) {
      return null;
    }
  }
};

const extractConfirmedDishes = (payload) => {
  const bestByPosition = new Map();

  const visit = (node, inheritedPosition = null) => {
    if (Array.isArray(node)) {
      node.forEach((item) => visit(item, inheritedPosition));
      return;
    }

    if (!node || typeof node !== 'object') {
      return;
    }

    const positionValue = toFiniteNumber(
      firstDefinedValue(
        node.food_item_position,
        node.foodItemPosition,
        node.segment_position,
        node.segmentPosition,
        node.position,
      ),
    );
    const position = positionValue === null ? inheritedPosition : Math.round(positionValue);

    const directClassId = toFiniteNumber(
      firstDefinedValue(node.class_id, node.classId, node.dish_id, node.dishId),
    );
    const fallbackId = toFiniteNumber(node.id);
    const confidence = toFiniteNumber(
      firstDefinedValue(node.prob, node.probability, node.confidence, node.score),
    ) ?? 0;

    const classId =
      directClassId ??
      (
        position !== null &&
        fallbackId !== null &&
        firstNonEmptyString(node.name, node.label, node.foodName, node.food_name, node.dishName)
          ? fallbackId
          : null
      );

    if (position !== null && classId !== null) {
      const existing = bestByPosition.get(position);
      if (!existing || confidence > existing.confidence) {
        bestByPosition.set(position, {
          food_item_position: position,
          classId: Math.round(classId),
          confidence,
        });
      }
    }

    Object.values(node).forEach((value) => visit(value, position));
  };

  visit(payload);

  return [...bestByPosition.values()].sort(
    (left, right) => left.food_item_position - right.food_item_position,
  );
};

const confirmDishes = async ({ imageId, segmentationPayload, token }) => {
  const dishes = extractConfirmedDishes(segmentationPayload);
  if (dishes.length === 0) {
    return null;
  }

  const payload = {
    imageId,
    confirmedClass: dishes.map((item) => item.classId),
    source: dishes.map(() => 'logmeal'),
    food_item_position: dishes.map((item) => item.food_item_position),
  };

  try {
    return await callLogMeal({
      endpoint: '/image/confirm/dish',
      token,
      method: 'POST',
      json: payload,
    });
  } catch (_) {
    try {
      return await callLogMeal({
        endpoint: '/image/confirm/dish',
        token,
        method: 'POST',
        json: {
          image_id: imageId,
          confirmedClass: payload.confirmedClass,
          source: payload.source,
          food_item_position: payload.food_item_position,
        },
      });
    } catch (_) {
      return null;
    }
  }
};

app.get('/health', (req, res) => {
  res.json({ ok: true });
});

app.post('/auth/register', async (req, res) => {
  const {
    username,
    firstName,
    lastName,
    email,
    password,
  } = req.body || {};

  if (!email || !password) {
    return res.status(400).json({ error: 'Email and password are required.' });
  }

  const normalizedEmail = normalizeEmail(email);
  const existing = await db.get(
    'SELECT id FROM users WHERE email = ? OR username = ?',
    [normalizedEmail, username || null],
  );
  if (existing) {
    return res.status(409).json({ error: 'User already exists.' });
  }

  const passwordHash = await bcrypt.hash(password, 10);
  const createdAt = new Date().toISOString();

  const result = await db.run(
    `
      INSERT INTO users (username, first_name, last_name, email, password_hash, created_at)
      VALUES (?, ?, ?, ?, ?, ?)
    `,
    [username || null, firstName || null, lastName || null, normalizedEmail, passwordHash, createdAt],
  );

  const token = signToken(result.lastID);
  res.status(201).json({ token });
});

app.post('/auth/login', async (req, res) => {
  const { email, password } = req.body || {};
  if (!email || !password) {
    return res.status(400).json({ error: 'Email and password are required.' });
  }

  const normalizedEmail = normalizeEmail(email);
  const user = await db.get('SELECT * FROM users WHERE email = ?', [normalizedEmail]);
  if (!user) {
    return res.status(401).json({ error: 'Invalid credentials.' });
  }

  const ok = await bcrypt.compare(password, user.password_hash);
  if (!ok) {
    return res.status(401).json({ error: 'Invalid credentials.' });
  }

  const token = signToken(user.id);
  res.json({ token });
});

app.get('/me', authMiddleware, async (req, res) => {
  const user = await db.get(
    'SELECT id, username, first_name, last_name, email, created_at FROM users WHERE id = ?',
    [req.userId],
  );
  if (!user) {
    return res.status(404).json({ error: 'User not found.' });
  }
  res.json({ user });
});

app.delete('/me', authMiddleware, async (req, res) => {
  const result = await db.run('DELETE FROM users WHERE id = ?', [req.userId]);
  if (!result.changes) {
    return res.status(404).json({ error: 'User not found.' });
  }
  res.json({ ok: true });
});

app.get('/state', authMiddleware, async (req, res) => {
  const row = await db.get('SELECT state_json, updated_at FROM user_state WHERE user_id = ?', [req.userId]);
  if (!row) {
    return res.json({ state: null });
  }
  res.json({
    state: JSON.parse(row.state_json),
    updatedAt: row.updated_at,
  });
});

app.put('/state', authMiddleware, async (req, res) => {
  const state = req.body?.state ?? req.body;
  if (!state) {
    return res.status(400).json({ error: 'State payload missing.' });
  }

  const payload = JSON.stringify(state);
  const updatedAt = new Date().toISOString();

  await db.run(
    `
      INSERT INTO user_state (user_id, state_json, updated_at)
      VALUES (?, ?, ?)
      ON CONFLICT(user_id) DO UPDATE SET
        state_json = excluded.state_json,
        updated_at = excluded.updated_at
    `,
    [req.userId, payload, updatedAt],
  );

  res.json({ ok: true, updatedAt });
});

app.post('/logmeal/analyze-meal', authMiddleware, async (req, res) => {
  const imageBase64 = req.body?.imageBase64;
  const fileName = firstNonEmptyString(req.body?.fileName, 'meal.jpg');

  if (!imageBase64 || typeof imageBase64 !== 'string') {
    return res.status(400).json({ error: 'Image payload missing.' });
  }

  if (OPENAI_API_KEY) {
    try {
      const openaiMeal = await analyzeMealWithOpenAI({ imageBase64 });
      if (openaiMeal) {
        console.log('[openai] analyze result', openaiMeal);
        return res.json({ meal: openaiMeal });
      }
    } catch (error) {
      console.warn('[openai] analyze fallback to LogMeal:', error.message);
    }
  }

  const user = await db.get('SELECT * FROM users WHERE id = ?', [req.userId]);
  if (!user) {
    return res.status(404).json({ error: 'User not found.' });
  }

  try {
    const logMealToken = await resolveLogMealToken(user);
    const imageBuffer = Buffer.from(imageBase64, 'base64');

    if (imageBuffer.length === 0) {
      return res.status(400).json({ error: 'Invalid image payload.' });
    }

    const createImageFormData = () => {
      const formData = new FormData();
      formData.append('image', new Blob([imageBuffer]), fileName);
      return formData;
    };

    let segmentationPayload;
    try {
      segmentationPayload = await callLogMeal({
        endpoint: '/image/segmentation/complete/quantity',
        token: logMealToken,
        method: 'POST',
        formData: createImageFormData(),
      });
    } catch (_) {
      segmentationPayload = await callLogMeal({
        endpoint: '/image/segmentation/complete',
        token: logMealToken,
        method: 'POST',
        formData: createImageFormData(),
      });
    }

    const imageId = extractImageId(segmentationPayload);
    if (!imageId) {
      throw new Error('LogMeal did not return an imageId.');
    }

    const confirmPayload = await confirmDishes({
      imageId,
      segmentationPayload,
      token: logMealToken,
    });

    let nutritionPayload;
    try {
      nutritionPayload = await callLogMeal({
        endpoint: '/nutrition/recipe/nutritionalInfo',
        token: logMealToken,
        method: 'POST',
        json: { imageId },
      });
    } catch (_) {
      nutritionPayload = await callLogMeal({
        endpoint: '/nutrition/recipe/nutritionalInfo',
        token: logMealToken,
        method: 'POST',
        json: { image_id: imageId },
      });
    }

    let ingredientsPayload = null;
    try {
      ingredientsPayload = await callLogMeal({
        endpoint: '/nutrition/recipe/ingredients',
        token: logMealToken,
        method: 'POST',
        json: { imageId },
      });
    } catch (_) {
      try {
        ingredientsPayload = await callLogMeal({
          endpoint: '/nutrition/recipe/ingredients',
          token: logMealToken,
          method: 'POST',
          json: { image_id: imageId },
        });
      } catch (_) {}
    }

    let intakePayload = null;
    try {
      intakePayload = await callLogMeal({
        endpoint: `/intake/${encodeURIComponent(imageId)}`,
        token: logMealToken,
      });
    } catch (_) {}

    let macros = extractMacros(nutritionPayload);
    let computedNutrientsPayload = null;
    if (macros.protein === 0 && macros.carbs === 0 && macros.fats === 0 && ingredientsPayload) {
      computedNutrientsPayload = await computeRecipeNutrients({
        imageId,
        ingredientsPayload,
        token: logMealToken,
      });
      if (computedNutrientsPayload) {
        const computedMacros = extractMacros(computedNutrientsPayload);
        macros = {
          calories: computedMacros.calories > 0 ? computedMacros.calories : macros.calories,
          protein: computedMacros.protein,
          carbs: computedMacros.carbs,
          fats: computedMacros.fats,
        };
      }
    }

    const detectedItems = extractFoodNames(intakePayload).length > 0
      ? extractFoodNames(intakePayload)
      : extractFoodNames(segmentationPayload).length > 0
        ? extractFoodNames(segmentationPayload)
        : extractFoodNames(nutritionPayload).length > 0
          ? extractFoodNames(nutritionPayload)
          : extractFoodNames(ingredientsPayload);
    const grams =
      extractServingGrams(intakePayload, ingredientsPayload, nutritionPayload, segmentationPayload) ??
      sumIngredientWeights(ingredientsPayload);
    let title = buildMealTitle(
      intakePayload,
      nutritionPayload,
      segmentationPayload,
      ingredientsPayload,
    );
    if (macros.protein === 0 && macros.carbs === 0 && macros.fats === 0) {
      const fallbackMacros = estimateFallbackMacros({
        title,
        detectedItems,
        grams,
        calories: macros.calories,
      });
      if (fallbackMacros) {
        title = fallbackMacros.title;
        macros = {
          calories: macros.calories,
          protein: fallbackMacros.protein,
          carbs: fallbackMacros.carbs,
          fats: fallbackMacros.fats,
        };
      }
    }

    console.log('[logmeal] analyze result', {
      imageId,
      title,
      calories: macros.calories,
      protein: macros.protein,
      carbs: macros.carbs,
      fats: macros.fats,
      grams,
      detectedItems,
      confirmedCount: Array.isArray(confirmPayload?.confirmedClass)
        ? confirmPayload.confirmedClass.length
        : extractConfirmedDishes(segmentationPayload).length,
      usedComputedNutrients: computedNutrientsPayload != null,
      segmentationKeys: segmentationPayload && typeof segmentationPayload === 'object'
        ? Object.keys(segmentationPayload).slice(0, 12)
        : [],
      nutritionKeys: nutritionPayload && typeof nutritionPayload === 'object'
        ? Object.keys(nutritionPayload).slice(0, 12)
        : [],
      computedNutrientsKeys: computedNutrientsPayload && typeof computedNutrientsPayload === 'object'
        ? Object.keys(computedNutrientsPayload).slice(0, 12)
        : [],
      ingredientsKeys: ingredientsPayload && typeof ingredientsPayload === 'object'
        ? Object.keys(ingredientsPayload).slice(0, 12)
        : [],
      intakeKeys: intakePayload && typeof intakePayload === 'object'
        ? Object.keys(intakePayload).slice(0, 12)
        : [],
    });

    if (
      macros.calories === 0 &&
      macros.protein === 0 &&
      macros.carbs === 0 &&
      macros.fats === 0
    ) {
      console.log(
        '[logmeal] nutrition payload raw',
        JSON.stringify(nutritionPayload ?? {}, null, 2).slice(0, 4000),
      );
    }

    res.json({
      meal: {
        imageId,
        title,
        calories: macros.calories,
        protein: macros.protein,
        carbs: macros.carbs,
        fats: macros.fats,
        grams,
        detectedItems,
      },
    });
  } catch (error) {
    res.status(502).json({
      error: error instanceof Error ? error.message : 'Failed to analyze meal with LogMeal.',
    });
  }
});

app.listen(PORT, () => {
  console.log(`Backend running on http://localhost:${PORT}`);
});
