import { Router, Request, Response } from 'express';
import { v4 as uuidv4 } from 'uuid';
import {
  DayPlanModel,
  FoodItemModel,
  MealEntryModel,
  UserProfileModel,
} from '../models/schemas.js';
import {
  calculateMifflinTargets,
  DayPlanDoc,
  FoodDoc,
  MealEntryDoc,
  solveDayPortions,
  summarizeDay,
} from '../services/portionSolver.js';

export const mcpAndAiRouter = Router();

const USER_ID = 'default_user';

async function getOrCreateProfile() {
  let profile = await UserProfileModel.findOne({
    user_id: USER_ID,
    is_deleted: 0,
  }).lean<any>();

  if (!profile) {
    const now = Date.now();
    const calc = calculateMifflinTargets({
      sex: 'male',
      age: 30,
      height_cm: 178,
      weight_kg: 78,
      activity_level: 1.375,
      goal_type: 'maintain',
    });
    profile = await UserProfileModel.create({
      id: 'default_profile',
      user_id: USER_ID,
      locale: 'ru',
      sex: 'male',
      age: 30,
      height_cm: 178,
      weight_kg: 78,
      activity_level: 1.375,
      goal_type: 'maintain',
      target_kcal: calc.target_kcal,
      target_protein: calc.target_protein,
      target_fat: calc.target_fat,
      target_carbs: calc.target_carbs,
      sugar_limit_g: calc.sugar_limit_g,
      salt_limit_g: calc.salt_limit_g,
      onboarding_completed: 1,
      updated_at: now,
      server_updated_at: now,
      is_deleted: 0,
      device_id: 'server',
    });
  }
  return profile;
}

async function getOrCreateDayPlan(date: string) {
  let plan = await DayPlanModel.findOne({
    user_id: USER_ID,
    date,
    is_deleted: 0,
  }).lean<any>();

  if (!plan) {
    const profile = await getOrCreateProfile();
    const now = Date.now();
    const created = await DayPlanModel.create({
      id: uuidv4(),
      user_id: USER_ID,
      date,
      target_kcal: profile.target_kcal,
      target_protein: profile.target_protein,
      target_fat: profile.target_fat,
      target_carbs: profile.target_carbs,
      target_sugar_g: profile.sugar_limit_g,
      target_salt_g: profile.salt_limit_g,
      salting_level: profile.default_salting_level || 'light',
      extra_salt_pinches: 0,
      updated_at: now,
      server_updated_at: now,
      is_deleted: 0,
      device_id: 'mcp-ai',
    });
    plan = created.toObject();
  }
  return plan as DayPlanDoc;
}

async function recalculateAndPersistDay(dayPlan: DayPlanDoc) {
  const profile = await getOrCreateProfile();
  let mealRatios = { breakfast: 0.25, lunch: 0.4, dinner: 0.3, snacks: 0.05 };
  try {
    if (profile.meal_ratios_json) {
      mealRatios = JSON.parse(profile.meal_ratios_json);
    }
  } catch {}

  const foodsList = await FoodItemModel.find({ user_id: USER_ID }).lean<FoodDoc[]>();
  const foodsById = new Map<string, FoodDoc>(foodsList.map((f) => [f.id, f]));

  const rawEntries = await MealEntryModel.find({
    user_id: USER_ID,
    day_plan_id: dayPlan.id,
    is_deleted: 0,
  })
    .sort({ sort_order: 1, updated_at: 1 })
    .lean<MealEntryDoc[]>();

  const solved = solveDayPortions(dayPlan, rawEntries, foodsById, mealRatios);
  const now = Date.now();
  for (const e of solved) {
    await MealEntryModel.updateOne(
      { user_id: USER_ID, id: e.id },
      {
        $set: {
          calculated_grams: e.calculated_grams,
          updated_at: now,
          server_updated_at: now,
        },
      },
    );
  }

  const summary = summarizeDay(dayPlan, solved, foodsById);
  const detailedEntries = solved.map((e) => {
    const f = foodsById.get(e.food_item_id);
    return {
      ...e,
      food_name: f?.name ?? e.food_item_id,
      effective_grams: e.mode === 'auto' ? e.calculated_grams : e.manual_grams,
    };
  });

  return { dayPlan, entries: detailedEntries, summary };
}

/**
 * POST /api/ai/estimate-food
 * Calls local Ollama / LM Studio OpenAI-compatible API to estimate per-100g КБЖУ, salt & sugar.
 */
mcpAndAiRouter.post('/ai/estimate-food', async (req: Request, res: Response) => {
  try {
    const { description = '', locale = 'ru' } = req.body ?? {};
    if (!description.trim()) {
      res.status(400).json({ error: 'description is required' });
      return;
    }

    const llmUrl =
      process.env.LOCAL_LLM_URL || 'http://127.0.0.1:11434/v1/chat/completions';
    const llmModel = process.env.LOCAL_LLM_MODEL || 'qwen2.5:7b';

    const systemPrompt =
      'You are a nutrition database assistant. Return ONLY valid JSON (no markdown fences) with realistic cooked per-100g values: ' +
      '{"name": string, "category": "garnish"|"porridge"|"meat"|"eggs"|"soup"|"mixed_main"|"addon"|"bakery"|"salad"|"drink", ' +
      '"role": "carb"|"protein"|"soup"|"mixed"|"addon"|"salad"|"drink", ' +
      '"per100g": {"kcal": number, "protein": number, "fat": number, "carbs": number, "sugar": number, "salt": number}, ' +
      '"defaultPortionG": number}';

    const llmRes = await fetch(llmUrl, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: llmModel,
        temperature: 0.2,
        messages: [
          { role: 'system', content: systemPrompt },
          {
            role: 'user',
            content: `Dish description (${locale}): ${description}`,
          },
        ],
      }),
    });

    if (!llmRes.ok) {
      throw new Error(`Local LLM responded with ${llmRes.status}`);
    }

    const payload: any = await llmRes.json();
    const text: string = payload?.choices?.[0]?.message?.content ?? '{}';
    const jsonMatch = text.match(/\{[\s\S]*\}/);
    const parsed = JSON.parse(jsonMatch ? jsonMatch[0] : text);
    res.json(parsed);
  } catch (err: any) {
    res.status(502).json({
      error: `Local LLM unavailable (${err?.message ?? 'unknown'}). Ensure Ollama or LM Studio is running.`,
    });
  }
});

// --- MCP Bridge Endpoints ---

mcpAndAiRouter.get('/mcp/foods', async (req: Request, res: Response) => {
  const q = String(req.query.q || '').toLowerCase();
  const category = String(req.query.category || '');
  const filter: any = { user_id: USER_ID, is_deleted: 0 };
  if (category) filter.category_code = category;

  let foods = await FoodItemModel.find(filter).sort({ usage_count: -1, name: 1 }).lean();
  if (q) {
    foods = foods.filter(
      (f: any) =>
        String(f.name || '').toLowerCase().includes(q) ||
        String(f.names_i18n_json || '').toLowerCase().includes(q),
    );
  }
  res.json({ foods });
});

/**
 * POST /api/mcp/foods
 * Saves an AI-estimated dish from natural language description into the persistent database
 * so it syncs down to the mobile SQLite DB for future selection!
 */
mcpAndAiRouter.post('/mcp/foods', async (req: Request, res: Response) => {
  try {
    const body = req.body ?? {};
    const now = Date.now();
    const id = body.id || `ai_${uuidv4()}`;
    const namesMap = body.namesI18n ?? {
      ru: body.name,
      en: body.nameEn || body.name,
    };

    const doc = {
      id,
      user_id: USER_ID,
      name: body.name,
      names_i18n_json: JSON.stringify(namesMap),
      category_code: body.category || 'mixed_main',
      role: body.role || 'mixed',
      kcal_100g: Number(body.per100g?.kcal ?? body.kcal_100g ?? 150),
      protein_100g: Number(body.per100g?.protein ?? body.protein_100g ?? 8),
      fat_100g: Number(body.per100g?.fat ?? body.fat_100g ?? 6),
      carbs_100g: Number(body.per100g?.carbs ?? body.carbs_100g ?? 15),
      sugar_100g: Number(body.per100g?.sugar ?? body.sugar_100g ?? 1.0),
      salt_100g: Number(body.per100g?.salt ?? body.salt_100g ?? 0.6),
      unit_label: body.unitLabel || 'порция',
      unit_labels_i18n_json: JSON.stringify(
        body.unitLabelsI18n || { ru: 'порция', en: 'serving' },
      ),
      unit_grams: Number(body.unitGrams ?? 220),
      min_portion_g: Number(body.boundsGrams?.[0] ?? 80),
      max_portion_g: Number(body.boundsGrams?.[1] ?? 400),
      is_composite: 0,
      is_anchor_default: body.isAnchorDefault ? 1 : 0,
      supports_sugar_tsp: body.supportsSugarTsp ? 1 : 0,
      source: body.source || 'ai',
      ai_description: body.description || null,
      usage_count: 1,
      updated_at: now,
      server_updated_at: now,
      is_deleted: 0,
      device_id: 'mcp-ai',
    };

    await FoodItemModel.findOneAndUpdate(
      { user_id: USER_ID, id },
      { $set: doc },
      { upsert: true, new: true },
    );

    let dayResult = null;
    if (body.addToDate && body.addToSlot) {
      const plan = await getOrCreateDayPlan(body.addToDate);
      await MealEntryModel.create({
        id: uuidv4(),
        user_id: USER_ID,
        day_plan_id: plan.id,
        meal_slot: body.addToSlot,
        food_item_id: id,
        mode: doc.is_anchor_default ? 'anchor' : 'auto',
        calculated_grams: doc.unit_grams,
        manual_grams: doc.unit_grams,
        added_sugar_tsp: 0,
        sugar_tsp_heaped: 0,
        added_salt_pinches: 0,
        is_eaten: 0,
        sort_order: 99,
        updated_at: now,
        server_updated_at: now,
        is_deleted: 0,
        device_id: 'mcp-ai',
      });
      dayResult = await recalculateAndPersistDay(plan);
    }

    res.json({ ok: true, food: doc, dayResult });
  } catch (err: any) {
    res.status(500).json({ error: err?.message ?? 'Failed to save food' });
  }
});

/**
 * PATCH /api/mcp/foods/:id
 * Updates an existing food item's nutrition, name, portion, or bounds and marks it for sync.
 */
mcpAndAiRouter.patch('/mcp/foods/:id', async (req: Request, res: Response) => {
  try {
    const foodId = String(req.params.id);
    const existing = await FoodItemModel.findOne({
      user_id: USER_ID,
      id: foodId,
    }).lean<any>();
    if (!existing) {
      res.status(404).json({ error: `Food item ${foodId} not found` });
      return;
    }

    const body = req.body ?? {};
    const now = Date.now();
    let namesMap: Record<string, string> = {};
    try {
      namesMap = JSON.parse(existing.names_i18n_json || '{}');
    } catch {}
    if (body.name) namesMap.ru = body.name;
    if (body.nameEn) namesMap.en = body.nameEn;

    const patch: any = {
      updated_at: now,
      server_updated_at: now,
      device_id: 'mcp-ai',
    };
    if (body.name) patch.name = body.name;
    if (body.name || body.nameEn) {
      patch.names_i18n_json = JSON.stringify(namesMap);
    }
    if (body.category) patch.category_code = body.category;
    if (body.role) patch.role = body.role;
    if (body.per100g) {
      if (typeof body.per100g.kcal === 'number') patch.kcal_100g = body.per100g.kcal;
      if (typeof body.per100g.protein === 'number') patch.protein_100g = body.per100g.protein;
      if (typeof body.per100g.fat === 'number') patch.fat_100g = body.per100g.fat;
      if (typeof body.per100g.carbs === 'number') patch.carbs_100g = body.per100g.carbs;
      if (typeof body.per100g.sugar === 'number') patch.sugar_100g = body.per100g.sugar;
      if (typeof body.per100g.salt === 'number') patch.salt_100g = body.per100g.salt;
    }
    if (typeof body.unitGrams === 'number') patch.unit_grams = body.unitGrams;
    if (Array.isArray(body.boundsGrams) && body.boundsGrams.length === 2) {
      patch.min_portion_g = Number(body.boundsGrams[0]);
      patch.max_portion_g = Number(body.boundsGrams[1]);
    }
    if (typeof body.isDeleted === 'boolean') {
      patch.is_deleted = body.isDeleted ? 1 : 0;
    }

    const updated = await FoodItemModel.findOneAndUpdate(
      { user_id: USER_ID, id: foodId },
      { $set: patch },
      { new: true },
    ).lean();

    res.json({ ok: true, food: updated });
  } catch (err: any) {
    res.status(500).json({ error: err?.message ?? 'Failed to update food' });
  }
});

mcpAndAiRouter.get('/mcp/day/:date', async (req: Request, res: Response) => {
  try {
    const plan = await getOrCreateDayPlan(String(req.params.date));
    const data = await recalculateAndPersistDay(plan);
    res.json(data);
  } catch (err: any) {
    res.status(500).json({ error: err?.message ?? 'Failed to load day' });
  }
});

mcpAndAiRouter.post('/mcp/plan-day', async (req: Request, res: Response) => {
  try {
    const { date, replaceExisting = false, meals = [] } = req.body ?? {};
    const plan = await getOrCreateDayPlan(date);
    const now = Date.now();

    if (replaceExisting) {
      await MealEntryModel.updateMany(
        { user_id: USER_ID, day_plan_id: plan.id, is_deleted: 0 },
        { $set: { is_deleted: 1, updated_at: now, server_updated_at: now } },
      );
    }

    let idx = 0;
    for (const m of meals) {
      const food = await FoodItemModel.findOne({
        user_id: USER_ID,
        id: m.foodItemId,
      }).lean<any>();
      const defGrams = Number(m.grams ?? food?.unit_grams ?? 200);
      const mode =
        m.mode ?? (food?.is_anchor_default === 1 ? 'anchor' : 'auto');

      await MealEntryModel.create({
        id: uuidv4(),
        user_id: USER_ID,
        day_plan_id: plan.id,
        meal_slot: m.mealSlot || 'lunch',
        food_item_id: m.foodItemId,
        mode,
        calculated_grams: defGrams,
        manual_grams: defGrams,
        added_sugar_tsp: Number(m.addedSugarTsp ?? 0),
        sugar_tsp_heaped: m.sugarTspHeaped ? 1 : 0,
        added_salt_pinches: Number(m.addedSaltPinches ?? 0),
        is_eaten: m.isEaten ? 1 : 0,
        sort_order: idx++,
        updated_at: now,
        server_updated_at: now,
        is_deleted: 0,
        device_id: 'mcp-ai',
      });
    }

    const result = await recalculateAndPersistDay(plan);
    res.json({ ok: true, ...result });
  } catch (err: any) {
    res.status(500).json({ error: err?.message ?? 'Failed to plan day' });
  }
});

mcpAndAiRouter.post('/mcp/adjust-entry', async (req: Request, res: Response) => {
  try {
    const { entryId, grams, mode, isEaten, addedSugarTsp, deleteEntry } =
      req.body ?? {};
    const entry = await MealEntryModel.findOne({
      user_id: USER_ID,
      id: entryId,
    }).lean<any>();
    if (!entry) {
      res.status(404).json({ error: 'Entry not found' });
      return;
    }

    const now = Date.now();
    const patch: any = { updated_at: now, server_updated_at: now };
    if (deleteEntry) {
      patch.is_deleted = 1;
    } else {
      if (typeof grams === 'number') {
        patch.manual_grams = grams;
        patch.mode = mode || 'lockedManual';
      } else if (mode) {
        patch.mode = mode;
      }
      if (typeof isEaten === 'boolean') patch.is_eaten = isEaten ? 1 : 0;
      if (typeof addedSugarTsp === 'number') patch.added_sugar_tsp = addedSugarTsp;
    }

    await MealEntryModel.updateOne({ user_id: USER_ID, id: entryId }, { $set: patch });

    const plan = await DayPlanModel.findOne({
      user_id: USER_ID,
      id: entry.day_plan_id,
    }).lean<DayPlanDoc>();
    const result = plan ? await recalculateAndPersistDay(plan) : null;
    res.json({ ok: true, result });
  } catch (err: any) {
    res.status(500).json({ error: err?.message ?? 'Failed to adjust entry' });
  }
});

mcpAndAiRouter.get('/mcp/analytics', async (req: Request, res: Response) => {
  try {
    const days = Math.min(60, Math.max(1, Number(req.query.days || 7)));
    const plans = await DayPlanModel.find({ user_id: USER_ID, is_deleted: 0 })
      .sort({ date: -1 })
      .limit(days)
      .lean<DayPlanDoc[]>();
    const foodsList = await FoodItemModel.find({ user_id: USER_ID }).lean<FoodDoc[]>();
    const foodsById = new Map<string, FoodDoc>(foodsList.map((f) => [f.id, f]));

    const daily = [];
    for (const p of plans) {
      const entries = await MealEntryModel.find({
        user_id: USER_ID,
        day_plan_id: p.id,
        is_deleted: 0,
      }).lean<MealEntryDoc[]>();
      daily.push({
        date: p.date,
        targets: {
          kcal: p.target_kcal,
          sugarG: p.target_sugar_g,
          saltG: p.target_salt_g,
        },
        summary: summarizeDay(p, entries, foodsById),
      });
    }
    res.json({ daysCount: daily.length, daily });
  } catch (err: any) {
    res.status(500).json({ error: err?.message ?? 'Analytics failed' });
  }
});

mcpAndAiRouter.patch('/mcp/profile', async (req: Request, res: Response) => {
  try {
    const profile = await getOrCreateProfile();
    const next = {
      sex: req.body.sex ?? profile.sex,
      age: Number(req.body.age ?? profile.age),
      height_cm: Number(req.body.heightCm ?? profile.height_cm),
      weight_kg: Number(req.body.weightKg ?? profile.weight_kg),
      activity_level: Number(req.body.activityLevel ?? profile.activity_level),
      goal_type: req.body.goalType ?? profile.goal_type,
    };
    const calc = calculateMifflinTargets(next);
    const now = Date.now();

    const updateSet: any = {
      ...next,
      target_kcal: calc.target_kcal,
      target_protein: calc.target_protein,
      target_fat: calc.target_fat,
      target_carbs: calc.target_carbs,
      updated_at: now,
      server_updated_at: now,
    };
    if (req.body.mealRatios && typeof req.body.mealRatios === 'object') {
      updateSet.meal_ratios_json = JSON.stringify(req.body.mealRatios);
    }

    const updated = await UserProfileModel.findOneAndUpdate(
      { user_id: USER_ID, id: profile.id },
      { $set: updateSet },
      { new: true },
    ).lean();

    res.json({ ok: true, profile: updated, calculated: calc });
  } catch (err: any) {
    res.status(500).json({ error: err?.message ?? 'Profile update failed' });
  }
});
