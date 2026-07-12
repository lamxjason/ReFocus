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

  if (!serviceRoleKey?.startsWith("eyJ")) {
    throw new SmokeError("Set REFOCUS_SUPABASE_SERVICE_ROLE_KEY. The app must never ship this key.");
  }

  return {
    projectURL: projectURL.replace(/\/+$/, ""),
    publishableKey,
    serviceRoleKey
  };
}

function makeClient(projectURL, key, accessToken = null) {
  const client = createClient(projectURL, key, {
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

  if (accessToken) {
    client.realtime.setAuth(accessToken);
  }

  return client;
}

async function createUser(adminClient, anonClient, runID, suffix) {
  const email = `refocus-realtime-${runID}-${suffix}@example.com`;
  const password = `Rf-${runID}-${suffix}-${crypto.randomUUID()}`;

  const { data: created, error: createError } = await adminClient.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: {
      purpose: "refocus-live-realtime-smoke-test",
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

async function cleanupUser(adminClient, user) {
  if (!user?.id) return;

  const tables = [
    "focus_schedules",
    "focus_modes",
    "blocked_websites",
    "timer_states",
    "devices",
    "focus_sessions",
    "user_settings",
    "user_stats"
  ];

  for (const table of tables) {
    await adminClient.from(table).delete().eq("user_id", user.id);
  }

  await adminClient.auth.admin.deleteUser(user.id, false);
}

async function verifyCleanup(adminClient, runID, primaryUser, smokeDomain) {
  const { data: websites, error: websiteError } = await adminClient
    .from("blocked_websites")
    .select("id")
    .eq("domain", smokeDomain);
  if (websiteError) throw new SmokeError(`Cleanup website probe failed: ${websiteError.message}`);
  if (websites.length !== 0) throw new SmokeError("Cleanup left realtime blocked website rows behind.");

  const { data: timerRows, error: timerError } = await adminClient
    .from("timer_states")
    .select("id")
    .eq("user_id", primaryUser.id);
  if (timerError) throw new SmokeError(`Cleanup timer probe failed: ${timerError.message}`);
  if (timerRows.length !== 0) throw new SmokeError("Cleanup left realtime timer rows behind.");

  const { data: deviceRows, error: deviceError } = await adminClient
    .from("devices")
    .select("id")
    .in("device_id", [`realtime-ios-${runID}`, `realtime-macos-${runID}`]);
  if (deviceError) throw new SmokeError(`Cleanup device probe failed: ${deviceError.message}`);
  if (deviceRows.length !== 0) throw new SmokeError("Cleanup left realtime device rows behind.");

  const { data: modeRows, error: modeError } = await adminClient
    .from("focus_modes")
    .select("id")
    .eq("device_id", `realtime-mode-${runID}`);
  if (modeError) throw new SmokeError(`Cleanup focus mode probe failed: ${modeError.message}`);
  if (modeRows.length !== 0) throw new SmokeError("Cleanup left realtime focus mode rows behind.");

  const { data: scheduleRows, error: scheduleError } = await adminClient
    .from("focus_schedules")
    .select("id")
    .eq("device_id", `realtime-schedule-${runID}`);
  if (scheduleError) throw new SmokeError(`Cleanup focus schedule probe failed: ${scheduleError.message}`);
  if (scheduleRows.length !== 0) throw new SmokeError("Cleanup left realtime focus schedule rows behind.");

  const { data: settingsRows, error: settingsError } = await adminClient
    .from("user_settings")
    .select("id")
    .eq("user_id", primaryUser.id);
  if (settingsError) throw new SmokeError(`Cleanup user settings probe failed: ${settingsError.message}`);
  if (settingsRows.length !== 0) throw new SmokeError("Cleanup left realtime user settings rows behind.");

  const { data: statsRows, error: statsError } = await adminClient
    .from("user_stats")
    .select("id")
    .eq("user_id", primaryUser.id);
  if (statsError) throw new SmokeError(`Cleanup user stats probe failed: ${statsError.message}`);
  if (statsRows.length !== 0) throw new SmokeError("Cleanup left realtime user stats rows behind.");
}

function subscribeChannel(channel) {
  return new Promise((resolve, reject) => {
    const timeout = setTimeout(() => {
      reject(new SmokeError(`Timed out subscribing to ${channel.topic}`));
    }, 15_000);

    channel.subscribe((status, error) => {
      if (status === "SUBSCRIBED") {
        clearTimeout(timeout);
        resolve();
      } else if (status === "CHANNEL_ERROR" || status === "TIMED_OUT") {
        clearTimeout(timeout);
        reject(new SmokeError(`Realtime channel ${channel.topic} failed: ${error?.message ?? status}`));
      }
    });
  });
}

function waitForEvent(events, predicate, label, timeoutMs = 12_000) {
  return new Promise((resolve, reject) => {
    const startedAt = Date.now();
    const interval = setInterval(() => {
      const event = events.find(predicate);
      if (event) {
        clearInterval(interval);
        resolve(event);
        return;
      }

      if (Date.now() - startedAt > timeoutMs) {
        clearInterval(interval);
        reject(new SmokeError(`Timed out waiting for realtime event: ${label}`));
      }
    }, 100);
  });
}

async function assertNoEvent(events, predicate, label, timeoutMs = 1_500) {
  await new Promise((resolve, reject) => {
    const startedAt = Date.now();
    const interval = setInterval(() => {
      if (events.some(predicate)) {
        clearInterval(interval);
        reject(new SmokeError(`Unexpected realtime event received: ${label}`));
        return;
      }

      if (Date.now() - startedAt > timeoutMs) {
        clearInterval(interval);
        resolve();
      }
    }, 100);
  });
}

async function run() {
  const config = loadConfig();
  const runID = crypto.randomUUID().slice(0, 8).toLowerCase();
  const adminClient = makeClient(config.projectURL, config.serviceRoleKey);
  const anonClient = makeClient(config.projectURL, config.publishableKey);
  const users = [];

  let primaryListener;
  let primaryWriter;
  let otherListener;
  let primaryChannel;
  let otherChannel;

  try {
    const primaryUser = await createUser(adminClient, anonClient, runID, "primary");
    users.push(primaryUser);
    const otherUser = await createUser(adminClient, anonClient, runID, "other");
    users.push(otherUser);

    primaryListener = makeClient(config.projectURL, config.publishableKey, primaryUser.accessToken);
    primaryWriter = makeClient(config.projectURL, config.publishableKey, primaryUser.accessToken);
    otherListener = makeClient(config.projectURL, config.publishableKey, otherUser.accessToken);

    const primaryEvents = [];
    const otherEvents = [];
    primaryChannel = primaryListener
      .channel(`refocus-realtime-primary-${runID}`)
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "blocked_websites", filter: `user_id=eq.${primaryUser.id}` },
        (payload) => primaryEvents.push({ table: "blocked_websites", payload })
      )
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "timer_states", filter: `user_id=eq.${primaryUser.id}` },
        (payload) => primaryEvents.push({ table: "timer_states", payload })
      )
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "focus_modes", filter: `user_id=eq.${primaryUser.id}` },
        (payload) => primaryEvents.push({ table: "focus_modes", payload })
      )
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "focus_schedules", filter: `user_id=eq.${primaryUser.id}` },
        (payload) => primaryEvents.push({ table: "focus_schedules", payload })
      )
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "user_settings", filter: `user_id=eq.${primaryUser.id}` },
        (payload) => primaryEvents.push({ table: "user_settings", payload })
      )
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "user_stats", filter: `user_id=eq.${primaryUser.id}` },
        (payload) => primaryEvents.push({ table: "user_stats", payload })
      )
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "devices", filter: `user_id=eq.${primaryUser.id}` },
        (payload) => primaryEvents.push({ table: "devices", payload })
      );

    otherChannel = otherListener
      .channel(`refocus-realtime-other-${runID}`)
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "blocked_websites", filter: `user_id=eq.${primaryUser.id}` },
        (payload) => otherEvents.push({ table: "blocked_websites", payload })
      )
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "devices", filter: `user_id=eq.${primaryUser.id}` },
        (payload) => otherEvents.push({ table: "devices", payload })
      );

    await Promise.all([subscribeChannel(primaryChannel), subscribeChannel(otherChannel)]);

    const now = new Date();
    const smokeDomain = `refocus-realtime-${runID}.example`;
    const websiteEvent = waitForEvent(
      primaryEvents,
      (event) =>
        event.table === "blocked_websites" &&
        event.payload.eventType === "INSERT" &&
        event.payload.new?.domain === smokeDomain,
      "blocked_websites INSERT"
    );

    const { error: websiteInsertError } = await primaryWriter.from("blocked_websites").insert({
      id: crypto.randomUUID(),
      user_id: primaryUser.id,
      domain: smokeDomain,
      created_at: now.toISOString()
    });
    if (websiteInsertError) throw new SmokeError(`Website insert failed: ${websiteInsertError.message}`);

    await websiteEvent;
    await assertNoEvent(
      otherEvents,
      (event) => event.payload.new?.domain === smokeDomain,
      "other user saw primary user's blocked_websites event"
    );

    const timerModeID = crypto.randomUUID();
    const activeSessionID = crypto.randomUUID();
    const timerPolicyDomains = [smokeDomain, `realtime-policy-${runID}.example.com`];
    const timerInsertEvent = waitForEvent(
      primaryEvents,
      (event) =>
        event.table === "timer_states" &&
        event.payload.eventType === "INSERT" &&
        event.payload.new?.last_modified_by === "realtime-ios" &&
        event.payload.new?.active_session_id === activeSessionID &&
        event.payload.new?.mode_id === timerModeID &&
        event.payload.new?.mode_name === "Realtime Deep Work" &&
        event.payload.new?.mode_icon === "scope" &&
        Array.isArray(event.payload.new?.active_website_domains) &&
        timerPolicyDomains.every((domain) => event.payload.new.active_website_domains.includes(domain)),
      "timer_states INSERT"
    );

    const { error: timerInsertError } = await primaryWriter.from("timer_states").upsert(
      {
        id: crypto.randomUUID(),
        user_id: primaryUser.id,
        is_active: true,
        start_time: now.toISOString(),
        end_time: new Date(now.getTime() + 25 * 60_000).toISOString(),
        planned_duration_seconds: 1500,
        active_session_id: activeSessionID,
        mode_id: timerModeID,
        mode_name: "Realtime Deep Work",
        mode_icon: "scope",
        active_website_domains: timerPolicyDomains,
        last_modified_by: "realtime-ios",
        last_modified_at: now.toISOString()
      },
      { onConflict: "user_id" }
    );
    if (timerInsertError) throw new SmokeError(`Timer insert failed: ${timerInsertError.message}`);
    await timerInsertEvent;

    const timerUpdateEvent = waitForEvent(
      primaryEvents,
      (event) =>
        event.table === "timer_states" &&
        event.payload.eventType === "UPDATE" &&
        event.payload.new?.is_active === false &&
        event.payload.new?.last_modified_by === "realtime-macos" &&
        event.payload.new?.active_session_id === null &&
        event.payload.new?.mode_name === null &&
        Array.isArray(event.payload.new?.active_website_domains) &&
        event.payload.new.active_website_domains.length === 0,
      "timer_states UPDATE"
    );

    const { error: timerUpdateError } = await primaryWriter
      .from("timer_states")
      .update({
        is_active: false,
        active_session_id: null,
        mode_id: null,
        mode_name: null,
        mode_icon: null,
        active_website_domains: [],
        last_modified_by: "realtime-macos",
        last_modified_at: new Date().toISOString()
      })
      .eq("user_id", primaryUser.id);
    if (timerUpdateError) throw new SmokeError(`Timer update failed: ${timerUpdateError.message}`);
    await timerUpdateEvent;

    const modeID = crypto.randomUUID();
    const modeInsertEvent = waitForEvent(
      primaryEvents,
      (event) =>
        event.table === "focus_modes" &&
        event.payload.eventType === "INSERT" &&
        event.payload.new?.id === modeID &&
        event.payload.new?.device_id === `realtime-mode-${runID}`,
      "focus_modes INSERT"
    );

    const { error: modeInsertError } = await primaryWriter.from("focus_modes").insert({
      id: modeID,
      user_id: primaryUser.id,
      name: `Realtime Deep Work ${runID}`,
      icon: "scope",
      color: "2F6BFF",
      duration_seconds: 2700,
      is_strict_mode: true,
      website_domains: [smokeDomain],
      theme_gradient_primary: "2F6BFF",
      theme_gradient_secondary: "0F172A",
      created_at: now.toISOString(),
      last_used_at: now.toISOString(),
      updated_at: now.toISOString(),
      device_id: `realtime-mode-${runID}`
    });
    if (modeInsertError) throw new SmokeError(`Focus mode insert failed: ${modeInsertError.message}`);
    await modeInsertEvent;

    const scheduleID = crypto.randomUUID();
    const scheduleInsertEvent = waitForEvent(
      primaryEvents,
      (event) =>
        event.table === "focus_schedules" &&
        event.payload.eventType === "INSERT" &&
        event.payload.new?.id === scheduleID &&
        event.payload.new?.focus_mode_id === modeID,
      "focus_schedules INSERT"
    );

    const { error: scheduleInsertError } = await primaryWriter.from("focus_schedules").insert({
      id: scheduleID,
      user_id: primaryUser.id,
      name: `Realtime Morning Block ${runID}`,
      start_hour: 9,
      start_minute: 15,
      end_hour: 10,
      end_minute: 45,
      days: [2, 3, 4, 5, 6],
      is_enabled: true,
      is_strict_mode: true,
      focus_mode_id: modeID,
      website_domains: [smokeDomain],
      theme_gradient_primary: "2F6BFF",
      theme_gradient_secondary: "0F172A",
      created_at: now.toISOString(),
      updated_at: now.toISOString(),
      device_id: `realtime-schedule-${runID}`
    });
    if (scheduleInsertError) throw new SmokeError(`Focus schedule insert failed: ${scheduleInsertError.message}`);
    await scheduleInsertEvent;

    const settingsInsertEvent = waitForEvent(
      primaryEvents,
      (event) =>
        event.table === "user_settings" &&
        event.payload.eventType === "INSERT" &&
        event.payload.new?.minimum_commitment_minutes === 15,
      "user_settings INSERT"
    );

    const { error: settingsInsertError } = await primaryWriter.from("user_settings").insert({
      id: crypto.randomUUID(),
      user_id: primaryUser.id,
      is_strict_mode_enabled: true,
      minimum_commitment_minutes: 15,
      exits_used_this_month: 1,
      month_start_date: `${now.toISOString().slice(0, 8)}01`,
      weekly_goal_hours: 12.5,
      created_at: now.toISOString(),
      updated_at: now.toISOString()
    });
    if (settingsInsertError) throw new SmokeError(`User settings insert failed: ${settingsInsertError.message}`);
    await settingsInsertEvent;

    const settingsUpdateEvent = waitForEvent(
      primaryEvents,
      (event) =>
        event.table === "user_settings" &&
        event.payload.eventType === "UPDATE" &&
        Number(event.payload.new?.weekly_goal_hours) === 15.5,
      "user_settings UPDATE"
    );

    const { error: settingsUpdateError } = await primaryWriter
      .from("user_settings")
      .update({ weekly_goal_hours: 15.5, updated_at: new Date().toISOString() })
      .eq("user_id", primaryUser.id);
    if (settingsUpdateError) throw new SmokeError(`User settings update failed: ${settingsUpdateError.message}`);
    await settingsUpdateEvent;

    const statsInsertEvent = waitForEvent(
      primaryEvents,
      (event) =>
        event.table === "user_stats" &&
        event.payload.eventType === "INSERT" &&
        event.payload.new?.current_level === 3 &&
        event.payload.new?.current_streak === 5,
      "user_stats INSERT"
    );

    const { error: statsInsertError } = await primaryWriter.from("user_stats").insert({
      id: crypto.randomUUID(),
      user_id: primaryUser.id,
      total_xp: 2400,
      current_level: 3,
      current_streak: 5,
      longest_streak: 5,
      last_session_date: now.toISOString().slice(0, 10),
      total_focus_seconds: 10_800,
      total_sessions: 7,
      completed_sessions: 6,
      username: `realtime_${runID}`,
      total_focus_minutes: 180,
      updated_at: now.toISOString()
    });
    if (statsInsertError) throw new SmokeError(`User stats insert failed: ${statsInsertError.message}`);
    await statsInsertEvent;

    const devicePolicyFingerprint = "b".repeat(64);
    const devicePolicyUpdatedAt = new Date().toISOString();
    const iosDeviceInsertEvent = waitForEvent(
      primaryEvents,
      (event) =>
        event.table === "devices" &&
        event.payload.eventType === "INSERT" &&
        event.payload.new?.device_id === `realtime-ios-${runID}` &&
        event.payload.new?.website_policy_fingerprint === devicePolicyFingerprint,
      "devices iOS INSERT"
    );
    const macDeviceInsertEvent = waitForEvent(
      primaryEvents,
      (event) =>
        event.table === "devices" &&
        event.payload.eventType === "INSERT" &&
        event.payload.new?.device_id === `realtime-macos-${runID}` &&
        event.payload.new?.website_policy_fingerprint === devicePolicyFingerprint,
      "devices macOS INSERT"
    );

    const { error: deviceInsertError } = await primaryWriter.from("devices").upsert(
      [
        {
          device_id: `realtime-ios-${runID}`,
          user_id: primaryUser.id,
          device_name: "Realtime Smoke iPhone",
          platform: "ios",
          os_version: "26.5",
          last_seen_at: new Date().toISOString(),
          website_policy_domain_count: 2,
          website_policy_fingerprint: devicePolicyFingerprint,
          website_policy_updated_at: devicePolicyUpdatedAt
        },
        {
          device_id: `realtime-macos-${runID}`,
          user_id: primaryUser.id,
          device_name: "Realtime Smoke Mac",
          platform: "macos",
          os_version: "15.6",
          last_seen_at: new Date().toISOString(),
          website_policy_domain_count: 2,
          website_policy_fingerprint: devicePolicyFingerprint,
          website_policy_updated_at: devicePolicyUpdatedAt
        }
      ],
      { onConflict: "user_id,device_id" }
    );
    if (deviceInsertError) throw new SmokeError(`Device upsert failed: ${deviceInsertError.message}`);
    await Promise.all([iosDeviceInsertEvent, macDeviceInsertEvent]);
    await assertNoEvent(
      otherEvents,
      (event) => event.table === "devices" && event.payload.new?.device_id?.startsWith(`realtime-`),
      "other user saw primary user's devices event"
    );

    const { data: deviceRows, error: deviceReadError } = await primaryWriter
      .from("devices")
      .select("device_id,website_policy_domain_count,website_policy_fingerprint,website_policy_updated_at")
      .in("device_id", [`realtime-ios-${runID}`, `realtime-macos-${runID}`]);
    if (deviceReadError) throw new SmokeError(`Device policy proof read failed: ${deviceReadError.message}`);
    if (deviceRows.length !== 2) throw new SmokeError("Device policy proof read did not return Mac and iPhone");
    for (const row of deviceRows) {
      if (row.website_policy_domain_count !== 2) throw new SmokeError("Device policy proof count did not round-trip");
      if (row.website_policy_fingerprint !== devicePolicyFingerprint) throw new SmokeError("Device policy proof fingerprint did not round-trip");
      if (!row.website_policy_updated_at) throw new SmokeError("Device policy proof timestamp did not round-trip");
    }

    const updatedDevicePolicyFingerprint = "c".repeat(64);
    const deviceUpdateEvent = waitForEvent(
      primaryEvents,
      (event) =>
        event.table === "devices" &&
        event.payload.eventType === "UPDATE" &&
        event.payload.new?.device_id === `realtime-macos-${runID}` &&
        event.payload.new?.website_policy_fingerprint === updatedDevicePolicyFingerprint,
      "devices policy UPDATE"
    );

    const { error: deviceUpdateError } = await primaryWriter
      .from("devices")
      .update({
        website_policy_fingerprint: updatedDevicePolicyFingerprint,
        website_policy_updated_at: new Date().toISOString()
      })
      .eq("user_id", primaryUser.id)
      .eq("device_id", `realtime-macos-${runID}`);
    if (deviceUpdateError) throw new SmokeError(`Device policy update failed: ${deviceUpdateError.message}`);
    await deviceUpdateEvent;

    await primaryListener.removeChannel(primaryChannel);
    await otherListener.removeChannel(otherChannel);
    primaryChannel = undefined;
    otherChannel = undefined;
    primaryListener.realtime.disconnect();
    primaryWriter.realtime.disconnect();
    otherListener.realtime.disconnect();

    for (const user of users.toReversed()) {
      await cleanupUser(adminClient, user);
    }
    await verifyCleanup(adminClient, runID, primaryUser, smokeDomain);
    users.length = 0;

    console.log(
      "Live Supabase realtime smoke passed: subscribed as a temporary user, received blocked_websites INSERT, timer_states INSERT/UPDATE with selected mode metadata and active website policy snapshot delivery/clearing, focus_modes INSERT, focus_schedules INSERT, user_settings INSERT/UPDATE, user_stats INSERT, and devices INSERT/UPDATE events with website policy fingerprints, confirmed another user did not receive private website or device events, and verified cleanup."
    );
  } finally {
    if (primaryListener && primaryChannel) {
      await primaryListener.removeChannel(primaryChannel).catch(() => {});
    }

    if (otherListener && otherChannel) {
      await otherListener.removeChannel(otherChannel).catch(() => {});
    }

    primaryListener?.realtime.disconnect();
    primaryWriter?.realtime.disconnect();
    otherListener?.realtime.disconnect();
    adminClient.realtime.disconnect();
    anonClient.realtime.disconnect();

    for (const user of users.toReversed()) {
      await cleanupUser(adminClient, user);
    }
  }
}

run().catch((error) => {
  console.error(`Live Supabase realtime smoke failed: ${error.message}`);
  process.exit(1);
});
