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

async function apiFetch<T>(path: string, init?: RequestInit): Promise<T> {
  const res = await fetch(`${API_BASE}${path}`, {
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
};
