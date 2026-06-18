# Changelog — SecurityGraph-GraphRAG-Project

All changes to deliverables are logged here in reverse chronological order (newest first).

---

## v1.0 — 2026-05-19

**Initial project creation**

| Deliverable | Notes |
|-------------|-------|
| PRD v1.0 | First complete Product Requirements Document — 28 functional requirements (FR-01 to FR-28), 3 user personas, MCP integration table, 12-month KPIs |
| Agentic Architecture v1.0 | Full 9-agent architecture design with model assignments, routing logic, handoff protocol, Python implementation guide, worked UNC1069 example |
| Future Roadmap v1.0 | 3-horizon improvement plan — identity layer, CI/CD provenance, autonomous purple team, federated graph, ISAC sharing |
| Full Deck v1.0 | 15-slide PowerPoint combining architecture overview, block diagram, agent specs, worked example, timeline, roadmap |
| Agent Block Diagram v1.0 | PNG block diagram of all 9 agents with colour-coded model assignments and Neo4j foundation layer |

**Research completed:** Internet/GitHub search confirmed the full combination (posture graph + intel GraphRAG + citation enforcement + STIX schema) has not been published publicly. Closest academic match: arXiv:2604.11419 (Hamzic et al., April 2026).

---

## v1.1 — 2026-05-19

**Added pre-execution checklist + project folder reorganisation**

| Deliverable | What changed |
|-------------|-------------|
| Pre-Execution Checklist v1.0 | New document — 7-section checklist covering approvals, API access, infrastructure, corpus seed, technical decisions, schema session, and critical path summary |
| Project folder structure | Renamed versions/ → archive/, added references/ folder, added README.md and CHANGELOG.md, renamed LATEST files to include version numbers |

---

## v1.2 — 2026-05-19

**Working principles added to CLAUDE.md + project folder cleanup**

| What changed | Detail |
|---|---|
| CLAUDE.md — Working Principles | Added Karpathy-inspired working principles adapted for security/docs context: Plan Before Executing, Verify Relentlessly, Keep It Simple, Surgical Edits Only, Goal-Driven Execution, Parallelise Where Possible, Core Mindset |
| source/ cleanup | Removed stray pre-execution-checklist.docx (already in LATEST/ and archive/). Removed duplicate document-comparison-analysis.md and docx_extracted.txt (already in references/) |

---

## v1.5 — 2026-06-01

**Black Duck SCA added as data source — schema, dummy data, Cypher, and queries**

| Deliverable | What changed |
|-------------|-------------|
| GraphRAG Demo MultiCloud v3.0 | Added Section 2H (Black Duck dummy data: 5 apps, 8 components, 4 CVEs including Text4Shell CVE-2022-42889). Added Application and Component node types to schema. Added CONTAINS_COMPONENT, HAS_CVE, DEPLOYED_AS relationship types. Added Scenario 2B (shift-left: Black Duck warned 6 days before CrowdStrike fired). Added Query 4 (shift-left timeline query with pre-emptive warning for commons-text/Text4Shell). Updated comparison table to include Black Duck column. |
| Neo4j Cypher Load Script v2.0 | Added Sections 14-18 for Black Duck data: Application nodes, Component nodes, CONTAINS_COMPONENT, HAS_CVE, DEPLOYED_AS relationships. Added constraints for Application and Component. Added CVE-2022-42889 (Text4Shell) to CVE bridge nodes. Added Demo Query 6 (visual shift-left path) and Demo Query 7 (pre-emptive warnings — dev-flagged CVEs in production with no CrowdStrike alert yet). |

---

## v1.4 — 2026-05-25

**GraphRAG demo rebuilt with attack path scenarios**

| Deliverable | What changed |
|-------------|-------------|
| GraphRAG Demo MultiCloud v2.0 | Full rebuild of demo document. Added 4 attack path scenarios ordered by severity: (1) Nation-State Pivot — Storm-0978 Azure entry → cross-cloud AWS database compromise via IAM credential theft, 4-hop chain; (2) Log4Shell Blast Radius — active container exploit + 2 adjacent unalerted containers + public exfil target; (3) Complete Kill Chain — AWS curl RCE → open SSH → IAM admin takeover; (4) Cross-Cloud CVE Breadth — CVE-2022-3564 across 101 assets, 3 clouds. Added ThreatActor node to schema. Added 3rd GraphRAG query: "blast radius if Storm-0978 has a foothold" with full isolation priority table. Extended relationship types to 17. |

---

## v1.3 — 2026-05-25

**GraphRAG multi-cloud demo document created**

| Deliverable | What changed |
|-------------|-------------|
| GraphRAG Demo MultiCloud v1.0 | New document — combines 6 real OCI VMs from Qualys CSV (cdi1-1 prod, kafka01, cdiglbl-1, taskflow-app01) with dummy AWS/GCP/Azure VMs, Prisma Compute K8s containers, Prisma Cloud CSPM findings, and CrowdStrike active detections. Defines full Neo4j schema (8 node types, 11 relationship types), shows 4 cross-source graph connections, and provides 2 complete GraphRAG query/answer examples with citations. Demonstrates the CVE bridge node approach that enables Qualys + CrowdStrike + Prisma Cloud to answer questions no individual tool can. |

---

<!-- Template for future entries:
## vX.X — YYYY-MM-DD

**Summary of change**

| Deliverable | What changed |
|-------------|-------------|
| File name | Description |
-->
