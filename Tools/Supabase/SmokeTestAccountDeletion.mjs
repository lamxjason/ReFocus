import { createClient } from "@supabase/supabase-js";
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import process from "node:process";

const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), "../..");

class SmokeError extends Error {}

function readSupabaseManager() {
  return fs.readFileSync(path.join(root, "ReFocus/Core/Managers/SupabaseManager.swift"), "utf8");
}

function firstMatch(pattern, text) {
  const match = text.match(pattern);
  return match?.[1] ?? null;
}

function loadConfig() {
  const manager = readSupabaseManager();
  const projectURL =
    process.env.REFOCUS_SUPABASE_URL ??
    firstMatch(/supabaseURL\s*=\s*"([^"]+)"/, manager);
  const publishableKey =
    process.env.REFOCUS_SUPABASE_PUBLISHABLE_KEY ??
    firstMatch(/supabaseAnonKey\s*=\s*"([^"]+)"/, manager);
  const serviceRoleKey =
    process.env.REFOCUS_SUPABASE_SERVICE_ROLE_KEY ??
    process.env.SUPABASE_SERVICE_ROLE_KEY;

  if (!projectURL?.startsWith("https://")) {
    throw new SmokeError("Set REFOCUS_SUPABASE_URL or configure SupabaseManager.swift.");
  }

  if (!publishableKey?.startsWith("sb_publishable_") && !publishableKey?.startsWith("eyJ")) {
    throw new SmokeError("Set REFOCUS_SUPABASE_PUBLISHABLE_KEY or configure SupabaseManager.swift.");
  }

  if (!serviceRoleKey?.startsWith("eyJ") && !serviceRoleKey?.startsWith("sb_secret_")) {
    throw new SmokeError("Set REFOCUS_SUPABASE_SERVICE_ROLE_KEY. The app must never ship this key.");
  }

  return {
    projectURL: projectURL.replace(/\/+$/, ""),
    publishableKey,
    serviceRoleKey
  };
}

function makeClient(projectURL, key, accessToken = null) {
  return createClient(projectURL, key, {
    auth: {
      autoRefreshToken: false,
      detectSessionInUrl: false,
      persistSession: false
    },
    global: accessToken
      ? {
          headers: {
            Authorization: `Bearer ${accessToken}`
          }
        }
      : undefined
  });
}

async function createUser(adminClient, anonClient, runID, suffix) {
  const email = `refocus-delete-${runID}-${suffix}@example.com`;
  const password = `Rf-${runID}-${suffix}-${crypto.randomUUID()}`;

  const { data: created, error: createError } = await adminClient.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: {
      purpose: "refocus-delete-account-smoke-test",
      run_id: runID
    }
  });

  if (createError) {
    throw new SmokeError(`Failed to create temporary auth user: ${createError.message}`);
  }

  const { data: session, error: signInError } = await anonClient.auth.signInWithPassword({
    email,
    password
  });

  if (signInError || !session?.session?.access_token) {
    throw new SmokeError(`Failed to sign in temporary auth user: ${signInError?.message ?? "missing access token"}`);
  }

  return {
    id: created.user.id,
    email,
    password,
    accessToken: session.session.access_token
  };
}

async function insertRow(adminClient, table, row) {
  const { error } = await adminClient.from(table).insert(row);
  if (error) throw new SmokeError(`Failed to insert ${table}: ${error.message}`);
}

async function upsertRow(adminClient, table, row, onConflict) {
  const { error } = await adminClient.from(table).upsert(row, { onConflict });
  if (error) throw new SmokeError(`Failed to upsert ${table}: ${error.message}`);
}

async function seedAccountRows(adminClient, primaryUser, secondaryUser, runID) {
  const now = new Date();
  const nowString = now.toISOString();
  const smokeDomain = `delete-${runID}.example.com`;
  const challengeId = crypto.randomUUID();
  const familyGroupId = crypto.randomUUID();
  const unlockRequestId = crypto.randomUUID();

  await insertRow(adminClient, "blocked_websites", {
    user_id: primaryUser.id,
    domain: smokeDomain
  });
  await insertRow(adminClient, "timer_states", {
    user_id: primaryUser.id,
    is_active: true,
    start_time: nowString,
    end_time: new Date(now.getTime() + 25 * 60 * 1000).toISOString(),
    planned_duration_seconds: 1500,
    mode_id: crypto.randomUUID(),
    mode_name: "Delete Smoke Deep Work",
    mode_icon: "scope",
    active_website_domains: [smokeDomain],
    last_modified_by: `delete-smoke-${runID}`,
    last_modified_at: nowString
  });
  await insertRow(adminClient, "devices", {
    user_id: primaryUser.id,
    device_id: `delete-ios-${runID}`,
    device_name: "Delete Smoke iPhone",
    platform: "ios",
    os_version: "26.5",
    last_seen_at: nowString
  });
  await insertRow(adminClient, "focus_sessions", {
    user_id: primaryUser.id,
    device_id: `delete-session-${runID}`,
    start_time: new Date(now.getTime() - 25 * 60 * 1000).toISOString(),
    end_time: nowString,
    planned_duration_seconds: 1500,
    actual_duration_seconds: 1500,
    was_completed: true,
    blocked_website_count: 1,
    blocked_app_count: 1,
    blocked_websites: [smokeDomain],
    mode_name: "Delete Smoke",
    is_hard_mode: true
  });
  await insertRow(adminClient, "focus_modes", {
    user_id: primaryUser.id,
    name: `Delete Smoke Mode ${runID}`,
    icon: "trash",
    color: "D92D20",
    duration_seconds: 1500,
    is_strict_mode: true,
    website_domains: [smokeDomain],
    theme_gradient_primary: "D92D20",
    theme_gradient_secondary: "111827",
    created_at: nowString,
    updated_at: nowString,
    device_id: `delete-mode-${runID}`
  });
  await insertRow(adminClient, "focus_schedules", {
    user_id: primaryUser.id,
    name: `Delete Smoke Schedule ${runID}`,
    start_hour: 9,
    start_minute: 0,
    end_hour: 10,
    end_minute: 0,
    days: [2, 3, 4],
    is_enabled: true,
    is_strict_mode: true,
    website_domains: [smokeDomain],
    theme_gradient_primary: "D92D20",
    theme_gradient_secondary: "111827",
    created_at: nowString,
    updated_at: nowString,
    device_id: `delete-schedule-${runID}`
  });
  await insertRow(adminClient, "user_settings", {
    user_id: primaryUser.id,
    is_strict_mode_enabled: true,
    minimum_commitment_minutes: 15,
    exits_used_this_month: 0,
    month_start_date: nowString.split("T")[0],
    weekly_goal_hours: 12,
    created_at: nowString,
    updated_at: nowString
  });
  await upsertRow(adminClient, "user_stats", {
    user_id: primaryUser.id,
    total_xp: 100,
    current_level: 2,
    current_streak: 1,
    longest_streak: 1,
    total_focus_seconds: 1500,
    total_sessions: 1,
    completed_sessions: 1,
    username: `delete-${runID}`
  }, "user_id");
  await insertRow(adminClient, "friends", {
    user_id: secondaryUser.id,
    friend_user_id: primaryUser.id,
    status: "accepted"
  });
  await insertRow(adminClient, "challenges", {
    id: challengeId,
    name: `Delete Smoke Challenge ${runID}`,
    description: "Delete smoke test",
    type: "weekly",
    target_minutes: 60,
    start_date: nowString,
    end_date: new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000).toISOString(),
    creator_id: secondaryUser.id,
    creator_name: "Delete Smoke Secondary",
    is_public: false,
    invite_code: `DEL${runID}`.slice(0, 12).toUpperCase(),
    xp_reward: 100,
    participant_ids: [secondaryUser.id, primaryUser.id]
  });
  await insertRow(adminClient, "challenge_participants", {
    challenge_id: challengeId,
    user_id: primaryUser.id,
    username: "delete-smoke-primary",
    minutes_completed: 10
  });
  await insertRow(adminClient, "family_groups", {
    id: familyGroupId,
    name: `Delete Smoke Family ${runID}`,
    owner_id: primaryUser.id,
    owner_name: "delete-smoke-primary",
    invite_code: `FAM${runID}`.slice(0, 12).toUpperCase()
  });
  await insertRow(adminClient, "family_members", {
    family_group_id: familyGroupId,
    user_id: primaryUser.id,
    role: "owner"
  });
  await insertRow(adminClient, "accountability_config", {
    user_id: primaryUser.id,
    is_enabled: true,
    required_approvals: 1,
    request_timeout_minutes: 10,
    cooldown_minutes: 5
  });
  await insertRow(adminClient, "unlock_requests", {
    id: unlockRequestId,
    user_id: primaryUser.id,
    status: "pending",
    required_approvals: 1,
    received_approvals: 0,
    expires_at: new Date(now.getTime() + 10 * 60 * 1000).toISOString(),
    requesting_device_id: `delete-ios-${runID}`
  });
  await insertRow(adminClient, "unlock_approvals", {
    request_id: unlockRequestId,
    partner_user_id: secondaryUser.id,
    approval_method: "notification",
    approving_device_id: `delete-mac-${runID}`
  });

  return { smokeDomain, challengeId, familyGroupId };
}

async function countRows(adminClient, table, column, value) {
  const { count, error } = await adminClient
    .from(table)
    .select("id", { count: "exact", head: true })
    .eq(column, value);
  if (error) throw new SmokeError(`Failed to count ${table}.${column}: ${error.message}`);
  return count ?? 0;
}

async function assertNoRows(adminClient, table, column, value) {
  const count = await countRows(adminClient, table, column, value);
  if (count !== 0) {
    throw new SmokeError(`Account deletion left ${count} ${table}.${column} row(s) behind.`);
  }
}

async function verifyDeleted(adminClient, primaryUser, seeded) {
  const { data: authUser } = await adminClient.auth.admin.getUserById(primaryUser.id);
  if (authUser?.user) {
    throw new SmokeError("Account deletion left the auth user behind.");
  }

  const userTables = [
    "blocked_websites",
    "timer_states",
    "devices",
    "focus_sessions",
    "focus_modes",
    "focus_schedules",
    "user_settings",
    "user_stats",
    "challenge_participants",
    "family_members",
    "accountability_config",
    "unlock_requests"
  ];

  for (const table of userTables) {
    await assertNoRows(adminClient, table, "user_id", primaryUser.id);
  }

  await assertNoRows(adminClient, "friends", "friend_user_id", primaryUser.id);
  await assertNoRows(adminClient, "family_groups", "owner_id", primaryUser.id);

  const { data: challengeRows, error: challengeError } = await adminClient
    .from("challenges")
    .select("id, participant_ids")
    .eq("id", seeded.challengeId);
  if (challengeError) throw new SmokeError(`Failed to verify challenge participant cleanup: ${challengeError.message}`);
  const participantIds = challengeRows?.[0]?.participant_ids ?? [];
  if (participantIds.includes(primaryUser.id)) {
    throw new SmokeError("Account deletion left the user in challenge participant_ids.");
  }
}

async function cleanupUser(adminClient, user) {
  if (!user?.id) return;
  await adminClient.auth.admin.deleteUser(user.id, false);
}

async function run() {
  const config = loadConfig();
  const runID = crypto.randomUUID().slice(0, 8);
  const adminClient = makeClient(config.projectURL, config.serviceRoleKey);
  const anonClient = makeClient(config.projectURL, config.publishableKey);
  let primaryUser;
  let secondaryUser;

  try {
    primaryUser = await createUser(adminClient, anonClient, runID, "primary");
    secondaryUser = await createUser(adminClient, anonClient, runID, "secondary");
    const seeded = await seedAccountRows(adminClient, primaryUser, secondaryUser, runID);
    const primaryClient = makeClient(config.projectURL, config.publishableKey, primaryUser.accessToken);

    const { data, error } = await primaryClient.functions.invoke("delete-account", {
      body: { confirmDeleteAccount: true }
    });

    if (error) {
      throw new SmokeError(`delete-account function failed: ${error.message}`);
    }
    if (data?.success !== true || data?.deletedUserId !== primaryUser.id) {
      throw new SmokeError("delete-account function returned an unexpected response.");
    }

    await verifyDeleted(adminClient, primaryUser, seeded);
    console.log("Delete-account smoke passed: temporary user, synced data, social references, family/accountability rows, challenge participant arrays, and auth user were deleted.");
  } finally {
    await cleanupUser(adminClient, primaryUser);
    await cleanupUser(adminClient, secondaryUser);
  }
}

run().catch((error) => {
  console.error(error instanceof Error ? error.message : error);
  process.exit(1);
});
