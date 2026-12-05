import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "VillageNova Supervisor Portal • గ్రామ నోవా",
  description:
    "Rural Supervisor Command Center for Panchayat Bulletin Moderation, 25+ Schemes CMS, AI Guardrails, Bhashini Voice Telemetry, Offline Sync & DB RLS Audits.",
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
