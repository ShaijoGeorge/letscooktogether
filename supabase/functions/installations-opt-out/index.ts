import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const UUID_V4_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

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

  if (!UUID_V4_REGEX.test(installationId)) {
    return jsonResponse({ error: 'Invalid installation_id' }, 400);
  }

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { error: updateError } = await admin
    .from('installations')
    .update({ opted_out: true, user_id: null })
    .eq('installation_id', installationId);

  if (updateError) {
    return jsonResponse({ error: 'Failed to update opt-out state' }, 500);
  }

  const { error: deleteError } = await admin
    .from('installation_daily_activity')
    .delete()
    .eq('installation_id', installationId);

  if (deleteError) {
    return jsonResponse({ error: 'Failed to remove activity history' }, 500);
  }

  return new Response(null, { status: 204 });
});
