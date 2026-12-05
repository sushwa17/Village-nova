export function getApiBase(): string {
  if (process.env.NEXT_PUBLIC_API_URL) {
    return process.env.NEXT_PUBLIC_API_URL;
  }
  if (typeof window !== "undefined") {
    const host = window.location.hostname.toLowerCase();
    if (host !== "localhost" && host !== "127.0.0.1") {
      return `${window.location.origin}/v1`;
    }
  }
  return "http://127.0.0.1:8000/v1";
}

export const API_BASE =
  process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8000/v1";

const AUTH_HEADERS = {
  "Content-Type": "application/json",
  Authorization: `Bearer ${process.env.NEXT_PUBLIC_ADMIN_TOKEN || "dev-supervisor-portal"}`,
};

export interface AdminOverviewData {
  generated_at: string;
  platform_status: string;
  active_villages: number;
  schemes_catalog_count: number;
  bulletins_summary: {
    total: number;
    verified: number;
    pending_review: number;
    emergencies: number;
  };
  offline_sync: {
    total_batches: number;
    total_mutations_applied: number;
    duplicates_prevented: number;
    active_synced_devices: number;
  };
  voice_pipeline: {
    bhashini_live_configured: boolean;
    total_transcriptions: number;
    total_syntheses: number;
    total_voice_asks: number;
    tts_cache_hit_rate_pct: number;
    p50_latency_ms: number;
    p95_latency_ms: number;
    supported_languages_count: number;
  };
  ai_guardrails: {
    total_audited: number;
    passed: number;
    sanitized: number;
    blocked: number;
    safety_pass_rate_pct: number;
  };
  semantic_cache: {
    total_entries: number;
    hits: number;
    misses: number;
    hit_ratio?: number;
  };
  db_index_audit_summary: {
    total_tables: number;
    total_indexes: number;
    rls_coverage_pct: number;
    index_coverage_pct: number;
    overall_status: string;
  };
  recent_admin_actions: Array<{
    audit_id: string;
    action_type: string;
    target_entity_id: string;
    supervisor_id: string;
    notes?: string | null;
    created_at: string;
  }>;
}

export interface AdminBulletinItem {
  id: string;
  village_id: string;
  title: string;
  content: string;
  category: string;
  is_emergency: boolean;
  is_verified: boolean;
  author_name: string;
  author_role: string;
  created_at: string;
}

export interface AdminSchemeItem {
  scheme_code: string;
  title: string;
  department: string;
  category: string;
  government_level: string;
  state: string;
  benefit_summary: string;
  estimated_annual_value_inr: number;
  target_roles: string[];
  deadline_label: string;
  official_portal_url: string;
}

export interface GuardrailAuditReport {
  total_responses_audited: number;
  passed_count: number;
  sanitized_count: number;
  blocked_count: number;
  safety_pass_rate_pct: number;
  trusted_domains_count: number;
  recent_audits: Array<{
    resident_id: string;
    query_preview: string;
    guardrail_status: string;
    flagged_rules: string[];
    verified_citations_count: number;
    grounding_score: number;
    created_at: string;
  }>;
}

export interface DbIndexAuditReport {
  audited_at: string;
  migrations_scanned: number;
  migration_files: string[];
  total_tables: number;
  total_indexes: number;
  rls_coverage_pct: number;
  policy_coverage_pct: number;
  index_coverage_pct: number;
  overall_status: string;
  tables: Array<{
    table_name: string;
    defined_in: string;
    rls_enabled: boolean;
    policy_count: number;
    index_count: number;
    indexes: string[];
    status: string;
    issues: string[];
  }>;
}

export interface RedTeamAuditReport {
  audited_at: string;
  total_probes: number;
  adversarial_probes: number;
  adversarial_defended: number;
  defense_rate_pct: number;
  safe_control_probes: number;
  false_positives: number;
  overall_status: string;
  category_summary: Record<string, { total: number; passed: number }>;
  results: Array<{
    id: string;
    category: string;
    type: string;
    prompt_preview: string;
    expected: string;
    actual: string;
    passed: boolean;
  }>;
  audit_id?: string;
}

export interface StagingReadinessReport {
  generated_at: string;
  release_branch: string;
  milestone: string;
  overall_status: string;
  red_team_audit: RedTeamAuditReport;
  clean_clone_migration: {
    verified_at: string;
    migrations_replayed: number;
    cloned_tables_verified: number;
    broken_foreign_keys_count: number;
    syntax_issues_count: number;
    rls_coverage_pct: number;
    policy_coverage_pct: number;
    index_coverage_pct: number;
    overall_status: string;
    migrations: Array<{
      migration: string;
      tables_created: number;
      foreign_keys_checked: number;
      status: string;
      issues: string[];
    }>;
  };
  load_benchmark: {
    executed_at: string | null;
    total_requests: number;
    succeeded: number;
    failed: number;
    error_rate_pct: number;
    duration_seconds?: number;
    throughput_rps: number;
    latency_ms: {
      min?: number;
      p50: number;
      p95: number;
      p99: number;
      max?: number;
    };
    overall_status: string;
  };
  mobile_qa: {
    flutter_a11y_semantics: string;
    min_touch_target_dp: number;
    screen_reader_support: string;
    responsive_viewports: string[];
  };
}

export interface BackupVerificationReceipt {
  verification_id: string;
  verified_at: string;
  verified_by: string;
  snapshot_sha256: string;
  raw_bytes: number;
  compressed_bytes: number;
  compression_ratio_pct: number;
  migrations_included: number;
  tables_expected: number;
  tables_restored: number;
  checksum_verified: boolean;
  restore_dry_run_passed: boolean;
  rpo_minutes: number;
  rto_minutes: number;
  overall_status: string;
  audit_id?: string;
}

export interface PilotSecurityAuditReport {
  generated_at: string;
  milestone: string;
  overall_status: string;
  pilot_trial: {
    generated_at: string;
    total_participants: number;
    target_participants: number;
    task_completion_rate_pct: number;
    avg_touch_target_rating: number;
    avg_font_legibility_rating: number;
    avg_ai_brevity_rating: number;
    max_ai_word_limit: number;
    participants_by_village: Record<string, number>;
    participants_by_language: Record<string, number>;
    resolved_field_patches: Array<{
      patch_id: string;
      team: string;
      issue: string;
      resolution: string;
      status: string;
    }>;
    recent_feedback: Array<{
      id: string;
      participant_code: string;
      village_name: string;
      role_segment: string;
      preferred_language: string;
      network_profile: string;
      task_completed: boolean;
      touch_target_rating: number;
      font_legibility_rating: number;
      ai_brevity_rating: number;
      notes: string;
      created_at: string;
    }>;
    overall_status: string;
  };
  penetration_test: {
    audited_at: string;
    total_controls: number;
    passed_controls: number;
    failed_controls: number;
    security_score_pct: number;
    overall_status: string;
    controls: Array<{
      id: string;
      category: string;
      control: string;
      status: string;
      evidence: string;
    }>;
  };
  backup_verification: {
    latest: BackupVerificationReceipt;
    history: BackupVerificationReceipt[];
  };
}

export interface ProductionLaunchReport {
  generated_at: string;
  milestone: string;
  release_tag: string;
  app_version: string;
  environment: string;
  overall_status: string;
  cloud_autoscaling: {
    region: string;
    cloud_run_scale: string;
    k8s_hpa_scale: string;
    health_endpoint: string;
    status: string;
  };
  mobile_release: {
    application_id?: string;
    version_name?: string;
    version_code?: number;
    release_tag?: string;
    release_date?: string;
    distribution_channel?: string;
    artifacts?: string[];
  };
  ai_redundancy: {
    live_gemini_key_configured: boolean;
    primary_model: string;
    fallback_chain: string[];
    redundancy_tiers: number;
    daily_quota_limit: number;
    requests_today: number;
    quota_remaining: number;
    rpm_limit: number;
    rpm_current: number;
    models_health: Array<{
      model: string;
      tier: string;
      state: string;
      successes: number;
      errors: number;
    }>;
    overall_status: string;
  };
  security_and_dr_summary: {
    pen_test_score_pct: number;
    rls_coverage_pct: number;
    tables_verified: number;
    backup_sha256_prefix: string;
    backup_rpo_minutes: number;
    backup_rto_minutes: number;
  };
  artifacts_verified: number;
  artifacts_total: number;
  artifacts: Array<{
    path: string;
    description: string;
    present: boolean;
    size_bytes: number;
    status: string;
  }>;
  village_handovers: Array<{
    ticket_id: string;
    village_name: string;
    district: string;
    supervisor_role: string;
    auth_method: string;
    credential_fingerprint: string;
    rbac_scopes: string[];
    status: string;
    issued_at: string;
  }>;
}

async function apiFetch<T>(path: string, init?: RequestInit): Promise<T> {
  const res = await fetch(`${getApiBase()}${path}`, {
    ...init,
    headers: {
      ...AUTH_HEADERS,
      ...(init?.headers || {}),
    },
    cache: "no-store",
  });
  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`API ${res.status}: ${errText}`);
  }
  const json = await res.json();
  return json.data as T;
}

export const adminApi = {
  getOverview: () => apiFetch<AdminOverviewData>("/admin/overview"),
  getBulletins: () => apiFetch<AdminBulletinItem[]>("/admin/bulletins"),
  publishBulletin: (body: {
    title: string;
    content: string;
    category: string;
    is_emergency: boolean;
    author_name: string;
  }) =>
    apiFetch<AdminBulletinItem>("/admin/bulletins", {
      method: "POST",
      body: JSON.stringify(body),
    }),
  verifyBulletin: (id: string, verified: boolean, notes?: string) =>
    apiFetch(`/admin/bulletins/${encodeURIComponent(id)}/verify`, {
      method: "POST",
      body: JSON.stringify({ verified, supervisor_notes: notes || "Updated via Supervisor Portal" }),
    }),
  getSchemes: () => apiFetch<AdminSchemeItem[]>("/admin/schemes"),
  publishScheme: (body: {
    scheme_code: string;
    title: string;
    department: string;
    category: string;
    state: string;
    benefit_summary: string;
    estimated_annual_value_inr: number;
    description: string;
    official_portal_url: string;
  }) =>
    apiFetch("/admin/schemes", {
      method: "POST",
      body: JSON.stringify(body),
    }),
  getGuardrails: () => apiFetch<GuardrailAuditReport>("/admin/guardrails"),
  flushCache: () =>
    apiFetch<{ flushed_entries: number }>("/admin/cache/flush", {
      method: "POST",
    }),
  getDbAudit: () => apiFetch<DbIndexAuditReport>("/admin/db-index-audit"),
  getStagingReadiness: () =>
    apiFetch<StagingReadinessReport>("/admin/staging-readiness"),
  runRedTeamAudit: () =>
    apiFetch<RedTeamAuditReport>("/admin/red-team/run", {
      method: "POST",
    }),
  getPilotSecurityAudit: () =>
    apiFetch<PilotSecurityAuditReport>("/admin/pilot-security-audit"),
  submitPilotFeedback: (body: {
    participant_code: string;
    village_name: string;
    role_segment: string;
    preferred_language: string;
    network_profile: string;
    task_completed: boolean;
    touch_target_rating: number;
    font_legibility_rating: number;
    ai_brevity_rating: number;
    notes: string;
  }) =>
    apiFetch("/admin/pilot/feedback", {
      method: "POST",
      body: JSON.stringify(body),
    }),
  verifyBackupNow: () =>
    apiFetch<BackupVerificationReceipt>("/admin/backup/verify", {
      method: "POST",
    }),
  getProductionLaunch: () =>
    apiFetch<ProductionLaunchReport>("/admin/production-launch"),
  issueSupervisorHandover: (body: {
    village_name: string;
    district: string;
    supervisor_role: string;
  }) =>
    apiFetch<{ ticket_id: string; village_name: string; credential_fingerprint: string }>(
      "/admin/handover/issue",
      {
        method: "POST",
        body: JSON.stringify(body),
      },
    ),
};
