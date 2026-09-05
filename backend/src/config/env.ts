import 'dotenv/config';
import { z } from 'zod';

const envSchema = z.object({
  NODE_ENV: z
    .enum(['development', 'test', 'production'])
    .default('development'),
  HOST: z.string().default('127.0.0.1'),
  PORT: z.coerce.number().int().positive().default(3000),
  DATABASE_URL: z.string().url(),
  AUTH_OTP_PEPPER: z.string().min(32),
  AUTH_ACCESS_TOKEN_SECRET: z.string().min(32),
  AUTH_OTP_TTL_SECONDS: z.coerce.number().int().positive().default(300),
  AUTH_OTP_MAX_ATTEMPTS: z.coerce.number().int().positive().default(5),
  AUTH_OTP_RESEND_COOLDOWN_SECONDS: z.coerce
    .number()
    .int()
    .positive()
    .default(60),
  AUTH_ACCESS_TOKEN_TTL_SECONDS: z.coerce
    .number()
    .int()
    .positive()
    .default(900),
  AUTH_REFRESH_TOKEN_TTL_DAYS: z.coerce.number().int().positive().default(30),
  AUTH_REGISTRATION_PROOF_TTL_SECONDS: z.coerce
    .number()
    .int()
    .positive()
    .default(300),
  UPLOAD_STORAGE_DIR: z.string().default('./uploads'),
  UPLOAD_MAX_FILE_SIZE_BYTES: z.coerce
    .number()
    .int()
    .positive()
    .default(10 * 1024 * 1024),
});

export const env = envSchema.parse(process.env);
