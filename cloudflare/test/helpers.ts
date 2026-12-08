import { SELF } from 'cloudflare:test';

export interface ApiResponse<T = any> {
  status: number;
  body: T;
  headers: Headers;
}

export async function api<T = any>(path: string, init: RequestInit = {}): Promise<ApiResponse<T>> {
  const response = await SELF.fetch(`https://api.test${path}`, init);
  const text = await response.text();
  return {
    status: response.status,
    body: text ? (JSON.parse(text) as T) : (null as T),
    headers: response.headers,
  };
}

export function request(method: string, body?: unknown, token?: string): RequestInit {
  const headers: Record<string, string> = {};
  if (body !== undefined) headers['content-type'] = 'application/json';
  if (token) headers['authorization'] = `Bearer ${token}`;
  return {
    method,
    headers,
    ...(body === undefined ? {} : { body: JSON.stringify(body) }),
  };
}

export interface TestUser {
  email: string;
  password: string;
  userId: string;
  accessToken: string;
  refreshToken: string;
}

let counter = 0;

export async function newUser(prefix = 'user'): Promise<TestUser> {
  counter += 1;
  const email = `${prefix}.${counter}.${Math.random().toString(36).slice(2, 8)}@example.com`;
  const password = 'a-long-enough-password';
  const result = await api('/api/auth/register', request('POST', { email, password }));
  if (result.status !== 201) {
    throw new Error(`register failed: ${result.status} ${JSON.stringify(result.body)}`);
  }
  return {
    email,
    password,
    userId: result.body.user.id,
    accessToken: result.body.accessToken,
    refreshToken: result.body.refreshToken,
  };
}

let taskCounter = 0;

export function taskBody(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  taskCounter += 1;
  const now = new Date().toISOString();
  return {
    id: `t${taskCounter}${Math.random().toString(36).slice(2, 10)}`,
    title: `Task ${taskCounter}`,
    notes: '',
    scheduledDate: '2026-12-08',
    dueDate: null,
    status: 'notStarted',
    priority: 'medium',
    tags: ['money'],
    checklist: [],
    sortIndex: 0,
    createdAt: now,
    updatedAt: now,
    ...overrides,
  };
}
