import { describe, expect, it } from 'vitest';
import {
  calculateMifflinTargets,
  DayPlanDoc,
  FoodDoc,
  MealEntryDoc,
  solveDayPortions,
  summarizeDay,
} from './services/portionSolver.js';

describe('Backend PortionSolver & Mifflin Calculator', () => {
  it('computes Mifflin-St Jeor targets matching Flutter implementation', () => {
    const res = calculateMifflinTargets({
      sex: 'male',
      age: 30,
      height_cm: 178,
      weight_kg: 78,
      activity_level: 1.375,
      goal_type: 'maintain',
    });
    expect(res.bmr).toBe(1748);
    expect(res.target_kcal).toBe(2403);
    expect(res.sugar_limit_g).toBe(25);
    expect(res.salt_limit_g).toBe(5.0);
  });

  it('solves portions within daily calorie budget respecting anchors', () => {
    const foods = new Map<string, FoodDoc>([
      [
        'tea',
        {
          id: 'tea',
          name: 'Чай',
          category_code: 'drink',
          role: 'drink',
          kcal_100g: 0,
          protein_100g: 0,
          fat_100g: 0,
          carbs_100g: 0,
          sugar_100g: 0,
          salt_100g: 0,
          unit_grams: 400,
          min_portion_g: 200,
          max_portion_g: 600,
        },
      ],
      [
        'chicken',
        {
          id: 'chicken',
          name: 'Курица в духовке',
          category_code: 'meat',
          role: 'protein',
          kcal_100g: 190,
          protein_100g: 24.5,
          fat_100g: 9.8,
          carbs_100g: 0.5,
          sugar_100g: 0.1,
          salt_100g: 0.6,
          unit_grams: 160,
          min_portion_g: 80,
          max_portion_g: 280,
        },
      ],
      [
        'rice',
        {
          id: 'rice',
          name: 'Рис отварной',
          category_code: 'garnish',
          role: 'carb',
          kcal_100g: 130,
          protein_100g: 2.7,
          fat_100g: 0.3,
          carbs_100g: 28.2,
          sugar_100g: 0.1,
          salt_100g: 0.3,
          unit_grams: 200,
          min_portion_g: 80,
          max_portion_g: 350,
        },
      ],
    ]);

    const plan: DayPlanDoc = {
      id: 'd1',
      date: '2026-12-30',
      target_kcal: 900,
      target_protein: 60,
      target_fat: 30,
      target_carbs: 100,
      target_sugar_g: 25,
      target_salt_g: 5,
      salting_level: 'light',
      extra_salt_pinches: 0,
    };

    const entries: MealEntryDoc[] = [
      {
        id: '1',
        day_plan_id: 'd1',
        meal_slot: 'snacks',
        food_item_id: 'tea',
        mode: 'anchor',
        calculated_grams: 400,
        manual_grams: 400,
        added_sugar_tsp: 3, // 15g sugar = 60 kcal
        sugar_tsp_heaped: 0,
        added_salt_pinches: 0,
        is_eaten: 0,
        sort_order: 0,
        updated_at: 1,
      },
      {
        id: '2',
        day_plan_id: 'd1',
        meal_slot: 'lunch',
        food_item_id: 'chicken',
        mode: 'auto',
        calculated_grams: 150,
        manual_grams: 150,
        added_sugar_tsp: 0,
        sugar_tsp_heaped: 0,
        added_salt_pinches: 0,
        is_eaten: 0,
        sort_order: 1,
        updated_at: 1,
      },
      {
        id: '3',
        day_plan_id: 'd1',
        meal_slot: 'lunch',
        food_item_id: 'rice',
        mode: 'auto',
        calculated_grams: 150,
        manual_grams: 150,
        added_sugar_tsp: 0,
        sugar_tsp_heaped: 0,
        added_salt_pinches: 0,
        is_eaten: 0,
        sort_order: 2,
        updated_at: 1,
      },
    ];

    const solved = solveDayPortions(plan, entries, foods);
    const summary = summarizeDay(plan, solved, foods);
    expect(Math.abs(summary.planned.kcal - 900)).toBeLessThanOrEqual(15);
  });
});
