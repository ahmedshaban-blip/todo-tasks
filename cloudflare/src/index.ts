import { ApiError, corsHeaders, json } from './http';
import { authenticate, currentUser, login, logout, refresh, register } from './auth';
import {
  createTask,
  deleteTask,
  getTask,
  listTasks,
  parseListParams,
  patchTask,
  replaceTask,
  syncTasks,
} from './tasks';
import type { Bindings } from './types';

const TASK_PATH = /^\/api\/tasks\/([^/]+)$/;

function methodNotAllowed(allowed: string): ApiError {
  return new ApiError(405, 'method_not_allowed', `Use ${allowed} for this address.`);
}

async function route(request: Request, url: URL, env: Bindings): Promise<Response> {
  const { pathname } = url;
  const method = request.method;

  if (pathname === '/health') {
    if (method !== 'GET') throw methodNotAllowed('GET');
    return json({ ok: true, service: 'todo-tasks-api', time: new Date().toISOString() });
  }

  if (pathname === '/api/auth/register') {
    if (method !== 'POST') throw methodNotAllowed('POST');
    const result = await register(env, request);
    return json({ user: result.user, ...result.tokens }, result.status);
  }

  if (pathname === '/api/auth/login') {
    if (method !== 'POST') throw methodNotAllowed('POST');
    const result = await login(env, request);
    return json({ user: result.user, ...result.tokens });
  }

  if (pathname === '/api/auth/refresh') {
    if (method !== 'POST') throw methodNotAllowed('POST');
    const result = await refresh(env, request);
    return json({ user: result.user, ...result.tokens });
  }

  if (pathname === '/api/auth/logout') {
    if (method !== 'POST') throw methodNotAllowed('POST');
    await logout(env, request);
    return json({ ok: true });
  }

  if (pathname === '/api/auth/me') {
    if (method !== 'GET') throw methodNotAllowed('GET');
    return json({ user: await currentUser(env, request) });
  }

  if (pathname === '/api/tasks') {
    if (method === 'GET') {
      const { userId } = await authenticate(env, request);
      return json(await listTasks(env.DB, userId, parseListParams(url)));
    }
    if (method === 'POST') {
      const { userId } = await authenticate(env, request);
      return json({ task: await createTask(env.DB, userId, request) }, 201);
    }
    throw methodNotAllowed('GET or POST');
  }

  if (pathname === '/api/sync') {
    if (method !== 'POST') throw methodNotAllowed('POST');
    const { userId } = await authenticate(env, request);
    return json(await syncTasks(env, userId, request));
  }

  const match = TASK_PATH.exec(pathname);
  if (match) {
    const id = decodeURIComponent(match[1] ?? '');
    const { userId } = await authenticate(env, request);
    if (method === 'GET') return json({ task: await getTask(env.DB, userId, id) });
    if (method === 'PUT') return json({ task: await replaceTask(env.DB, userId, id, request) });
    if (method === 'PATCH') return json({ task: await patchTask(env.DB, userId, id, request) });
    if (method === 'DELETE') return json({ task: await deleteTask(env.DB, userId, id) });
    throw methodNotAllowed('GET, PUT, PATCH or DELETE');
  }

  throw new ApiError(404, 'not_found', 'No such endpoint.');
}

export default {
  async fetch(request: Request, env: Bindings): Promise<Response> {
    const url = new URL(request.url);
    const cors = corsHeaders(request, env.CORS_ORIGINS);

    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: cors });
    }

    try {
      const response = await route(request, url, env);
      for (const [name, value] of Object.entries(cors)) response.headers.set(name, value);
      return response;
    } catch (error) {
      if (error instanceof ApiError) {
        const body: Record<string, unknown> = { error: error.code, message: error.message };
        if (error.details !== undefined) body['details'] = error.details;
        return json(body, error.status, { ...cors, ...error.headers });
      }
      console.error('unhandled error', error);
      return json(
        { error: 'internal_error', message: 'Something went wrong on the server.' },
        500,
        cors,
      );
    }
  },
} satisfies ExportedHandler<Bindings>;
