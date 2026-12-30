#!/usr/bin/env node
import { McpServer } from '@modelcontextprotocol/sdk/server/mcp.js';
import { StdioServerTransport } from '@modelcontextprotocol/sdk/server/stdio.js';
import { z } from 'zod';

const API_BASE = (
  process.env.SMART_PLATE_API_URL || 'http://127.0.0.1:3000'
).replace(/\/+$/, '');
const API_TOKEN = (process.env.SMART_PLATE_API_TOKEN || '').trim();

async function apiRequest(path: string, init?: RequestInit): Promise<any> {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
  };
  if (API_TOKEN) {
    headers['Authorization'] = `Bearer ${API_TOKEN}`;
  }
  const res = await fetch(`${API_BASE}${path}`, {
    ...init,
    headers: {
      ...headers,
      ...(init?.headers as Record<string, string> | undefined),
    },
  });
  const text = await res.text();
  if (!res.ok) {
    throw new Error(`Smart Plate API error (${res.status}): ${text}`);
  }
  return text ? JSON.parse(text) : {};
}

export function buildMcpServer(): McpServer {
  const server = new McpServer({
    name: 'smart-plate-mcp',
    version: '1.0.0',
  });

  // 1. Search or list foods in the catalog (seed + user + previously AI-added dishes)
  server.tool(
    'search_or_list_foods',
    'Search or list dishes and products stored in the Smart Plate food catalog (including seed products, user recipes, and dishes previously created by AI).',
    {
      query: z.string().optional().describe('Optional search substring (Russian or English)'),
      category: z
        .enum([
          'garnish',
          'porridge',
          'meat',
          'eggs',
          'soup',
          'mixed_main',
          'addon',
          'bakery',
          'salad',
          'drink',
        ])
        .optional()
        .describe('Optional category filter'),
    },
    async ({ query, category }) => {
      const params = new URLSearchParams();
      if (query) params.set('q', query);
      if (category) params.set('category', category);
      const qs = params.toString();
      const data = await apiRequest(`/api/mcp/foods${qs ? `?${qs}` : ''}`);
      return {
        content: [{ type: 'text', text: JSON.stringify(data, null, 2) }],
      };
    },
  );

  // 2. Create and permanently save a dish from a natural language description
  server.tool(
    'create_food_from_description',
    'Create a new dish from a user natural-language description, estimate its cooked per-100g nutrition (kcal, protein, fat, carbs, sugar, salt), and permanently save it to the database so it syncs to the mobile local SQLite database for future selection.',
    {
      description: z
        .string()
        .describe('Original free-text description of the dish from the user'),
      name: z.string().describe('Short, clean dish title (in Russian or user language)'),
      nameEn: z.string().optional().describe('English translation of the dish title for i18n'),
      category: z
        .enum([
          'garnish',
          'porridge',
          'meat',
          'eggs',
          'soup',
          'mixed_main',
          'addon',
          'bakery',
          'salad',
          'drink',
        ])
        .describe('Dish category'),
      role: z
        .enum(['carb', 'protein', 'soup', 'mixed', 'addon', 'salad', 'drink'])
        .describe('Role for automatic portion balancing'),
      per100g: z.object({
        kcal: z.number().nonnegative(),
        protein: z.number().nonnegative(),
        fat: z.number().nonnegative(),
        carbs: z.number().nonnegative(),
        sugar: z.number().nonnegative().describe('Total/hidden sugar per 100g'),
        salt: z.number().nonnegative().describe('Salt (NaCl) in grams per 100g'),
      }),
      unitGrams: z.number().positive().default(200).describe('Typical serving weight in grams'),
      boundsGrams: z
        .tuple([z.number().positive(), z.number().positive()])
        .optional()
        .describe('Min and max sensible portion bounds in grams, e.g. [100, 350]'),
      isAnchorDefault: z
        .boolean()
        .optional()
        .describe('True for drinks, fixed snacks, or small add-ons like salami/bread'),
      addToDate: z
        .string()
        .optional()
        .describe('Optional YYYY-MM-DD date to immediately add this new dish to a day plan'),
      addToSlot: z
        .enum(['breakfast', 'lunch', 'dinner', 'snacks'])
        .optional()
        .describe('Optional meal slot if addToDate is provided'),
    },
    async (args) => {
      const data = await apiRequest('/api/mcp/foods', {
        method: 'POST',
        body: JSON.stringify(args),
      });
      return {
        content: [{ type: 'text', text: JSON.stringify(data, null, 2) }],
      };
    },
  );

  // 2b. Update an existing food item in the catalog
  server.tool(
    'update_food_item',
    'Update nutrition per 100g, name, category, serving size, or delete an existing dish in the catalog.',
    {
      foodId: z.string().describe('Food ID from search_or_list_foods'),
      name: z.string().optional(),
      nameEn: z.string().optional(),
      category: z
        .enum([
          'garnish',
          'porridge',
          'meat',
          'eggs',
          'soup',
          'mixed_main',
          'addon',
          'bakery',
          'salad',
          'drink',
        ])
        .optional(),
      role: z
        .enum(['carb', 'protein', 'soup', 'mixed', 'addon', 'salad', 'drink'])
        .optional(),
      per100g: z
        .object({
          kcal: z.number().nonnegative().optional(),
          protein: z.number().nonnegative().optional(),
          fat: z.number().nonnegative().optional(),
          carbs: z.number().nonnegative().optional(),
          sugar: z.number().nonnegative().optional(),
          salt: z.number().nonnegative().optional(),
        })
        .optional(),
      unitGrams: z.number().positive().optional(),
      boundsGrams: z
        .tuple([z.number().positive(), z.number().positive()])
        .optional(),
      isDeleted: z.boolean().optional(),
    },
    async ({ foodId, ...patch }) => {
      const data = await apiRequest(`/api/mcp/foods/${encodeURIComponent(foodId)}`, {
        method: 'PATCH',
        body: JSON.stringify(patch),
      });
      return {
        content: [{ type: 'text', text: JSON.stringify(data, null, 2) }],
      };
    },
  );

  // 3. Get day plan, calculated portions, eaten status, and remaining budget
  server.tool(
    'get_day_plan',
    'Read the meal plan for a specific YYYY-MM-DD date, including calculated gram portions, anchors, eaten status, and daily kcal/macros/salt/sugar summary.',
    {
      date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).describe('Date in YYYY-MM-DD format'),
    },
    async ({ date }) => {
      const data = await apiRequest(`/api/mcp/day/${date}`);
      return {
        content: [{ type: 'text', text: JSON.stringify(data, null, 2) }],
      };
    },
  );

  // 4. Plan day meals and trigger automatic portion solver
  server.tool(
    'plan_day_meals',
    'Add or replace meals for a day (breakfast, lunch, dinner, snacks) and automatically compute recommended gram portions to fit daily calorie and macro targets.',
    {
      date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).describe('Date in YYYY-MM-DD format'),
      replaceExisting: z
        .boolean()
        .default(false)
        .describe('If true, clears existing dishes on that date before adding the new list'),
      meals: z.array(
        z.object({
          mealSlot: z.enum(['breakfast', 'lunch', 'dinner', 'snacks']),
          foodItemId: z.string().describe('Food ID from search_or_list_foods or create_food_from_description'),
          mode: z.enum(['auto', 'anchor', 'lockedManual']).optional(),
          grams: z.number().positive().optional().describe('Fixed grams when mode is anchor or lockedManual'),
          addedSugarTsp: z.number().nonnegative().optional().describe('Added teaspoons of sugar (1 tsp = 5g)'),
          sugarTspHeaped: z.boolean().optional().describe('True if heaped teaspoons (7g each)'),
          isEaten: z.boolean().optional(),
        }),
      ),
    },
    async (args) => {
      const data = await apiRequest('/api/mcp/plan-day', {
        method: 'POST',
        body: JSON.stringify(args),
      });
      return {
        content: [{ type: 'text', text: JSON.stringify(data, null, 2) }],
      };
    },
  );

  // 5. Adjust or mark an existing meal entry eaten (triggers live recalculation of remaining meals)
  server.tool(
    'adjust_meal_entry',
    'Adjust grams, anchor/auto mode, added sugar teaspoons, eaten status, or delete a specific meal entry, automatically recalculating remaining auto portions for the day.',
    {
      entryId: z.string().describe('Meal entry ID from get_day_plan'),
      grams: z.number().positive().optional(),
      mode: z.enum(['auto', 'anchor', 'lockedManual']).optional(),
      isEaten: z.boolean().optional(),
      addedSugarTsp: z.number().nonnegative().optional(),
      deleteEntry: z.boolean().optional(),
    },
    async (args) => {
      const data = await apiRequest('/api/mcp/adjust-entry', {
        method: 'POST',
        body: JSON.stringify(args),
      });
      return {
        content: [{ type: 'text', text: JSON.stringify(data, null, 2) }],
      };
    },
  );

  // 6. Get multi-day nutrition analytics
  server.tool(
    'get_history_analytics',
    'Get 7-to-60 day nutrition summary (calories, protein, fat, carbs, hidden/added sugar, and salt) to provide gentle insights.',
    {
      days: z.number().int().min(1).max(60).default(7),
    },
    async ({ days }) => {
      const data = await apiRequest(`/api/mcp/analytics?days=${days}`);
      return {
        content: [{ type: 'text', text: JSON.stringify(data, null, 2) }],
      };
    },
  );

  // 7. Update user profile & recalculate Mifflin-St Jeor targets
  server.tool(
    'update_user_profile',
    'Update user body metrics, activity factor, or goal mode (maintain, lose, gain) and recalculate Mifflin-St Jeor daily targets.',
    {
      sex: z.enum(['male', 'female']).optional(),
      age: z.number().int().min(14).max(100).optional(),
      heightCm: z.number().min(120).max(230).optional(),
      weightKg: z.number().min(35).max(250).optional(),
      activityLevel: z.number().min(1.1).max(2.2).optional(),
      goalType: z.enum(['maintain', 'lose', 'gain']).optional(),
      mealRatios: z
        .object({
          breakfast: z.number().min(0).max(1),
          lunch: z.number().min(0).max(1),
          dinner: z.number().min(0).max(1),
          snacks: z.number().min(0).max(1),
        })
        .optional()
        .describe('Optional meal calorie distribution shares summing to ~1.0'),
    },
    async (args) => {
      const data = await apiRequest('/api/mcp/profile', {
        method: 'PATCH',
        body: JSON.stringify(args),
      });
      return {
        content: [{ type: 'text', text: JSON.stringify(data, null, 2) }],
      };
    },
  );

  return server;
}

async function main() {
  const server = buildMcpServer();
  const transport = new StdioServerTransport();
  await server.connect(transport);
}

main().catch((err) => {
  console.error('Fatal MCP Server error:', err);
  process.exit(1);
});
