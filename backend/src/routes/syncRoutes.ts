import { Router, Request, Response } from 'express';
import { SYNC_MODELS } from '../models/schemas.js';

export const syncRouter = Router();

/**
 * POST /api/sync/push
 * Accepts offline mutations from mobile clients and merges using Last-Write-Wins (updated_at).
 */
syncRouter.post('/push', async (req: Request, res: Response) => {
  try {
    const userId = 'default_user';
    const { deviceId = 'unknown', changes = {} } = req.body ?? {};
    const serverTime = Date.now();
    const acceptedIds: Record<string, string[]> = {};

    for (const [table, rows] of Object.entries(changes)) {
      const Model = SYNC_MODELS[table];
      if (!Model || !Array.isArray(rows)) continue;

      acceptedIds[table] = [];
      for (const rawRow of rows) {
        if (!rawRow || typeof rawRow.id !== 'string') continue;
        const incomingUpdated = Number(rawRow.updated_at || serverTime);

        let existing = await Model.findOne({ user_id: userId, id: rawRow.id }).lean<any>();
        if (!existing && table === 'day_plans' && rawRow.date) {
          existing = await Model.findOne({ user_id: userId, date: rawRow.date }).lean<any>();
        }

        if (!existing || incomingUpdated >= Number(existing.updated_at || 0)) {
          const clean = { ...rawRow };
          delete clean.sync_status;
          delete clean._id;

          const targetId = existing?.id ?? rawRow.id;
          await Model.findOneAndUpdate(
            { user_id: userId, id: targetId },
            {
              $set: {
                ...clean,
                id: targetId,
                user_id: userId,
                device_id: rawRow.device_id || deviceId,
                updated_at: incomingUpdated,
                server_updated_at: serverTime,
              },
            },
            { upsert: true, new: true },
          );
        }
        // Even if server had a newer row, acknowledge so client clears `pending` and pulls the winner next
        acceptedIds[table].push(rawRow.id);
      }
    }

    res.json({ ok: true, serverTime, acceptedIds });
  } catch (err: any) {
    res.status(500).json({ error: err?.message ?? 'Sync push failed' });
  }
});

/**
 * GET /api/sync/pull?since=<timestamp>
 * Returns all records modified on the server after `since` (including MCP / Local AI updates).
 */
syncRouter.get('/pull', async (req: Request, res: Response) => {
  try {
    const userId = 'default_user';
    const since = Number(req.query.since || 0);
    const serverTime = Date.now();
    const changes: Record<string, any[]> = {};

    for (const [table, Model] of Object.entries(SYNC_MODELS)) {
      const docs = await Model.find({
        user_id: userId,
        server_updated_at: { $gt: since },
      }).lean();
      changes[table] = docs;
    }

    res.json({ ok: true, serverTime, changes });
  } catch (err: any) {
    res.status(500).json({ error: err?.message ?? 'Sync pull failed' });
  }
});
