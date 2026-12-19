import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const UUID_V4_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const VERSION_REGEX = /^[0-9A-Za-z.+-]{1,32}$/;
const ALLOWED_PLATFORMS = new Set(['android', 'ios', 'web', 'desktop']);

function jsonResponse(body: Record<string, unknown>, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!supabaseUrl || !serviceRoleKey) {
    return jsonResponse({ error: 'Server misconfigured' }, 500);
  }

  let payload: Record<string, unknown>;
  try {
    payload = await req.json();
  } catch {
    return jsonResponse({ error: 'Invalid JSON body' }, 400);
  }

  const installationId = typeof payload.installation_id === 'string'
    ? payload.installation_id.trim()
    : '';
  const platform = typeof payload.platform === 'string'
    ? payload.platform.trim().toLowerCase()
    : '';
  const appVersion = typeof payload.app_version === 'string'
    ? payload.app_version.trim()
    : '';

  if (!UUID_V4_REGEX.test(installationId)) {
    return jsonResponse({ error: 'Invalid installation_id' }, 400);
  }
  if (!ALLOWED_PLATFORMS.has(platform)) {
    return jsonResponse({ error: 'Invalid platform' }, 400);
  }
  if (!VERSION_REGEX.test(appVersion)) {
    return jsonResponse({ error: 'Invalid app_version' }, 400);
  }

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // Resolve optional user identity strictly from a verified JWT header.
  let userId: string | null = null;
  const authHeader = req.headers.get('Authorization');
  if (authHeader?.startsWith('Bearer ')) {
    const token = authHeader.slice('Bearer '.length).trim();
    if (token.length > 0) {
      const { data, error } = await admin.auth.getUser(token);
      if (!error && data.user) {
        userId = data.user.id;
      }
    }
  }

  // Respect existing opt-out flag even if a stale client retries.
  const { data: existing } = await admin
    .from('installations')
    .select('opted_out')
    .eq('installation_id', installationId)
    .maybeSingle();

  if (existing?.opted_out) {
    return new Response(null, { status: 204 });
  }

  const serverNow = new Date().toISOString();
  const activityDate = serverNow.slice(0, 10);

  const row: Record<string, unknown> = {
    installation_id: installationId,
    platform,
    app_version: appVersion,
    last_active_at: serverNow,
    opted_out: false,
  };
  if (userId !== null) {
    row.user_id = userId;
  }

  const { error: upsertError } = await admin
    .from('installations')
    .upsert(row, { onConflict: 'installation_id' });

  if (upsertError) {
    return jsonResponse({ error: 'Failed to record installation' }, 500);
  }

  const { error: bucketError } = await admin
    .from('installation_daily_activity')
    .upsert(
      {
        installation_id: installationId,
        activity_date: activityDate,
        app_version: appVersion,
      },
      { onConflict: 'installation_id,activity_date' },
    );

  if (bucketError) {
    return jsonResponse({ error: 'Failed to record activity' }, 500);
  }

  return new Response(null, { status: 204 });
});
