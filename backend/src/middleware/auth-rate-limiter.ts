export interface RateLimitPolicy {
  maxRequests: number;
  windowMs: number;
}

export interface RateLimitResult {
  allowed: boolean;
  retryAfterSeconds: number;
}

interface Bucket {
  count: number;
  resetAt: number;
}

export const authRateLimitPolicies = {
  otpRequestByPhone: { maxRequests: 3, windowMs: 10 * 60 * 1000 },
  otpRequestByIp: { maxRequests: 10, windowMs: 10 * 60 * 1000 },
  otpVerificationByPhone: { maxRequests: 10, windowMs: 10 * 60 * 1000 },
  otpVerificationByIp: { maxRequests: 30, windowMs: 10 * 60 * 1000 },
  refreshByIp: { maxRequests: 20, windowMs: 10 * 60 * 1000 },
  refreshByDevice: { maxRequests: 20, windowMs: 10 * 60 * 1000 },
  logoutByIp: { maxRequests: 30, windowMs: 10 * 60 * 1000 },
  logoutByDevice: { maxRequests: 30, windowMs: 10 * 60 * 1000 },
} satisfies Record<string, RateLimitPolicy>;

export class InMemoryRateLimiter {
  private readonly buckets = new Map<string, Bucket>();

  constructor(private readonly now: () => number = () => Date.now()) {}

  check(key: string, policy: RateLimitPolicy): RateLimitResult {
    return this.checkMany([[key, policy]]);
  }

  checkMany(entries: Array<[string, RateLimitPolicy]>): RateLimitResult {
    const currentTime = this.now();
    const states = entries.map(([key, policy]) => ({
      key,
      policy,
      bucket: this.buckets.get(key),
    }));
    const blocked = states
      .map(({ bucket, policy }) => {
        if (!bucket || bucket.resetAt <= currentTime) return null;
        if (bucket.count < policy.maxRequests) return null;
        return Math.max(1, Math.ceil((bucket.resetAt - currentTime) / 1000));
      })
      .find((retryAfterSeconds) => retryAfterSeconds !== null);

    if (blocked !== undefined) {
      return { allowed: false, retryAfterSeconds: blocked };
    }

    for (const { key, policy, bucket } of states) {
      if (!bucket || bucket.resetAt <= currentTime) {
        this.buckets.set(key, {
          count: 1,
          resetAt: currentTime + policy.windowMs,
        });
      } else {
        bucket.count += 1;
      }
    }

    return { allowed: true, retryAfterSeconds: 0 };
  }

  clear(): void {
    this.buckets.clear();
  }
}

export class AuthRateLimiter {
  constructor(private readonly limiter = new InMemoryRateLimiter()) {}

  checkOtpRequest(phone: string, ip: string): RateLimitResult {
    return this.checkMany([
      [`otp-request:phone:${phone}`, authRateLimitPolicies.otpRequestByPhone],
      [`otp-request:ip:${ip}`, authRateLimitPolicies.otpRequestByIp],
    ]);
  }

  checkOtpVerification(phone: string, ip: string): RateLimitResult {
    return this.checkMany([
      [
        `otp-verification:phone:${phone}`,
        authRateLimitPolicies.otpVerificationByPhone,
      ],
      [`otp-verification:ip:${ip}`, authRateLimitPolicies.otpVerificationByIp],
    ]);
  }

  checkRefresh(ip: string, deviceId?: string): RateLimitResult {
    const keys: Array<[string, RateLimitPolicy]> = [
      [`refresh:ip:${ip}`, authRateLimitPolicies.refreshByIp],
    ];
    if (deviceId) {
      keys.push([
        `refresh:device:${deviceId}`,
        authRateLimitPolicies.refreshByDevice,
      ]);
    }
    return this.checkMany(keys);
  }

  checkLogout(ip: string, deviceId?: string): RateLimitResult {
    const keys: Array<[string, RateLimitPolicy]> = [
      [`logout:ip:${ip}`, authRateLimitPolicies.logoutByIp],
    ];
    if (deviceId) {
      keys.push([
        `logout:device:${deviceId}`,
        authRateLimitPolicies.logoutByDevice,
      ]);
    }
    return this.checkMany(keys);
  }

  clear(): void {
    this.limiter.clear();
  }

  private checkMany(keys: Array<[string, RateLimitPolicy]>): RateLimitResult {
    return this.limiter.checkMany(keys);
  }
}
