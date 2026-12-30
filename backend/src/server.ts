import dotenv from 'dotenv';
import mongoose from 'mongoose';
import { createApp } from './app.js';
import { ensureSeedFoodsInMongo } from './models/schemas.js';

dotenv.config();

const PORT = Number(process.env.PORT || 3000);
const MONGODB_URI =
  process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/smart_plate';

async function bootstrap() {
  await mongoose.connect(MONGODB_URI);
  await ensureSeedFoodsInMongo();

  const app = createApp();
  app.listen(PORT, '0.0.0.0', () => {
    console.log(`Smart Plate Sync & AI API listening on http://0.0.0.0:${PORT}`);
  });
}

bootstrap().catch((err) => {
  console.error('Failed to start backend:', err);
  process.exit(1);
});
