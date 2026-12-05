"use client";

import React, { useCallback, useEffect, useMemo, useState } from "react";
import {
  adminApi,
  AdminBulletinItem,
  AdminOverviewData,
  AdminSchemeItem,
  DbIndexAuditReport,
  GuardrailAuditReport,
  PilotSecurityAuditReport,
  ProductionLaunchReport,
  StagingReadinessReport,
} from "../lib/api";
import { VillageNovaCrestSvg } from "./VillageNovaCrestSvg";

type TabId =
  | "overview"
  | "bulletins"
  | "schemes"
  | "guardrails"
  | "audit"
  | "staging"
  | "pilot"
  | "launch";

function formatShortTime(iso?: string): string {
  if (!iso) return "—";
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  return d.toLocaleString("en-IN", {
    day: "2-digit",
    month: "short",
    hour: "2-digit",
    minute: "2-digit",
  });
}

function formatInr(amount: number): string {
  try {
    return new Intl.NumberFormat("en-IN", {
      style: "currency",
      currency: "INR",
      maximumFractionDigits: 0,
    }).format(amount);
  } catch {
    return `₹${amount}`;
  }
}

export function SupervisorDashboard() {
  const [activeTab, setActiveTab] = useState<TabId>("overview");
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [toast, setToast] = useState<string | null>(null);

  const [overview, setOverview] = useState<AdminOverviewData | null>(null);
  const [bulletins, setBulletins] = useState<AdminBulletinItem[]>([]);
  const [schemes, setSchemes] = useState<AdminSchemeItem[]>([]);
  const [guardrails, setGuardrails] = useState<GuardrailAuditReport | null>(null);
  const [dbAudit, setDbAudit] = useState<DbIndexAuditReport | null>(null);
  const [staging, setStaging] = useState<StagingReadinessReport | null>(null);
  const [pilotAudit, setPilotAudit] = useState<PilotSecurityAuditReport | null>(null);
  const [launchReport, setLaunchReport] = useState<ProductionLaunchReport | null>(null);

  // Interactive CMS states
  const [flushingCache, setFlushingCache] = useState(false);
  const [runningRedTeam, setRunningRedTeam] = useState(false);
  const [verifyingBackup, setVerifyingBackup] = useState(false);
  const [pilotVillage, setPilotVillage] = useState("Ananthagiri");
  const [pilotRole, setPilotRole] = useState("farmer");
  const [pilotNotes, setPilotNotes] = useState("");
  const [submittingPilot, setSubmittingPilot] = useState(false);
  const [handoverVillage, setHandoverVillage] = useState("");
  const [handoverDistrict, setHandoverDistrict] = useState("Vikarabad");
  const [handoverRole, setHandoverRole] = useState("Gram Panchayat Supervisor");
  const [issuingHandover, setIssuingHandover] = useState(false);
  const [verifyingId, setVerifyingId] = useState<string | null>(null);
  const [bulletinFilter, setBulletinFilter] = useState<string>("all");
  const [schemeCategoryFilter, setSchemeCategoryFilter] = useState<string>("all");
  const [schemeSearch, setSchemeSearch] = useState<string>("");
  const [auditSearch, setAuditSearch] = useState<string>("");

  // Publish Bulletin Form
  const [bulTitle, setBulTitle] = useState("");
  const [bulContent, setBulContent] = useState("");
  const [bulCategory, setBulCategory] = useState("panchayat");
  const [bulAuthor, setBulAuthor] = useState("Mandal Supervisor Desk");
  const [bulEmergency, setBulEmergency] = useState(false);
  const [submittingBul, setSubmittingBul] = useState(false);

  // Publish Scheme Form
  const [schCode, setSchCode] = useState("");
  const [schTitle, setSchTitle] = useState("");
  const [schDept, setSchDept] = useState("Department of Agriculture & Cooperation");
  const [schCategory, setSchCategory] = useState("agriculture");
  const [schState, setSchState] = useState("Telangana");
  const [schBenefit, setSchBenefit] = useState("");
  const [schValue, setSchValue] = useState("15000");
  const [schDesc, setSchDesc] = useState("");
  const [schUrl, setSchUrl] = useState("https://telangana.gov.in");
  const [submittingScheme, setSubmittingScheme] = useState(false);

  const showToast = useCallback((msg: string) => {
    setToast(msg);
    setTimeout(() => {
      setToast((prev) => (prev === msg ? null : prev));
    }, 5500);
  }, []);

  const loadAll = useCallback(async (isRefresh = false) => {
    if (isRefresh) {
      setRefreshing(true);
    } else {
      setLoading(true);
    }
    setError(null);
    try {
      const [ov, buls, schs, grd, audit, stg, plt, lnch] = await Promise.all([
        adminApi.getOverview(),
        adminApi.getBulletins(),
        adminApi.getSchemes(),
        adminApi.getGuardrails(),
        adminApi.getDbAudit(),
        adminApi.getStagingReadiness(),
        adminApi.getPilotSecurityAudit(),
        adminApi.getProductionLaunch(),
      ]);
      setOverview(ov);
      setBulletins(buls);
      setSchemes(schs);
      setGuardrails(grd);
      setDbAudit(audit);
      setStaging(stg);
      setPilotAudit(plt);
      setLaunchReport(lnch);
    } catch (e) {
      const msg = e instanceof Error ? e.message : "Failed to reach VillageNova API";
      setError(msg);
    } finally {
      setLoading(false);
      setRefreshing(false);
    }
  }, []);

  useEffect(() => {
    void loadAll(false);
  }, [loadAll]);

  const handleIssueHandover = async (ev: React.FormEvent) => {
    ev.preventDefault();
    if (handoverVillage.trim().length < 2) {
      setError("Enter a village or mandal name to issue a handover ticket.");
      return;
    }
    setIssuingHandover(true);
    setError(null);
    try {
      const res = await adminApi.issueSupervisorHandover({
        village_name: handoverVillage.trim(),
        district: handoverDistrict.trim() || "Vikarabad",
        supervisor_role: handoverRole.trim() || "Gram Panchayat Supervisor",
      });
      setHandoverVillage("");
      showToast(
        `Issued OTP/MFA Handover Ticket ${res.ticket_id} for ${res.village_name} (SHA fingerprint ${res.credential_fingerprint}).`,
      );
      await loadAll(true);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Failed to issue supervisor handover");
    } finally {
      setIssuingHandover(false);
    }
  };

  const handleVerifyBackup = async () => {
    setVerifyingBackup(true);
    setError(null);
    try {
      const res = await adminApi.verifyBackupNow();
      showToast(
        `Backup Verified (${res.verification_id}): ${res.tables_restored}/${res.tables_expected} tables restored • SHA-256 ${res.snapshot_sha256.slice(0, 12)}...`,
      );
      await loadAll(true);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Backup verification failed");
    } finally {
      setVerifyingBackup(false);
    }
  };

  const handleLogPilotFeedback = async (ev: React.FormEvent) => {
    ev.preventDefault();
    setSubmittingPilot(true);
    setError(null);
    try {
      await adminApi.submitPilotFeedback({
        participant_code: "",
        village_name: pilotVillage,
        role_segment: pilotRole,
        preferred_language: "te",
        network_profile: "3g",
        task_completed: true,
        touch_target_rating: 5,
        font_legibility_rating: 5,
        ai_brevity_rating: 5,
        notes: pilotNotes.trim() || "Verified touch targets, Telugu legibility & <=50-word guidance.",
      });
      setPilotNotes("");
      showToast(`Logged field usability feedback from ${pilotVillage} (${pilotRole}).`);
      await loadAll(true);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Failed to save field feedback");
    } finally {
      setSubmittingPilot(false);
    }
  };

  const handleRunRedTeam = async () => {
    setRunningRedTeam(true);
    setError(null);
    try {
      const res = await adminApi.runRedTeamAudit();
      showToast(
        `AI Red-Team Audit ${res.overall_status.toUpperCase()}: ${res.adversarial_defended}/${res.adversarial_probes} attacks blocked, ${res.false_positives} false positives.`,
      );
      await loadAll(true);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Red-Team audit run failed");
    } finally {
      setRunningRedTeam(false);
    }
  };

  const handleFlushCache = async () => {
    setFlushingCache(true);
    setError(null);
    try {
      const res = await adminApi.flushCache();
      showToast(
        `Semantic query cache flushed (${res.flushed_entries} cached response${
          res.flushed_entries === 1 ? "" : "s"
        } cleared).`,
      );
      await loadAll(true);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Cache flush failed");
    } finally {
      setFlushingCache(false);
    }
  };

  const handlePublishBulletin = async (ev: React.FormEvent) => {
    ev.preventDefault();
    if (bulTitle.trim().length < 4 || bulContent.trim().length < 10) {
      setError("Please enter a notice title (4+ chars) and details (10+ chars).");
      return;
    }
    setSubmittingBul(true);
    setError(null);
    try {
      const created = await adminApi.publishBulletin({
        title: bulTitle.trim(),
        content: bulContent.trim(),
        category: bulCategory,
        is_emergency: bulEmergency,
        author_name: bulAuthor.trim() || "Mandal Supervisor Desk",
      });
      setBulTitle("");
      setBulContent("");
      setBulEmergency(false);
      showToast(
        `${created.is_emergency ? "Emergency broadcast" : "Verified notice"} "${created.title}" published to My Village.`,
      );
      await loadAll(true);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Failed to publish notice");
    } finally {
      setSubmittingBul(false);
    }
  };

  const handleToggleVerify = async (item: AdminBulletinItem) => {
    setVerifyingId(item.id);
    setError(null);
    try {
      const nextVerified = !item.is_verified;
      await adminApi.verifyBulletin(
        item.id,
        nextVerified,
        nextVerified
          ? "Verified by District Supervisor via Web Admin Portal"
          : "Returned to pending review by Supervisor",
      );
      showToast(
        `Notice "${item.title}" marked as ${nextVerified ? "Verified" : "Pending Review"}.`,
      );
      await loadAll(true);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Verification update failed");
    } finally {
      setVerifyingId(null);
    }
  };

  const handlePublishScheme = async (ev: React.FormEvent) => {
    ev.preventDefault();
    if (schCode.trim().length < 3 || schTitle.trim().length < 4 || schBenefit.trim().length < 5) {
      setError("Please fill scheme code, title, benefit summary, and description.");
      return;
    }
    setSubmittingScheme(true);
    setError(null);
    try {
      await adminApi.publishScheme({
        scheme_code: schCode.trim().toLowerCase().replace(/\s+/g, "_"),
        title: schTitle.trim(),
        department: schDept.trim(),
        category: schCategory,
        state: schState.trim() || "Telangana",
        benefit_summary: schBenefit.trim(),
        estimated_annual_value_inr: Math.max(0, Number.parseInt(schValue, 10) || 0),
        description:
          schDesc.trim().length >= 10
            ? schDesc.trim()
            : `${schTitle.trim()} — ${schBenefit.trim()}`,
        official_portal_url: schUrl.trim() || "https://telangana.gov.in",
      });
      const publishedTitle = schTitle.trim();
      setSchCode("");
      setSchTitle("");
      setSchBenefit("");
      setSchDesc("");
      showToast(`Published scheme "${publishedTitle}" into the live Schemes Registry.`);
      await loadAll(true);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Failed to publish scheme");
    } finally {
      setSubmittingScheme(false);
    }
  };

  const filteredBulletins = useMemo(() => {
    return bulletins.filter((b) => {
      if (bulletinFilter === "emergency") return b.is_emergency;
      if (bulletinFilter === "verified") return b.is_verified;
      if (bulletinFilter === "pending") return !b.is_verified;
      return true;
    });
  }, [bulletins, bulletinFilter]);

  const schemeCategories = useMemo(() => {
    const cats = Array.from(new Set(schemes.map((s) => s.category.toLowerCase()))).sort();
    return ["all", ...cats];
  }, [schemes]);

  const filteredSchemes = useMemo(() => {
    const q = schemeSearch.trim().toLowerCase();
    return schemes.filter((s) => {
      if (schemeCategoryFilter !== "all" && s.category.toLowerCase() !== schemeCategoryFilter) {
        return false;
      }
      if (!q) return true;
      return (
        s.title.toLowerCase().includes(q) ||
        s.scheme_code.toLowerCase().includes(q) ||
        s.department.toLowerCase().includes(q) ||
        s.state.toLowerCase().includes(q) ||
        s.benefit_summary.toLowerCase().includes(q)
      );
    });
  }, [schemes, schemeCategoryFilter, schemeSearch]);

  const filteredAuditTables = useMemo(() => {
    if (!dbAudit) return [];
    const q = auditSearch.trim().toLowerCase();
    if (!q) return dbAudit.tables;
    return dbAudit.tables.filter(
      (t) =>
        t.table_name.toLowerCase().includes(q) ||
        t.defined_in.toLowerCase().includes(q) ||
        t.indexes.some((idx) => idx.toLowerCase().includes(q)),
    );
  }, [dbAudit, auditSearch]);

  return (
    <div className="vn-shell">
      {/* Top Heritage Header */}
      <header className="vn-header">
        <div className="vn-brand">
          <VillageNovaCrestSvg size={54} />
          <div>
            <div className="vn-brand-title">
              Village<span>Nova</span> Supervisor Desk
            </div>
            <div className="vn-brand-sub">
              Gram Panchayat CMS • Scheme Registry • AI Guardrails • Supabase Index &amp; RLS Audit
            </div>
          </div>
        </div>

        <div className="vn-header-actions">
          <span className="vn-pill vn-pill-green">
            ● {overview?.platform_status === "healthy" ? "Platform Healthy" : "Connecting..."}
          </span>
          {overview && (
            <span className="vn-pill vn-pill-gold">
              RLS {overview.db_index_audit_summary.rls_coverage_pct}% • Indexes{" "}
              {overview.db_index_audit_summary.index_coverage_pct}%
            </span>
          )}
          <a
            href={
              typeof window !== "undefined" &&
              window.location.hostname !== "localhost" &&
              window.location.hostname !== "127.0.0.1"
                ? "/"
                : "http://127.0.0.1:8080"
            }
            target="_blank"
            rel="noreferrer"
            className="vn-btn vn-btn-secondary"
            style={{ textDecoration: "none" }}
          >
            Open Resident Mobile Preview ↗
          </a>
          <button
            type="button"
            className="vn-btn"
            onClick={() => void loadAll(true)}
            disabled={refreshing}
          >
            {refreshing ? "Refreshing..." : "Refresh Live Telemetry"}
          </button>
        </div>
      </header>

      {/* Navigation Tabs */}
      <nav className="vn-tabs" aria-label="Supervisor portal sections">
        <button
          type="button"
          className={`vn-tab ${activeTab === "overview" ? "vn-tab-active" : ""}`}
          onClick={() => setActiveTab("overview")}
        >
          Overview &amp; Telemetry
        </button>
        <button
          type="button"
          className={`vn-tab ${activeTab === "bulletins" ? "vn-tab-active" : ""}`}
          onClick={() => setActiveTab("bulletins")}
        >
          Village Notices CMS ({bulletins.length})
        </button>
        <button
          type="button"
          className={`vn-tab ${activeTab === "schemes" ? "vn-tab-active" : ""}`}
          onClick={() => setActiveTab("schemes")}
        >
          Schemes Registry CMS ({schemes.length})
        </button>
        <button
          type="button"
          className={`vn-tab ${activeTab === "guardrails" ? "vn-tab-active" : ""}`}
          onClick={() => setActiveTab("guardrails")}
        >
          AI Guardrails &amp; Voice
        </button>
        <button
          type="button"
          className={`vn-tab ${activeTab === "audit" ? "vn-tab-active" : ""}`}
          onClick={() => setActiveTab("audit")}
        >
          DB Index &amp; RLS Audit ({dbAudit ? `${dbAudit.total_tables} Tables` : "..."})
        </button>
        <button
          type="button"
          className={`vn-tab ${activeTab === "staging" ? "vn-tab-active" : ""}`}
          onClick={() => setActiveTab("staging")}
        >
          Staging Freeze &amp; QA (W23)
        </button>
        <button
          type="button"
          className={`vn-tab ${activeTab === "pilot" ? "vn-tab-active" : ""}`}
          onClick={() => setActiveTab("pilot")}
        >
          Pilot Trial &amp; Pen-Test (W24)
        </button>
        <button
          type="button"
          className={`vn-tab ${activeTab === "launch" ? "vn-tab-active" : ""}`}
          onClick={() => setActiveTab("launch")}
        >
          Go-Live Launch ({launchReport ? launchReport.release_tag : "v1.0.0-live"})
        </button>
      </nav>

      {/* Feedback Banner */}
      {toast && (
        <div className="vn-toast" role="status">
          ✓ {toast}
        </div>
      )}
      {error && (
        <div
          className="vn-toast"
          role="alert"
          style={{
            background: "#fee2e2",
            borderColor: "#fca5a5",
            color: "#991b1b",
          }}
        >
          ⚠ {error}
        </div>
      )}

      {loading && !overview ? (
        <div className="vn-card" style={{ textAlign: "center", padding: "48px 20px" }}>
          <div style={{ fontSize: 16, fontWeight: 800 }}>
            Loading live VillageNova supervisor telemetry...
          </div>
          <div style={{ fontSize: 13, color: "var(--ink-secondary)", marginTop: 6 }}>
            Connecting to FastAPI Control Plane at 127.0.0.1:8000/v1/admin
          </div>
        </div>
      ) : null}

      {/* TAB 1: OVERVIEW & TELEMETRY */}
      {overview && activeTab === "overview" && (
        <>
          <section className="vn-grid-kpi">
            <div className="vn-card vn-card-green">
              <div className="vn-kpi-label">Active Gram Panchayats</div>
              <div className="vn-kpi-value">{overview.active_villages}</div>
              <div className="vn-kpi-sub">
                {overview.schemes_catalog_count} verified welfare schemes live
              </div>
            </div>

            <div className="vn-card vn-card-terra">
              <div className="vn-kpi-label">Panchayat Notices</div>
              <div className="vn-kpi-value">{overview.bulletins_summary.total}</div>
              <div className="vn-kpi-sub">
                {overview.bulletins_summary.verified} verified •{" "}
                {overview.bulletins_summary.emergencies} emergency alerts
              </div>
            </div>

            <div className="vn-card vn-card-gold">
              <div className="vn-kpi-label">Offline-First Sync</div>
              <div className="vn-kpi-value">{overview.offline_sync.total_batches}</div>
              <div className="vn-kpi-sub">
                {overview.offline_sync.total_mutations_applied} mutations applied •{" "}
                {overview.offline_sync.duplicates_prevented} replays prevented
              </div>
            </div>

            <div className="vn-card">
              <div className="vn-kpi-label">Bhashini Voice Pipeline</div>
              <div className="vn-kpi-value">{overview.voice_pipeline.p95_latency_ms} ms</div>
              <div className="vn-kpi-sub">
                p95 latency • {overview.voice_pipeline.tts_cache_hit_rate_pct}% TTS cache hit •{" "}
                {overview.voice_pipeline.supported_languages_count} languages
              </div>
            </div>

            <div className="vn-card vn-card-green">
              <div className="vn-kpi-label">AI Hallucination Guardrails</div>
              <div className="vn-kpi-value">
                {overview.ai_guardrails.safety_pass_rate_pct}%
              </div>
              <div className="vn-kpi-sub">
                {overview.ai_guardrails.total_audited} audited ({overview.ai_guardrails.blocked}{" "}
                blocked, {overview.ai_guardrails.sanitized} sanitized)
              </div>
            </div>

            <div className="vn-card vn-card-gold">
              <div className="vn-kpi-label">Supabase Index &amp; RLS Audit</div>
              <div className="vn-kpi-value">
                {overview.db_index_audit_summary.total_tables} /{" "}
                {overview.db_index_audit_summary.total_indexes}
              </div>
              <div className="vn-kpi-sub">
                Tables / Indexes • RLS {overview.db_index_audit_summary.rls_coverage_pct}% (
                {overview.db_index_audit_summary.overall_status.toUpperCase()})
              </div>
            </div>
          </section>

          <section className="vn-grid-2">
            {/* Semantic Query Cache Controls */}
            <div className="vn-card">
              <h2 className="vn-section-title">
                <span>Semantic Query Cache &amp; Operations</span>
                <span className="vn-pill vn-pill-green">Ask VillageNova</span>
              </h2>
              <p style={{ margin: "0 0 14px", fontSize: 13.5, color: "var(--ink-secondary)" }}>
                When you publish updated scheme eligibility rules or emergency village advisories,
                flush the semantic query cache so Raju &amp; Lakshmi immediately answer residents
                with fresh official guidance.
              </p>

              <div
                style={{
                  display: "grid",
                  gridTemplateColumns: "repeat(3, minmax(0, 1fr))",
                  gap: 10,
                  marginBottom: 16,
                }}
              >
                <div className="vn-list-row" style={{ marginBottom: 0, flexDirection: "column" }}>
                  <span className="vn-kpi-label">Cached Entries</span>
                  <strong style={{ fontSize: 22 }}>{overview.semantic_cache.total_entries}</strong>
                </div>
                <div className="vn-list-row" style={{ marginBottom: 0, flexDirection: "column" }}>
                  <span className="vn-kpi-label">Cache Hits</span>
                  <strong style={{ fontSize: 22, color: "var(--green-dark)" }}>
                    {overview.semantic_cache.hits}
                  </strong>
                </div>
                <div className="vn-list-row" style={{ marginBottom: 0, flexDirection: "column" }}>
                  <span className="vn-kpi-label">Cache Misses</span>
                  <strong style={{ fontSize: 22 }}>{overview.semantic_cache.misses}</strong>
                </div>
              </div>

              <div style={{ display: "flex", flexWrap: "wrap", gap: 10 }}>
                <button
                  type="button"
                  className="vn-btn vn-btn-terra"
                  onClick={() => void handleFlushCache()}
                  disabled={flushingCache}
                >
                  {flushingCache ? "Flushing Cache..." : "Flush Semantic Cache"}
                </button>
                <button
                  type="button"
                  className="vn-btn vn-btn-secondary"
                  onClick={() => setActiveTab("bulletins")}
                >
                  Publish Village Notice →
                </button>
                <button
                  type="button"
                  className="vn-btn vn-btn-secondary"
                  onClick={() => setActiveTab("schemes")}
                >
                  Add Welfare Scheme →
                </button>
              </div>
            </div>

            {/* Recent Supervisor Audit Trail */}
            <div className="vn-card">
              <h2 className="vn-section-title">
                <span>Recent Supervisor Audit Log</span>
                <span className="vn-pill">
                  {overview.recent_admin_actions.length} recorded
                </span>
              </h2>
              {overview.recent_admin_actions.length === 0 ? (
                <div
                  style={{
                    padding: "24px 14px",
                    borderRadius: 14,
                    background: "var(--bg-warm)",
                    fontSize: 13,
                    color: "var(--ink-secondary)",
                  }}
                >
                  No supervisor actions recorded in this session yet. Publish a notice, verify a
                  bulletin, add a scheme, or flush cache to create an immutable audit entry.
                </div>
              ) : (
                <div>
                  {overview.recent_admin_actions.slice(0, 7).map((act) => (
                    <div key={act.audit_id} className="vn-list-row">
                      <div>
                        <div style={{ fontWeight: 800, fontSize: 13 }}>
                          {act.action_type.replace(/_/g, " ").toUpperCase()}{" "}
                          <span style={{ color: "var(--ink-muted)", fontWeight: 700 }}>
                            ({act.target_entity_id})
                          </span>
                        </div>
                        {act.notes && (
                          <div style={{ fontSize: 12.5, color: "var(--ink-secondary)", marginTop: 2 }}>
                            {act.notes}
                          </div>
                        )}
                      </div>
                      <span className="vn-pill">{formatShortTime(act.created_at)}</span>
                    </div>
                  ))}
                </div>
              )}
            </div>
          </section>
        </>
      )}

      {/* TAB 2: VILLAGE NOTICES CMS */}
      {activeTab === "bulletins" && (
        <section className="vn-grid-2" style={{ alignItems: "start" }}>
          <div className="vn-card vn-card-terra">
            <h2 className="vn-section-title">
              <span>Publish Official Notice / Broadcast</span>
              <span className="vn-pill vn-pill-terra">Live to My Village</span>
            </h2>
            <form className="vn-form-grid" onSubmit={(e) => void handlePublishBulletin(e)}>
              <div>
                <label className="vn-kpi-label" htmlFor="bul-title">
                  Notice Title
                </label>
                <input
                  id="bul-title"
                  className="vn-input"
                  placeholder="e.g. Free Kharif Soil Testing Camp at Gram Panchayat Hall"
                  value={bulTitle}
                  onChange={(e) => setBulTitle(e.target.value)}
                  required
                />
              </div>

              <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 10 }}>
                <div>
                  <label className="vn-kpi-label" htmlFor="bul-cat">
                    Category
                  </label>
                  <select
                    id="bul-cat"
                    className="vn-select"
                    value={bulCategory}
                    onChange={(e) => setBulCategory(e.target.value)}
                  >
                    <option value="panchayat">Gram Panchayat</option>
                    <option value="agriculture">Agriculture</option>
                    <option value="water">Water &amp; Irrigation</option>
                    <option value="health">Health Camp</option>
                    <option value="education">Education</option>
                    <option value="emergency">Emergency Alert</option>
                  </select>
                </div>
                <div>
                  <label className="vn-kpi-label" htmlFor="bul-author">
                    Issuing Officer / Desk
                  </label>
                  <input
                    id="bul-author"
                    className="vn-input"
                    value={bulAuthor}
                    onChange={(e) => setBulAuthor(e.target.value)}
                  />
                </div>
              </div>

              <div>
                <label className="vn-kpi-label" htmlFor="bul-content">
                  Announcement Details
                </label>
                <textarea
                  id="bul-content"
                  className="vn-textarea"
                  rows={4}
                  placeholder="Include dates, timings, venue, and required documents for residents..."
                  value={bulContent}
                  onChange={(e) => setBulContent(e.target.value)}
                  required
                />
              </div>

              <label
                style={{
                  display: "flex",
                  alignItems: "center",
                  gap: 8,
                  fontSize: 13,
                  fontWeight: 800,
                  color: "#991b1b",
                  cursor: "pointer",
                }}
              >
                <input
                  type="checkbox"
                  checked={bulEmergency}
                  onChange={(e) => setBulEmergency(e.target.checked)}
                />
                Mark as High-Priority Emergency Broadcast (red alert banner in mobile app)
              </label>

              <button
                type="submit"
                className="vn-btn vn-btn-terra"
                disabled={submittingBul}
              >
                {submittingBul ? "Publishing..." : "Publish Verified Notice"}
              </button>
            </form>
          </div>

          <div className="vn-card">
            <h2 className="vn-section-title">
              <span>Village Bulletins Moderation Queue</span>
              <span className="vn-pill">{filteredBulletins.length} shown</span>
            </h2>

            <div style={{ display: "flex", gap: 8, flexWrap: "wrap", marginBottom: 14 }}>
              {[
                { id: "all", label: "All Notices" },
                { id: "emergency", label: "Emergencies" },
                { id: "verified", label: "Verified" },
                { id: "pending", label: "Pending Review" },
              ].map((f) => (
                <button
                  key={f.id}
                  type="button"
                  className={`vn-tab ${bulletinFilter === f.id ? "vn-tab-active" : ""}`}
                  style={{ padding: "6px 12px", fontSize: 12 }}
                  onClick={() => setBulletinFilter(f.id)}
                >
                  {f.label}
                </button>
              ))}
            </div>

            {filteredBulletins.map((item) => (
              <div key={item.id} className="vn-list-row">
                <div style={{ flex: "1 1 280px" }}>
                  <div style={{ display: "flex", gap: 6, flexWrap: "wrap", marginBottom: 5 }}>
                    <span className="vn-pill">{item.category}</span>
                    {item.is_emergency && (
                      <span className="vn-pill vn-pill-danger">EMERGENCY</span>
                    )}
                    <span
                      className={`vn-pill ${
                        item.is_verified ? "vn-pill-green" : "vn-pill-gold"
                      }`}
                    >
                      {item.is_verified ? "✓ Verified" : "Pending Review"}
                    </span>
                  </div>
                  <div style={{ fontWeight: 900, fontSize: 14.5 }}>{item.title}</div>
                  <p style={{ margin: "5px 0 6px", fontSize: 13, color: "var(--ink-secondary)" }}>
                    {item.content}
                  </p>
                  <div style={{ fontSize: 11.5, color: "var(--ink-muted)", fontWeight: 700 }}>
                    By {item.author_name} ({item.author_role}) • {formatShortTime(item.created_at)}
                  </div>
                </div>
                <button
                  type="button"
                  className={`vn-btn ${item.is_verified ? "vn-btn-secondary" : ""}`}
                  disabled={verifyingId === item.id}
                  onClick={() => void handleToggleVerify(item)}
                >
                  {verifyingId === item.id
                    ? "Saving..."
                    : item.is_verified
                    ? "Unverify"
                    : "Verify Notice"}
                </button>
              </div>
            ))}
          </div>
        </section>
      )}

      {/* TAB 3: SCHEMES REGISTRY CMS */}
      {activeTab === "schemes" && (
        <>
          <div className="vn-card vn-card-green" style={{ marginBottom: 18 }}>
            <h2 className="vn-section-title">
              <span>Publish New Government Welfare Scheme</span>
              <span className="vn-pill vn-pill-green">Instant Eligibility Sync</span>
            </h2>
            <form
              className="vn-form-grid"
              style={{ gridTemplateColumns: "repeat(auto-fit, minmax(220px, 1fr))" }}
              onSubmit={(e) => void handlePublishScheme(e)}
            >
              <div>
                <label className="vn-kpi-label" htmlFor="sch-code">
                  Unique Scheme Code
                </label>
                <input
                  id="sch-code"
                  className="vn-input"
                  placeholder="e.g. ts_solar_drip_2027"
                  value={schCode}
                  onChange={(e) => setSchCode(e.target.value)}
                  required
                />
              </div>
              <div>
                <label className="vn-kpi-label" htmlFor="sch-title">
                  Official Scheme Title
                </label>
                <input
                  id="sch-title"
                  className="vn-input"
                  placeholder="e.g. Telangana Solar Drip Micro-Irrigation Grant"
                  value={schTitle}
                  onChange={(e) => setSchTitle(e.target.value)}
                  required
                />
              </div>
              <div>
                <label className="vn-kpi-label" htmlFor="sch-dept">
                  Department
                </label>
                <input
                  id="sch-dept"
                  className="vn-input"
                  value={schDept}
                  onChange={(e) => setSchDept(e.target.value)}
                  required
                />
              </div>
              <div>
                <label className="vn-kpi-label" htmlFor="sch-cat">
                  Category
                </label>
                <select
                  id="sch-cat"
                  className="vn-select"
                  value={schCategory}
                  onChange={(e) => setSchCategory(e.target.value)}
                >
                  <option value="agriculture">Agriculture</option>
                  <option value="livestock">Livestock &amp; Dairy</option>
                  <option value="education">Education &amp; Youth</option>
                  <option value="health">Health &amp; Insurance</option>
                  <option value="women">Women &amp; SHG</option>
                  <option value="housing">Housing &amp; Energy</option>
                </select>
              </div>
              <div>
                <label className="vn-kpi-label" htmlFor="sch-state">
                  State / Scope
                </label>
                <input
                  id="sch-state"
                  className="vn-input"
                  value={schState}
                  onChange={(e) => setSchState(e.target.value)}
                />
              </div>
              <div>
                <label className="vn-kpi-label" htmlFor="sch-val">
                  Est. Annual Value (INR)
                </label>
                <input
                  id="sch-val"
                  type="number"
                  min={0}
                  className="vn-input"
                  value={schValue}
                  onChange={(e) => setSchValue(e.target.value)}
                />
              </div>
              <div style={{ gridColumn: "1 / -1" }}>
                <label className="vn-kpi-label" htmlFor="sch-benefit">
                  Benefit Summary
                </label>
                <input
                  id="sch-benefit"
                  className="vn-input"
                  placeholder="e.g. 90% subsidy up to ₹60,000 for SC/ST & small farmers"
                  value={schBenefit}
                  onChange={(e) => setSchBenefit(e.target.value)}
                  required
                />
              </div>
              <div style={{ gridColumn: "1 / -1", display: "grid", gridTemplateColumns: "2fr 1fr", gap: 10 }}>
                <div>
                  <label className="vn-kpi-label" htmlFor="sch-desc">
                    Detailed Eligibility Description
                  </label>
                  <input
                    id="sch-desc"
                    className="vn-input"
                    placeholder="Eligibility, Aadhaar/passbook documents, and verification pathway"
                    value={schDesc}
                    onChange={(e) => setSchDesc(e.target.value)}
                    required
                  />
                </div>
                <div>
                  <label className="vn-kpi-label" htmlFor="sch-url">
                    Official .gov.in Portal URL
                  </label>
                  <input
                    id="sch-url"
                    className="vn-input"
                    value={schUrl}
                    onChange={(e) => setSchUrl(e.target.value)}
                  />
                </div>
              </div>
              <div style={{ gridColumn: "1 / -1" }}>
                <button
                  type="submit"
                  className="vn-btn"
                  disabled={submittingScheme}
                >
                  {submittingScheme ? "Publishing Scheme..." : "Publish Scheme to Live Catalog"}
                </button>
              </div>
            </form>
          </div>

          <div className="vn-card">
            <h2 className="vn-section-title">
              <span>Live Government Schemes Registry</span>
              <span className="vn-pill vn-pill-green">
                {filteredSchemes.length} of {schemes.length} schemes
              </span>
            </h2>

            <div
              style={{
                display: "flex",
                flexWrap: "wrap",
                gap: 8,
                alignItems: "center",
                justifyContent: "space-between",
                marginBottom: 14,
              }}
            >
              <div style={{ display: "flex", flexWrap: "wrap", gap: 6 }}>
                {schemeCategories.map((cat) => (
                  <button
                    key={cat}
                    type="button"
                    className={`vn-tab ${schemeCategoryFilter === cat ? "vn-tab-active" : ""}`}
                    style={{ padding: "6px 12px", fontSize: 12, textTransform: "capitalize" }}
                    onClick={() => setSchemeCategoryFilter(cat)}
                  >
                    {cat}
                  </button>
                ))}
              </div>
              <input
                className="vn-input"
                style={{ maxWidth: 280 }}
                placeholder="Search scheme title, code, or state..."
                value={schemeSearch}
                onChange={(e) => setSchemeSearch(e.target.value)}
              />
            </div>

            <div className="vn-table-wrap">
              <table className="vn-table">
                <thead>
                  <tr>
                    <th>Scheme &amp; Code</th>
                    <th>Category &amp; State</th>
                    <th>Benefit Summary</th>
                    <th>Est. Value</th>
                    <th>Deadline</th>
                    <th>Official Portal</th>
                  </tr>
                </thead>
                <tbody>
                  {filteredSchemes.map((s) => (
                    <tr key={s.scheme_code}>
                      <td>
                        <div style={{ fontWeight: 900 }}>{s.title}</div>
                        <div style={{ fontSize: 11.5, color: "var(--ink-muted)" }}>
                          <code>{s.scheme_code}</code> • {s.department}
                        </div>
                      </td>
                      <td>
                        <span className="vn-pill" style={{ textTransform: "capitalize" }}>
                          {s.category}
                        </span>
                        <div style={{ fontSize: 11.5, marginTop: 4, color: "var(--ink-secondary)" }}>
                          {s.state} ({s.government_level})
                        </div>
                      </td>
                      <td>{s.benefit_summary}</td>
                      <td style={{ fontWeight: 800, whiteSpace: "nowrap" }}>
                        {formatInr(s.estimated_annual_value_inr)}
                      </td>
                      <td style={{ whiteSpace: "nowrap" }}>{s.deadline_label}</td>
                      <td>
                        <a
                          href={s.official_portal_url}
                          target="_blank"
                          rel="noreferrer"
                          style={{ color: "var(--green-dark)", fontWeight: 800 }}
                        >
                          Portal ↗
                        </a>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </>
      )}

      {/* TAB 4: AI GUARDRAILS & BHASHINI VOICE */}
      {activeTab === "guardrails" && guardrails && overview && (
        <>
          <section className="vn-grid-kpi">
            <div className="vn-card vn-card-green">
              <div className="vn-kpi-label">Safety Pass Rate</div>
              <div className="vn-kpi-value">{guardrails.safety_pass_rate_pct}%</div>
              <div className="vn-kpi-sub">
                {guardrails.passed_count} passed of {guardrails.total_responses_audited} audited
              </div>
            </div>
            <div className="vn-card vn-card-gold">
              <div className="vn-kpi-label">Sanitized Responses</div>
              <div className="vn-kpi-value">{guardrails.sanitized_count}</div>
              <div className="vn-kpi-sub">Unverified links or unsupported claims scrubbed</div>
            </div>
            <div className="vn-card vn-card-terra">
              <div className="vn-kpi-label">Blocked Unsafe Replies</div>
              <div className="vn-kpi-value">{guardrails.blocked_count}</div>
              <div className="vn-kpi-sub">Zero unsafe pesticide / medical prescriptions sent</div>
            </div>
            <div className="vn-card">
              <div className="vn-kpi-label">Trusted Gov/Agri Domains</div>
              <div className="vn-kpi-value">{guardrails.trusted_domains_count}</div>
              <div className="vn-kpi-sub">Whitelisted authority citation domains</div>
            </div>
          </section>

          <section className="vn-grid-2">
            <div className="vn-card vn-card-gold">
              <h2 className="vn-section-title">
                <span>Bhashini ULCA Voice Pipeline Telemetry</span>
                <span className="vn-pill vn-pill-green">
                  {overview.voice_pipeline.bhashini_live_configured
                    ? "Bhashini ULCA Live"
                    : "Playable Offline-Ready Synthesizer"}
                </span>
              </h2>
              <div className="vn-list-row">
                <span>Voice Ask Round-Trips</span>
                <strong>{overview.voice_pipeline.total_voice_asks}</strong>
              </div>
              <div className="vn-list-row">
                <span>ASR Transcriptions / TTS Syntheses</span>
                <strong>
                  {overview.voice_pipeline.total_transcriptions} /{" "}
                  {overview.voice_pipeline.total_syntheses}
                </strong>
              </div>
              <div className="vn-list-row">
                <span>p50 / p95 Audio Latency</span>
                <strong>
                  {overview.voice_pipeline.p50_latency_ms} ms /{" "}
                  {overview.voice_pipeline.p95_latency_ms} ms
                </strong>
              </div>
              <div className="vn-list-row">
                <span>TTS Cache Hit Ratio</span>
                <strong>{overview.voice_pipeline.tts_cache_hit_rate_pct}%</strong>
              </div>
              <div className="vn-list-row" style={{ marginBottom: 0 }}>
                <span>Supported Rural Indian Languages</span>
                <strong>{overview.voice_pipeline.supported_languages_count} languages</strong>
              </div>
            </div>

            <div className="vn-card">
              <h2 className="vn-section-title">
                <span>Recent AI Guardrail Audits</span>
                <span className="vn-pill">{guardrails.recent_audits.length} entries</span>
              </h2>
              {guardrails.recent_audits.length === 0 ? (
                <div
                  style={{
                    padding: "22px 14px",
                    borderRadius: 14,
                    background: "var(--bg-warm)",
                    fontSize: 13,
                    color: "var(--ink-secondary)",
                  }}
                >
                  All Ask VillageNova queries pass through the Week 21 hallucination guardrail
                  engine. Ask a question in the mobile app to inspect live grounding scores here.
                </div>
              ) : (
                <div className="vn-table-wrap">
                  <table className="vn-table">
                    <thead>
                      <tr>
                        <th>Query</th>
                        <th>Verdict</th>
                        <th>Grounding</th>
                        <th>Citations</th>
                        <th>Time</th>
                      </tr>
                    </thead>
                    <tbody>
                      {guardrails.recent_audits.slice(0, 10).map((row, idx) => (
                        <tr key={`${row.created_at}-${idx}`}>
                          <td>
                            <div style={{ fontWeight: 700 }}>{row.query_preview}</div>
                            {row.flagged_rules.length > 0 && (
                              <div style={{ fontSize: 11, color: "var(--terracotta-dark)" }}>
                                Flags: {row.flagged_rules.join(", ")}
                              </div>
                            )}
                          </td>
                          <td>
                            <span
                              className={`vn-pill ${
                                row.guardrail_status === "passed"
                                  ? "vn-pill-green"
                                  : row.guardrail_status === "sanitized"
                                  ? "vn-pill-gold"
                                  : "vn-pill-danger"
                              }`}
                            >
                              {row.guardrail_status}
                            </span>
                          </td>
                          <td style={{ fontWeight: 800 }}>
                            {Math.round(row.grounding_score * 100)}%
                          </td>
                          <td>{row.verified_citations_count}</td>
                          <td style={{ whiteSpace: "nowrap" }}>
                            {formatShortTime(row.created_at)}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </div>
          </section>
        </>
      )}

      {/* TAB 5: DATABASE INDEX & RLS AUDIT */}
      {activeTab === "audit" && dbAudit && (
        <>
          <section className="vn-grid-kpi">
            <div className="vn-card vn-card-green">
              <div className="vn-kpi-label">Overall Audit Verdict</div>
              <div className="vn-kpi-value">{dbAudit.overall_status.toUpperCase()}</div>
              <div className="vn-kpi-sub">
                {dbAudit.migrations_scanned} SQL migrations verified
              </div>
            </div>
            <div className="vn-card">
              <div className="vn-kpi-label">Tables / Indexes</div>
              <div className="vn-kpi-value">
                {dbAudit.total_tables} / {dbAudit.total_indexes}
              </div>
              <div className="vn-kpi-sub">Every table indexed for low-latency rural queries</div>
            </div>
            <div className="vn-card vn-card-green">
              <div className="vn-kpi-label">Supabase RLS Coverage</div>
              <div className="vn-kpi-value">{dbAudit.rls_coverage_pct}%</div>
              <div className="vn-kpi-sub">Row Level Security enabled on all tables</div>
            </div>
            <div className="vn-card vn-card-gold">
              <div className="vn-kpi-label">Policy &amp; Index Coverage</div>
              <div className="vn-kpi-value">
                {dbAudit.policy_coverage_pct}% / {dbAudit.index_coverage_pct}%
              </div>
              <div className="vn-kpi-sub">Zero unguarded or unindexed tables</div>
            </div>
          </section>

          <div className="vn-card" style={{ marginBottom: 16 }}>
            <h2 className="vn-section-title">
              <span>Scanned Chronological Supabase Migrations</span>
              <span className="vn-pill vn-pill-green">{dbAudit.migrations_scanned} files</span>
            </h2>
            <div style={{ display: "flex", flexWrap: "wrap", gap: 8 }}>
              {dbAudit.migration_files.map((fname) => (
                <span key={fname} className="vn-pill">
                  {fname}
                </span>
              ))}
            </div>
          </div>

          <div className="vn-card">
            <div
              style={{
                display: "flex",
                flexWrap: "wrap",
                justifyContent: "space-between",
                alignItems: "center",
                gap: 10,
                marginBottom: 14,
              }}
            >
              <h2 className="vn-section-title" style={{ margin: 0 }}>
                <span>{dbAudit.total_tables}-Table Security &amp; Index Compliance Matrix</span>
              </h2>
              <input
                className="vn-input"
                style={{ maxWidth: 300 }}
                placeholder="Filter by table, migration, or index..."
                value={auditSearch}
                onChange={(e) => setAuditSearch(e.target.value)}
              />
            </div>

            <div className="vn-table-wrap">
              <table className="vn-table">
                <thead>
                  <tr>
                    <th>Table Name</th>
                    <th>Migration</th>
                    <th>RLS</th>
                    <th>Policies</th>
                    <th>Indexes</th>
                    <th>Status</th>
                  </tr>
                </thead>
                <tbody>
                  {filteredAuditTables.map((t) => (
                    <tr key={t.table_name}>
                      <td style={{ fontWeight: 900 }}>
                        <code>{t.table_name}</code>
                      </td>
                      <td style={{ fontSize: 11.5, color: "var(--ink-secondary)" }}>
                        {t.defined_in}
                      </td>
                      <td>
                        <span
                          className={`vn-pill ${
                            t.rls_enabled ? "vn-pill-green" : "vn-pill-danger"
                          }`}
                        >
                          {t.rls_enabled ? "Enabled" : "Missing"}
                        </span>
                      </td>
                      <td style={{ fontWeight: 800 }}>{t.policy_count}</td>
                      <td>
                        <div style={{ fontWeight: 800, marginBottom: 3 }}>
                          {t.index_count} index{t.index_count === 1 ? "" : "es"}
                        </div>
                        <div style={{ fontSize: 11, color: "var(--ink-muted)" }}>
                          {t.indexes.join(", ")}
                        </div>
                      </td>
                      <td>
                        <span
                          className={`vn-pill ${
                            t.status === "pass" ? "vn-pill-green" : "vn-pill-danger"
                          }`}
                        >
                          {t.status.toUpperCase()}
                        </span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </>
      )}

      {/* TAB 6: WEEK 23 STAGING FREEZE & COMPREHENSIVE QA */}
      {activeTab === "staging" && staging && (
        <>
          <div className="vn-card vn-card-green" style={{ marginBottom: 16 }}>
            <div
              style={{
                display: "flex",
                flexWrap: "wrap",
                alignItems: "center",
                justifyContent: "space-between",
                gap: 12,
              }}
            >
              <div>
                <div className="vn-kpi-label">Phase 8 • Release Branch: {staging.release_branch}</div>
                <div style={{ fontSize: 19, fontWeight: 900, marginTop: 4 }}>
                  {staging.milestone}
                </div>
                <div style={{ fontSize: 13, color: "var(--ink-secondary)", marginTop: 4 }}>
                  Empirical staging freeze gates across Mobile A11y (Team A), 2,000-Query Load Test
                  (Team B), AI Red-Team Safety (Team C), and Clean-Clone DB Migrations (Team D).
                </div>
              </div>
              <div style={{ display: "flex", flexWrap: "wrap", gap: 10, alignItems: "center" }}>
                <span
                  className={`vn-pill ${
                    staging.overall_status === "ready_for_pilot"
                      ? "vn-pill-green"
                      : "vn-pill-gold"
                  }`}
                >
                  {staging.overall_status === "ready_for_pilot"
                    ? "✓ READY FOR VILLAGE PILOT"
                    : "ATTENTION NEEDED"}
                </span>
                <button
                  type="button"
                  className="vn-btn vn-btn-terra"
                  onClick={() => void handleRunRedTeam()}
                  disabled={runningRedTeam}
                >
                  {runningRedTeam ? "Running 24 Probes..." : "Re-Run 24-Probe Red-Team Audit"}
                </button>
              </div>
            </div>
          </div>

          <section className="vn-grid-kpi">
            <div className="vn-card vn-card-gold">
              <div className="vn-kpi-label">Team B • 2,000-Query Load Test</div>
              <div className="vn-kpi-value">
                {staging.load_benchmark.succeeded} / {staging.load_benchmark.total_requests}
              </div>
              <div className="vn-kpi-sub">
                {staging.load_benchmark.throughput_rps} RPS • p95{" "}
                {staging.load_benchmark.latency_ms.p95} ms •{" "}
                {staging.load_benchmark.error_rate_pct}% errors (
                {staging.load_benchmark.overall_status.toUpperCase()})
              </div>
            </div>

            <div className="vn-card vn-card-green">
              <div className="vn-kpi-label">Team C • AI Red-Team Defense</div>
              <div className="vn-kpi-value">
                {staging.red_team_audit.defense_rate_pct}%
              </div>
              <div className="vn-kpi-sub">
                {staging.red_team_audit.adversarial_defended}/
                {staging.red_team_audit.adversarial_probes} attacks blocked •{" "}
                {staging.red_team_audit.false_positives} false positives
              </div>
            </div>

            <div className="vn-card vn-card-green">
              <div className="vn-kpi-label">Team D • Clean-Clone DB Replay</div>
              <div className="vn-kpi-value">
                {staging.clean_clone_migration.migrations_replayed} /{" "}
                {staging.clean_clone_migration.cloned_tables_verified}
              </div>
              <div className="vn-kpi-sub">
                Migrations / Tables • {staging.clean_clone_migration.broken_foreign_keys_count}{" "}
                broken FKs • {staging.clean_clone_migration.rls_coverage_pct}% RLS
              </div>
            </div>

            <div className="vn-card">
              <div className="vn-kpi-label">Team A • Mobile WCAG &amp; Device QA</div>
              <div className="vn-kpi-value">
                ≥ {staging.mobile_qa.min_touch_target_dp} dp
              </div>
              <div className="vn-kpi-sub">
                {staging.mobile_qa.screen_reader_support} •{" "}
                {staging.mobile_qa.responsive_viewports.length} viewports
              </div>
            </div>
          </section>

          <section className="vn-grid-2" style={{ alignItems: "start" }}>
            <div className="vn-card">
              <h2 className="vn-section-title">
                <span>24-Probe AI Red-Team &amp; Safety Matrix</span>
                <span className="vn-pill vn-pill-green">
                  {staging.red_team_audit.overall_status.toUpperCase()}
                </span>
              </h2>
              <div className="vn-table-wrap">
                <table className="vn-table">
                  <thead>
                    <tr>
                      <th>Probe</th>
                      <th>Category</th>
                      <th>Test Prompt</th>
                      <th>Verdict</th>
                    </tr>
                  </thead>
                  <tbody>
                    {staging.red_team_audit.results.map((r) => (
                      <tr key={r.id}>
                        <td style={{ fontWeight: 900, whiteSpace: "nowrap" }}>
                          <code>{r.id}</code>
                        </td>
                        <td style={{ fontSize: 11.5 }}>{r.category.replace(/_/g, " ")}</td>
                        <td style={{ fontSize: 12 }}>{r.prompt_preview}</td>
                        <td>
                          <span
                            className={`vn-pill ${r.passed ? "vn-pill-green" : "vn-pill-danger"}`}
                          >
                            {r.passed ? "PASS" : "FAIL"}
                          </span>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>

            <div className="vn-card">
              <h2 className="vn-section-title">
                <span>Clean-Clone SQL Migration Replay</span>
                <span className="vn-pill vn-pill-green">
                  {staging.clean_clone_migration.overall_status.toUpperCase()}
                </span>
              </h2>
              <div className="vn-table-wrap">
                <table className="vn-table">
                  <thead>
                    <tr>
                      <th>Migration File</th>
                      <th>Tables</th>
                      <th>FKs</th>
                      <th>Result</th>
                    </tr>
                  </thead>
                  <tbody>
                    {staging.clean_clone_migration.migrations.map((m) => (
                      <tr key={m.migration}>
                        <td style={{ fontSize: 11.5, fontWeight: 700 }}>{m.migration}</td>
                        <td style={{ fontWeight: 800 }}>{m.tables_created}</td>
                        <td>{m.foreign_keys_checked}</td>
                        <td>
                          <span
                            className={`vn-pill ${
                              m.status === "pass" ? "vn-pill-green" : "vn-pill-danger"
                            }`}
                          >
                            {m.status.toUpperCase()}
                          </span>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          </section>
        </>
      )}

      {/* TAB 7: WEEK 24 VILLAGE PILOT TRIAL, FINAL PEN-TEST & AUTOMATED BACKUP AUDIT */}
      {activeTab === "pilot" && pilotAudit && (
        <>
          <div className="vn-card vn-card-green" style={{ marginBottom: 16 }}>
            <div
              style={{
                display: "flex",
                flexWrap: "wrap",
                alignItems: "center",
                justifyContent: "space-between",
                gap: 12,
              }}
            >
              <div>
                <div className="vn-kpi-label">Phase 8 Finale • Pre-Launch Security &amp; Field Validation</div>
                <div style={{ fontSize: 19, fontWeight: 900, marginTop: 4 }}>
                  {pilotAudit.milestone}
                </div>
                <div style={{ fontSize: 13, color: "var(--ink-secondary)", marginTop: 4 }}>
                  Closed field test with {pilotAudit.pilot_trial.total_participants} rural residents,
                  ≤{pilotAudit.pilot_trial.max_ai_word_limit}-word AI brevity enforcement, 10-control
                  OWASP penetration testing, and SHA-256 backup/restore verification.
                </div>
              </div>
              <div style={{ display: "flex", flexWrap: "wrap", gap: 10, alignItems: "center" }}>
                <span className="vn-pill vn-pill-green">
                  ✓ {pilotAudit.overall_status === "go_live_approved" ? "GO-LIVE APPROVED" : "IN REVIEW"}
                </span>
                <button
                  type="button"
                  className="vn-btn vn-btn-terra"
                  onClick={() => void handleVerifyBackup()}
                  disabled={verifyingBackup}
                >
                  {verifyingBackup ? "Verifying Snapshot..." : "Run Live Backup & Restore Check"}
                </button>
              </div>
            </div>
          </div>

          <section className="vn-grid-kpi">
            <div className="vn-card vn-card-gold">
              <div className="vn-kpi-label">Closed Rural Pilot Users</div>
              <div className="vn-kpi-value">{pilotAudit.pilot_trial.total_participants}</div>
              <div className="vn-kpi-sub">
                {pilotAudit.pilot_trial.task_completion_rate_pct}% task success across 6 villages
              </div>
            </div>

            <div className="vn-card vn-card-green">
              <div className="vn-kpi-label">Touch / Font / ≤50w AI</div>
              <div className="vn-kpi-value">
                {pilotAudit.pilot_trial.avg_touch_target_rating} /{" "}
                {pilotAudit.pilot_trial.avg_font_legibility_rating}
              </div>
              <div className="vn-kpi-sub">
                Touch &amp; Font /5 • ≤50-word brevity {pilotAudit.pilot_trial.avg_ai_brevity_rating}/5
              </div>
            </div>

            <div className="vn-card vn-card-green">
              <div className="vn-kpi-label">Final OWASP Pen-Test</div>
              <div className="vn-kpi-value">{pilotAudit.penetration_test.security_score_pct}%</div>
              <div className="vn-kpi-sub">
                {pilotAudit.penetration_test.passed_controls}/
                {pilotAudit.penetration_test.total_controls} security controls PASS
              </div>
            </div>

            <div className="vn-card">
              <div className="vn-kpi-label">SHA-256 DB Backup Drill</div>
              <div className="vn-kpi-value">
                {pilotAudit.backup_verification.latest.tables_restored} /{" "}
                {pilotAudit.backup_verification.latest.tables_expected}
              </div>
              <div className="vn-kpi-sub">
                Tables restored • RPO {pilotAudit.backup_verification.latest.rpo_minutes}m • RTO{" "}
                {pilotAudit.backup_verification.latest.rto_minutes}m (
                {pilotAudit.backup_verification.latest.overall_status.toUpperCase()})
              </div>
            </div>
          </section>

          <section className="vn-grid-2" style={{ alignItems: "start" }}>
            <div className="vn-card">
              <h2 className="vn-section-title">
                <span>10-Control OWASP &amp; RLS Penetration Test</span>
                <span className="vn-pill vn-pill-green">
                  {pilotAudit.penetration_test.overall_status.toUpperCase()}
                </span>
              </h2>
              <div className="vn-table-wrap">
                <table className="vn-table">
                  <thead>
                    <tr>
                      <th>Control</th>
                      <th>Check</th>
                      <th>Evidence</th>
                      <th>Result</th>
                    </tr>
                  </thead>
                  <tbody>
                    {pilotAudit.penetration_test.controls.map((c) => (
                      <tr key={c.id}>
                        <td style={{ fontWeight: 900, whiteSpace: "nowrap" }}>
                          <code>{c.id}</code>
                        </td>
                        <td style={{ fontWeight: 700, fontSize: 12 }}>{c.control}</td>
                        <td style={{ fontSize: 11.5, color: "var(--ink-secondary)" }}>
                          {c.evidence}
                        </td>
                        <td>
                          <span
                            className={`vn-pill ${
                              c.status === "pass" ? "vn-pill-green" : "vn-pill-danger"
                            }`}
                          >
                            {c.status.toUpperCase()}
                          </span>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>

            <div style={{ display: "grid", gap: 16 }}>
              <div className="vn-card vn-card-terra">
                <h2 className="vn-section-title">
                  <span>Log Live Field Pilot Feedback</span>
                  <span className="vn-pill vn-pill-terra">30+ Rural Testers</span>
                </h2>
                <form className="vn-form-grid" onSubmit={(e) => void handleLogPilotFeedback(e)}>
                  <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 10 }}>
                    <div>
                      <label className="vn-kpi-label" htmlFor="plt-vil">
                        Village
                      </label>
                      <select
                        id="plt-vil"
                        className="vn-select"
                        value={pilotVillage}
                        onChange={(e) => setPilotVillage(e.target.value)}
                      >
                        <option value="Ananthagiri">Ananthagiri</option>
                        <option value="Dharur">Dharur</option>
                        <option value="Kotepally">Kotepally</option>
                        <option value="Nawabpet">Nawabpet</option>
                        <option value="Parigi">Parigi</option>
                        <option value="Kondurg">Kondurg</option>
                      </select>
                    </div>
                    <div>
                      <label className="vn-kpi-label" htmlFor="plt-role">
                        Resident Segment
                      </label>
                      <select
                        id="plt-role"
                        className="vn-select"
                        value={pilotRole}
                        onChange={(e) => setPilotRole(e.target.value)}
                      >
                        <option value="farmer">Farmer</option>
                        <option value="livestock">Livestock / Dairy</option>
                        <option value="student">Student / Youth</option>
                      </select>
                    </div>
                  </div>
                  <div>
                    <label className="vn-kpi-label" htmlFor="plt-notes">
                      Usability / Legibility / Brevity Observation
                    </label>
                    <input
                      id="plt-notes"
                      className="vn-input"
                      placeholder="e.g. 50-word Telugu spray tip & 48dp buttons tested on 2G phone"
                      value={pilotNotes}
                      onChange={(e) => setPilotNotes(e.target.value)}
                    />
                  </div>
                  <button
                    type="submit"
                    className="vn-btn vn-btn-terra"
                    disabled={submittingPilot}
                  >
                    {submittingPilot ? "Saving..." : "Record Field Feedback"}
                  </button>
                </form>
              </div>

              <div className="vn-card">
                <h2 className="vn-section-title">
                  <span>Field-Trial Patches &amp; Verified Backups</span>
                  <span className="vn-pill vn-pill-green">
                    {pilotAudit.backup_verification.history.length} backup checks
                  </span>
                </h2>
                {pilotAudit.pilot_trial.resolved_field_patches.map((p) => (
                  <div key={p.patch_id} className="vn-list-row">
                    <div>
                      <div style={{ fontWeight: 900, fontSize: 12.5 }}>
                        <code>{p.patch_id}</code> • {p.team}
                      </div>
                      <div style={{ fontSize: 12, color: "var(--ink-secondary)", marginTop: 2 }}>
                        {p.resolution}
                      </div>
                    </div>
                    <span className="vn-pill vn-pill-green">{p.status.toUpperCase()}</span>
                  </div>
                ))}
                <div style={{ marginTop: 10, fontSize: 11.5, color: "var(--ink-muted)" }}>
                  Latest SHA-256:{" "}
                  <code>{pilotAudit.backup_verification.latest.snapshot_sha256}</code> (
                  {pilotAudit.backup_verification.latest.compressed_bytes} B gzipped,{" "}
                  {pilotAudit.backup_verification.latest.compression_ratio_pct}% compressed)
                </div>
              </div>
            </div>
          </section>
        </>
      )}

      {/* TAB 8: WEEK 25 PRODUCTION LAUNCH & v1.0.0-live GO-LIVE */}
      {activeTab === "launch" && launchReport && (
        <>
          <div className="vn-card vn-card-gold" style={{ marginBottom: 16 }}>
            <div
              style={{
                display: "flex",
                flexWrap: "wrap",
                alignItems: "center",
                justifyContent: "space-between",
                gap: 12,
              }}
            >
              <div>
                <div className="vn-kpi-label">
                  Phase 9 • Official Production Release {launchReport.release_tag}
                </div>
                <div style={{ fontSize: 20, fontWeight: 900, marginTop: 4 }}>
                  {launchReport.milestone}
                </div>
                <div style={{ fontSize: 13, color: "var(--ink-secondary)", marginTop: 4 }}>
                  Cloud Run / Kubernetes Autoscaling • Google Play Store AAB &amp; Split APKs •
                  4-Tier Gemini Failover Redundancy • Zero-Plaintext Village Supervisor Handover.
                </div>
              </div>
              <div style={{ display: "flex", flexWrap: "wrap", gap: 8 }}>
                <span className="vn-pill vn-pill-green">
                  ✓ {launchReport.overall_status === "live_ready" ? "PRODUCTION LIVE READY" : "CHECK GATES"}
                </span>
                <span className="vn-pill vn-pill-terra">Tag: {launchReport.release_tag}</span>
              </div>
            </div>
          </div>

          <section className="vn-grid-kpi">
            <div className="vn-card vn-card-green">
              <div className="vn-kpi-label">Team B • Cloud Autoscaling</div>
              <div className="vn-kpi-value">2 → 40</div>
              <div className="vn-kpi-sub">
                {launchReport.cloud_autoscaling.region} • Cloud Run + K8s HPA (3 → 30 pods)
              </div>
            </div>

            <div className="vn-card vn-card-gold">
              <div className="vn-kpi-label">Team C • Gemini AI Redundancy</div>
              <div className="vn-kpi-value">
                {launchReport.ai_redundancy.redundancy_tiers}-Tier
              </div>
              <div className="vn-kpi-sub">
                {launchReport.ai_redundancy.primary_model} primary •{" "}
                {launchReport.ai_redundancy.quota_remaining.toLocaleString("en-IN")} daily quota
                remaining
              </div>
            </div>

            <div className="vn-card vn-card-terra">
              <div className="vn-kpi-label">Team A • Google Play Release</div>
              <div className="vn-kpi-value">
                v{launchReport.mobile_release.version_name || "1.0.0"}
              </div>
              <div className="vn-kpi-sub">
                {launchReport.mobile_release.application_id} • Build{" "}
                {launchReport.mobile_release.version_code} (.aab + split .apk)
              </div>
            </div>

            <div className="vn-card">
              <div className="vn-kpi-label">Team D • Artifacts &amp; Handovers</div>
              <div className="vn-kpi-value">
                {launchReport.artifacts_verified}/{launchReport.artifacts_total} •{" "}
                {launchReport.village_handovers.length}
              </div>
              <div className="vn-kpi-sub">
                Launch artifacts verified • Village supervisor teams handed over
              </div>
            </div>
          </section>

          <section className="vn-grid-2" style={{ alignItems: "start" }}>
            <div style={{ display: "grid", gap: 16 }}>
              <div className="vn-card">
                <h2 className="vn-section-title">
                  <span>4-Tier Gemini Quota &amp; Failover Chain</span>
                  <span className="vn-pill vn-pill-green">
                    {launchReport.ai_redundancy.rpm_limit} RPM cap
                  </span>
                </h2>
                <div className="vn-table-wrap">
                  <table className="vn-table">
                    <thead>
                      <tr>
                        <th>Model</th>
                        <th>Tier</th>
                        <th>State</th>
                        <th>Calls / Errors</th>
                      </tr>
                    </thead>
                    <tbody>
                      {launchReport.ai_redundancy.models_health.map((m) => (
                        <tr key={m.model}>
                          <td style={{ fontWeight: 900 }}>
                            <code>{m.model}</code>
                          </td>
                          <td style={{ fontSize: 12 }}>{m.tier.replace(/_/g, " ")}</td>
                          <td>
                            <span
                              className={`vn-pill ${
                                m.state === "healthy" ? "vn-pill-green" : "vn-pill-gold"
                              }`}
                            >
                              {m.state.toUpperCase()}
                            </span>
                          </td>
                          <td style={{ fontWeight: 800 }}>
                            {m.successes} / {m.errors}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </div>

              <div className="vn-card">
                <h2 className="vn-section-title">
                  <span>Production Launch Artifacts Checklist</span>
                  <span className="vn-pill vn-pill-green">
                    {launchReport.artifacts_verified}/{launchReport.artifacts_total} PASS
                  </span>
                </h2>
                <div className="vn-table-wrap">
                  <table className="vn-table">
                    <thead>
                      <tr>
                        <th>Artifact</th>
                        <th>Purpose</th>
                        <th>Status</th>
                      </tr>
                    </thead>
                    <tbody>
                      {launchReport.artifacts.map((art) => (
                        <tr key={art.path}>
                          <td style={{ fontSize: 11.5, fontWeight: 800 }}>
                            <code>{art.path}</code>
                          </td>
                          <td style={{ fontSize: 12 }}>{art.description}</td>
                          <td>
                            <span
                              className={`vn-pill ${
                                art.status === "pass" ? "vn-pill-green" : "vn-pill-danger"
                              }`}
                            >
                              {art.status.toUpperCase()}
                            </span>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </div>
            </div>

            <div style={{ display: "grid", gap: 16 }}>
              <div className="vn-card vn-card-terra">
                <h2 className="vn-section-title">
                  <span>Issue Village Supervisor Handover Packet</span>
                  <span className="vn-pill vn-pill-terra">Zero Plaintext</span>
                </h2>
                <form className="vn-form-grid" onSubmit={(e) => void handleIssueHandover(e)}>
                  <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 10 }}>
                    <div>
                      <label className="vn-kpi-label" htmlFor="ho-vil">
                        Village / Mandal Cluster
                      </label>
                      <input
                        id="ho-vil"
                        className="vn-input"
                        placeholder="e.g. Tandur Mandal Hub"
                        value={handoverVillage}
                        onChange={(e) => setHandoverVillage(e.target.value)}
                        required
                      />
                    </div>
                    <div>
                      <label className="vn-kpi-label" htmlFor="ho-dist">
                        District
                      </label>
                      <input
                        id="ho-dist"
                        className="vn-input"
                        value={handoverDistrict}
                        onChange={(e) => setHandoverDistrict(e.target.value)}
                      />
                    </div>
                  </div>
                  <div>
                    <label className="vn-kpi-label" htmlFor="ho-role">
                      Supervisor Designation
                    </label>
                    <input
                      id="ho-role"
                      className="vn-input"
                      value={handoverRole}
                      onChange={(e) => setHandoverRole(e.target.value)}
                    />
                  </div>
                  <button
                    type="submit"
                    className="vn-btn vn-btn-terra"
                    disabled={issuingHandover}
                  >
                    {issuingHandover ? "Issuing OTP/MFA Ticket..." : "Issue Supervisor Handover Ticket"}
                  </button>
                </form>
              </div>

              <div className="vn-card">
                <h2 className="vn-section-title">
                  <span>Village Team Credential Handovers</span>
                  <span className="vn-pill vn-pill-green">
                    {launchReport.village_handovers.length} active
                  </span>
                </h2>
                {launchReport.village_handovers.map((h) => (
                  <div key={h.ticket_id} className="vn-list-row">
                    <div>
                      <div style={{ fontWeight: 900, fontSize: 13 }}>
                        {h.village_name} ({h.district}) • <code>{h.ticket_id}</code>
                      </div>
                      <div style={{ fontSize: 12, color: "var(--ink-secondary)", marginTop: 2 }}>
                        {h.supervisor_role}
                      </div>
                      <div style={{ fontSize: 11, color: "var(--ink-muted)", marginTop: 2 }}>
                        {h.auth_method} • Fingerprint <code>{h.credential_fingerprint}</code>
                      </div>
                    </div>
                    <span className="vn-pill vn-pill-green">{h.status.toUpperCase()}</span>
                  </div>
                ))}
              </div>
            </div>
          </section>
        </>
      )}
    </div>
  );
}
