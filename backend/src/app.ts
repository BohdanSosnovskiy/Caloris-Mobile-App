import cors from 'cors';
import express, { Request, Response, NextFunction } from 'express';
import { mcpAndAiRouter } from './routes/mcpAndAiRoutes.js';
import { syncRouter } from './routes/syncRoutes.js';

export function createApp() {
  const app = express();
  app.use(cors());
  app.use(express.json({ limit: '5mb' }));

  // Optional Bearer token authentication for personal LAN / VPS sync
  app.use('/api', (req: Request, res: Response, next: NextFunction) => {
    const expectedToken = (process.env.SYNC_API_TOKEN || '').trim();
    if (!expectedToken) return next();

    const authHeader = req.headers.authorization || '';
    const token = authHeader.startsWith('Bearer ')
      ? authHeader.slice(7).trim()
      : '';
    if (token !== expectedToken) {
      res.status(401).json({ error: 'Unauthorized: invalid SYNC_API_TOKEN' });
      return;
    }
    next();
  });

  app.get('/health', (_req, res) => {
    res.json({ status: 'ok', service: 'smart-plate-backend' });
  });

  app.use('/api/sync', syncRouter);
  app.use('/api', mcpAndAiRouter);

  return app;
}
