import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

interface DeleteAccountRequest {
  confirmDeleteAccount?: boolean;
}

interface DeleteResult {
  table: string;
  filter: string;
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ success: false, error: "Method not allowed" }, 405);
  }

  try {
    const authorization = req.headers.get("Authorization");
    if (!authorization) {
      return jsonResponse({ success: false, error: "Missing authorization" }, 401);
    }

    const body = (await req.json().catch(() => ({}))) as DeleteAccountRequest;
    if (body.confirmDeleteAccount !== true) {
      return jsonResponse({ success: false, error: "Deletion was not confirmed" }, 400);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

    if (!supabaseUrl || !supabaseAnonKey || !supabaseServiceKey) {
      return jsonResponse({ success: false, error: "Supabase function is not configured" }, 500);
    }

    const userClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authorization } },
      auth: {
        autoRefreshToken: false,
        detectSessionInUrl: false,
        persistSession: false,
      },
    });

    const {
      data: { user },
      error: userError,
    } = await userClient.auth.getUser();

    if (userError || !user) {
      return jsonResponse({ success: false, error: "Invalid user session" }, 401);
    }

    const admin = createClient(supabaseUrl, supabaseServiceKey, {
      auth: {
        autoRefreshToken: false,
        detectSessionInUrl: false,
        persistSession: false,
      },
    });

    const deleted = await deleteUserData(admin, user.id);
    const { error: deleteUserError } = await admin.auth.admin.deleteUser(user.id, false);

    if (deleteUserError) {
      throw new Error(`Failed to delete auth user: ${deleteUserError.message}`);
    }

    return jsonResponse({
      success: true,
      deletedUserId: user.id,
      deleted,
      timestamp: new Date().toISOString(),
    });
  } catch (error) {
    console.error("Delete account error:", error);
    return jsonResponse({ success: false, error: "Account deletion failed" }, 500);
  }
});

async function deleteUserData(admin: any, userId: string): Promise<DeleteResult[]> {
  const deleted: DeleteResult[] = [];

  await removeUserFromChallengeParticipantArrays(admin, userId);
  deleted.push({ table: "challenges", filter: "participant_ids" });

  const filters: Array<[string, string]> = [
    ["unlock_approvals", "partner_user_id"],
    ["unlock_requests", "user_id"],
    ["accountability_partnerships", "user_id"],
    ["accountability_partnerships", "partner_user_id"],
    ["accountability_config", "user_id"],
    ["device_push_tokens", "user_id"],
    ["family_activities", "user_id"],
    ["accountability_locks", "requester_id"],
    ["accountability_locks", "target_user_id"],
    ["family_members", "user_id"],
    ["family_groups", "owner_id"],
    ["friends", "user_id"],
    ["friends", "friend_user_id"],
    ["challenge_participants", "user_id"],
    ["challenges", "creator_id"],
    ["bonus_rewards", "user_id"],
    ["achievements_earned", "user_id"],
    ["focus_schedules", "user_id"],
    ["focus_modes", "user_id"],
    ["blocked_websites", "user_id"],
    ["timer_states", "user_id"],
    ["devices", "user_id"],
    ["focus_sessions", "user_id"],
    ["user_settings", "user_id"],
    ["user_stats", "user_id"],
  ];

  for (const [table, column] of filters) {
    await deleteWhereEquals(admin, table, column, userId);
    deleted.push({ table, filter: column });
  }

  return deleted;
}

async function deleteWhereEquals(
  admin: any,
  table: string,
  column: string,
  value: string
): Promise<void> {
  const { error } = await admin.from(table).delete().eq(column, value);
  if (error) {
    throw new Error(`Failed to delete ${table}.${column}: ${error.message}`);
  }
}

async function removeUserFromChallengeParticipantArrays(
  admin: any,
  userId: string
): Promise<void> {
  const { data: rows, error } = await admin
    .from("challenges")
    .select("id, participant_ids")
    .contains("participant_ids", [userId]);

  if (error) {
    throw new Error(`Failed to find challenge participant arrays: ${error.message}`);
  }

  for (const row of rows ?? []) {
    const participantIds = Array.isArray(row.participant_ids) ? row.participant_ids : [];
    const nextParticipantIds = participantIds.filter((id: string) => id !== userId);
    const { error: updateError } = await admin
      .from("challenges")
      .update({ participant_ids: nextParticipantIds })
      .eq("id", row.id);

    if (updateError) {
      throw new Error(`Failed to update challenge participants: ${updateError.message}`);
    }
  }
}

function jsonResponse(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}
