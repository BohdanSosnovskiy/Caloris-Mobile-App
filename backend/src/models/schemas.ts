import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import mongoose, { Schema, Model } from 'mongoose';

const syncFields = {
  id: { type: String, required: true },
  user_id: { type: String, required: true, default: 'default_user', index: true },
  updated_at: { type: Number, required: true },
  server_updated_at: { type: Number, required: true, index: true },
  is_deleted: { type: Number, required: true, default: 0 },
  device_id: { type: String, required: true, default: 'server' },
};

const UserProfileSchema = new Schema(
  {
    ...syncFields,
    locale: { type: String, default: 'ru' },
    sex: { type: String, default: 'male' },
    age: { type: Number, default: 30 },
    height_cm: { type: Number, default: 178 },
    weight_kg: { type: Number, default: 78 },
    activity_level: { type: Number, default: 1.375 },
    activity_quiz_answers_json: { type: String, default: null },
    goal_type: { type: String, default: 'maintain' },
    target_kcal: { type: Number, default: 2400 },
    target_protein: { type: Number, default: 125 },
    target_fat: { type: Number, default: 75 },
    target_carbs: { type: Number, default: 306 },
    sugar_limit_g: { type: Number, default: 25 },
    salt_limit_g: { type: Number, default: 5.0 },
    meal_ratios_json: {
      type: String,
      default: '{"breakfast":0.25,"lunch":0.40,"dinner":0.30,"snacks":0.05}',
    },
    default_salting_level: { type: String, default: 'light' },
    onboarding_completed: { type: Number, default: 1 },
  },
  { versionKey: false },
);
UserProfileSchema.index({ user_id: 1, id: 1 }, { unique: true });
UserProfileSchema.index({ user_id: 1, server_updated_at: 1 });

const FoodItemSchema = new Schema(
  {
    ...syncFields,
    name: { type: String, required: true },
    names_i18n_json: { type: String, default: '{}' },
    category_code: { type: String, default: 'garnish' },
    role: { type: String, default: 'carb' },
    kcal_100g: { type: Number, required: true },
    protein_100g: { type: Number, required: true },
    fat_100g: { type: Number, required: true },
    carbs_100g: { type: Number, required: true },
    sugar_100g: { type: Number, default: 0 },
    salt_100g: { type: Number, default: 0 },
    unit_label: { type: String, default: 'порция' },
    unit_labels_i18n_json: { type: String, default: '{}' },
    unit_grams: { type: Number, default: 200 },
    min_portion_g: { type: Number, default: 50 },
    max_portion_g: { type: Number, default: 400 },
    is_composite: { type: Number, default: 0 },
    is_anchor_default: { type: Number, default: 0 },
    supports_sugar_tsp: { type: Number, default: 0 },
    source: { type: String, default: 'user' },
    ai_description: { type: String, default: null },
    usage_count: { type: Number, default: 0 },
  },
  { versionKey: false },
);
FoodItemSchema.index({ user_id: 1, id: 1 }, { unique: true });
FoodItemSchema.index({ user_id: 1, server_updated_at: 1 });

const CompositeIngredientSchema = new Schema(
  {
    ...syncFields,
    parent_food_id: { type: String, required: true },
    child_food_id: { type: String, required: true },
    grams: { type: Number, required: true },
  },
  { versionKey: false },
);
CompositeIngredientSchema.index({ user_id: 1, id: 1 }, { unique: true });
CompositeIngredientSchema.index({ user_id: 1, server_updated_at: 1 });

const DayPlanSchema = new Schema(
  {
    ...syncFields,
    date: { type: String, required: true },
    target_kcal: { type: Number, required: true },
    target_protein: { type: Number, required: true },
    target_fat: { type: Number, required: true },
    target_carbs: { type: Number, required: true },
    target_sugar_g: { type: Number, default: 25 },
    target_salt_g: { type: Number, default: 5 },
    salting_level: { type: String, default: 'light' },
    extra_salt_pinches: { type: Number, default: 0 },
  },
  { versionKey: false },
);
DayPlanSchema.index({ user_id: 1, id: 1 }, { unique: true });
DayPlanSchema.index({ user_id: 1, date: 1 });
DayPlanSchema.index({ user_id: 1, server_updated_at: 1 });

const MealEntrySchema = new Schema(
  {
    ...syncFields,
    day_plan_id: { type: String, required: true, index: true },
    meal_slot: { type: String, required: true },
    food_item_id: { type: String, required: true },
    mode: { type: String, default: 'auto' },
    calculated_grams: { type: Number, required: true },
    manual_grams: { type: Number, required: true },
    added_sugar_tsp: { type: Number, default: 0 },
    sugar_tsp_heaped: { type: Number, default: 0 },
    added_salt_pinches: { type: Number, default: 0 },
    is_eaten: { type: Number, default: 0 },
    sort_order: { type: Number, default: 0 },
  },
  { versionKey: false },
);
MealEntrySchema.index({ user_id: 1, id: 1 }, { unique: true });
MealEntrySchema.index({ user_id: 1, server_updated_at: 1 });

export const UserProfileModel = mongoose.model('user_profile', UserProfileSchema);
export const FoodItemModel = mongoose.model('food_items', FoodItemSchema);
export const CompositeIngredientModel = mongoose.model(
  'composite_ingredients',
  CompositeIngredientSchema,
);
export const DayPlanModel = mongoose.model('day_plans', DayPlanSchema);
export const MealEntryModel = mongoose.model('meal_entries', MealEntrySchema);

export const SYNC_MODELS: Record<string, Model<any>> = {
  user_profile: UserProfileModel,
  food_items: FoodItemModel,
  composite_ingredients: CompositeIngredientModel,
  day_plans: DayPlanModel,
  meal_entries: MealEntryModel,
};

export async function ensureSeedFoodsInMongo(userId = 'default_user'): Promise<void> {
  const count = await FoodItemModel.countDocuments({ user_id: userId });
  if (count > 0) return;

  const __dirname = path.dirname(fileURLToPath(import.meta.url));
  const candidates = [
    path.resolve(__dirname, '../../../shared/seed/products.json'),
    path.resolve(process.cwd(), '../shared/seed/products.json'),
    path.resolve(process.cwd(), 'shared/seed/products.json'),
  ];

  const seedFile = candidates.find((p) => fs.existsSync(p));
  if (!seedFile) return;

  const raw = JSON.parse(fs.readFileSync(seedFile, 'utf-8'));
  const docs = (raw.products || []).map((p: any) => ({
    id: p.id,
    user_id: userId,
    name: p.names?.ru ?? p.names?.en ?? p.id,
    names_i18n_json: JSON.stringify(p.names ?? {}),
    category_code: p.category,
    role: p.role,
    kcal_100g: p.per100g.kcal,
    protein_100g: p.per100g.protein,
    fat_100g: p.per100g.fat,
    carbs_100g: p.per100g.carbs,
    sugar_100g: p.per100g.sugar,
    salt_100g: p.per100g.salt,
    unit_label: p.unit?.labels?.ru ?? 'порция',
    unit_labels_i18n_json: JSON.stringify(p.unit?.labels ?? {}),
    unit_grams: p.unit?.grams ?? 200,
    min_portion_g: p.boundsGrams?.[0] ?? 50,
    max_portion_g: p.boundsGrams?.[1] ?? 400,
    is_composite: 0,
    is_anchor_default: p.isAnchorDefault ? 1 : 0,
    supports_sugar_tsp: p.supportsSugarTsp ? 1 : 0,
    source: 'seed',
    usage_count: 0,
    updated_at: 1700000000000,
    server_updated_at: 1700000000000,
    is_deleted: 0,
    device_id: 'seed',
  }));

  if (docs.length > 0) {
    await FoodItemModel.insertMany(docs, { ordered: false }).catch(() => {});
  }
}
