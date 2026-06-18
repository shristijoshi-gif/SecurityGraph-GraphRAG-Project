# Security Knowledge Graph + GraphRAG — Pre-Execution Checklist

**Project:** SecurityGraph-GraphRAG-Project
**Version:** 1.0 | 2026-05-19 | Internal Use Only
**Purpose:** Complete all items below before Week 1 kickoff. Items marked CRITICAL are blockers — nothing starts without them.

---

## Section 1 — Approvals and People

These are your critical path items. Nothing can start without them.

| # | Action | Owner | Status | Notes |
|---|--------|-------|--------|-------|
| 1.1 | Budget approved ($40–75K Year 1) — CISO sign-off | You | ☐ | Use strategy brief v3.0 for approval meeting |
| 1.2 | Budget approved — CTO / VP Engineering sign-off | You | ☐ | |
| 1.3 | Budget approved — Finance / Budget Authority sign-off | You | ☐ | |
| 1.4 | Compliance / Legal sign-off on data handling + TI licensing | Legal | ☐ | Start early — can take 2–3 weeks |
| 1.5 | Python developer assigned (100% for 10 weeks) | Manager / HR | ☐ | **Single biggest dependency** |
| 1.6 | DevOps engineer assigned (15% — ~half day/week) | Manager | ☐ | Neo4j hosting, MCP server infrastructure |
| 1.7 | TI analyst assigned (20% — 1 day/week) | Manager | ☐ | Corpus curation, extraction validation |
| 1.8 | Security analyst assigned (30% — 1.5 days/week) | Manager | ☐ | Requirements, query design, QA |
| 1.9 | Security manager oversight confirmed (5% — 2 hrs/week) | You | ☐ | Stakeholder updates, bi-weekly demos |

---

## Section 2 — API Access and Licensing

Raise tickets early — API access requests often take 1–2 weeks to process.

| # | System | Access Needed | Status | Notes |
|---|--------|--------------|--------|-------|
| 2.1 | Qualys VMDR / CSAM | API key with read permissions | ☐ | Ticket to Qualys tool owner |
| 2.2 | Prisma CSPM | API key with read permissions | ☐ | Ticket to Prisma tool owner |
| 2.3 | Prisma Compute (K8s) | API key with read permissions | ☐ | Ticket to Prisma tool owner |
| 2.4 | Cortex XDR | API key with read permissions | ☐ | Ticket to XDR tool owner |
| 2.5 | CrowdStrike | API key with read permissions | ☐ | Ticket to CrowdStrike tool owner |
| 2.6 | WIZ (if confirmed) | API key with read permissions | ☐ | Confirm WIZ is in scope first |
| 2.7 | Claude API (Anthropic) | Account + billing set up + API key | ☐ | anthropic.com — you can set this up directly |
| 2.8 | Embedding model API | Account + billing + API key | ☐ | voyage-3 (Voyage AI) OR text-embedding-3-large (OpenAI) — pick one (see Section 5) |
| 2.9 | Commercial TI corpus licensing review | Legal / Procurement | ☐ | Mandiant, CrowdStrike Intel, Recorded Future — confirm ingestion into internal system is permitted under your licence |

---

## Section 3 — Infrastructure

| # | Decision / Action | Owner | Status | Notes |
|---|------------------|-------|--------|-------|
| 3.1 | Neo4j hosting confirmed (self-hosted Docker for POC) | DevOps | ☐ | Neo4j 5.x required for native vector index |
| 3.2 | Development environment confirmed (on-prem server / cloud VM / developer laptop) | DevOps | ☐ | Agree before Week 1 |
| 3.3 | Secrets management approach confirmed (Vault / AWS Secrets Manager / other) | DevOps | ☐ | API keys must not be stored in plain text or code |
| 3.4 | Network access confirmed — dev environment can reach Qualys, Prisma, XDR APIs | DevOps | ☐ | Check firewall / network segmentation rules |
| 3.5 | Docker confirmed available on dev environment | DevOps | ☐ | Needed for Neo4j self-hosted POC |
| 3.6 | Google Drive / shared folder set up for project files | You | ☐ | So all stakeholders can access deliverables |

---

## Section 4 — Intel Corpus Seed (Week 1–2 Prep)

Target: 50–100 documents ready before ingestion pipeline is built (Week 2–3).

| # | Source | Documents Needed | Status | Notes |
|---|--------|-----------------|--------|-------|
| 4.1 | Mandiant threat reports | 10 reports — highest entity density | ☐ | Confirm licensing (item 2.9) before ingesting |
| 4.2 | Unit 42 research notes | 8 reports | ☐ | |
| 4.3 | CrowdStrike adversary universe reports | 6 reports | ☐ | |
| 4.4 | Recorded Future research | 6 reports | ☐ | |
| 4.5 | CISA advisories (last 12 months) | 15 advisories | ☐ | Free — cisa.gov. Automate via RSS |
| 4.6 | MITRE ATT&CK STIX JSON | Full enterprise dataset | ☐ | Free download — attack.mitre.org/resources/attack-data-and-tools |
| 4.7 | Internal IR postmortems (last 24 months) | ~15 documents | ☐ | Confirm sensitivity level with security manager before ingesting |
| 4.8 | Internal hunt writeups | ~5 documents | ☐ | |
| 4.9 | Detection rule rationale documents | ~4 documents | ☐ | |
| 4.10 | KEV catalog | 1 file (full catalog) | ☐ | Free — cisa.gov/known-exploited-vulnerabilities-catalog |

---

## Section 5 — Technical Decisions (Must Be Made Before Week 1)

These need to be locked before the developer writes any code.

| # | Decision | Options | Decision Made | Notes |
|---|----------|---------|--------------|-------|
| 5.1 | Embedding model | voyage-3 (Voyage AI) — better for technical/security content OR text-embedding-3-large (OpenAI) — simpler setup | ☐ | Recommended: voyage-3 |
| 5.2 | Detection platform for POC hunt queries | Cortex XDR (XQL) / Microsoft Sentinel (KQL) / Splunk (SPL) — pick ONE for POC | ☐ | Pick the platform your team hunts in most today |
| 5.3 | Neo4j version confirmed as 5.x | Neo4j 5.x (native vector index) | ☐ | Do not use 4.x — no native vector support |
| 5.4 | Claude API model confirmed | Opus 4.7 (Orchestrator + Bridge), Sonnet 4.6 (Specialist agents), Haiku 4.5 (Gate agents) | ☐ | Already decided in architecture doc |
| 5.5 | MCP server build vs native | Native MCP where vendor provides it; custom build for gaps (~40 hrs total) | ☐ | Check if Qualys / Prisma / XDR have published native MCP servers by build start |
| 5.6 | TLP classification approach | How will TLP be tagged on ingested documents? Manual tagging? Filename convention? | ☐ | Must be decided before corpus ingestion begins |

---

## Section 6 — Schema Design Session

A half-day working session needed in Week 1 before any code is written.

| # | Action | Attendees | Status |
|---|--------|-----------|--------|
| 6.1 | Schedule schema design session (half day) | You + Developer + TI Analyst | ☐ |
| 6.2 | Review and finalise node types (Asset, Vuln, ThreatActor, Technique, IOC etc.) | Above | ☐ |
| 6.3 | Review and finalise edge/relationship types | Above | ☐ |
| 6.4 | Confirm bridge entities (CVE, IPAddress, SoftwareProduct) | Above | ☐ |
| 6.5 | Confirm STIX 2.1 alignment for all intel node types | Above | ☐ |

---

## Section 7 — Documents Ready for Approval Meeting

| # | Document | Status | Location |
|---|----------|--------|----------|
| 7.1 | Strategy Brief v3.0 | ✓ Ready | Downloads\security-graph-graphrag-brief-v3.docx |
| 7.2 | Product Requirements Document v1.0 | ✓ Ready | LATEST\LATEST_PRD_v1.0.docx |
| 7.3 | Agentic Architecture v1.0 | ✓ Ready | LATEST\LATEST_Agentic-Architecture_v1.0.docx |
| 7.4 | Future Roadmap v1.0 | ✓ Ready | LATEST\LATEST_Future-Roadmap_v1.0.docx |
| 7.5 | Full Presentation Deck v1.0 | ✓ Ready | LATEST\LATEST_Full-Deck_v1.0.pptx |
| 7.6 | Pre-Execution Checklist v1.0 | ✓ Ready | LATEST\LATEST_Pre-Execution-Checklist_v1.0.docx |
| 7.7 | Kick-off Deck (for Week 1 team meeting) | ☐ Not yet created | — |

---

## Critical Path Summary

Complete in this order — each row unblocks the next.

| Step | Action | Target Date |
|------|--------|-------------|
| 1 | Budget approved (CISO + CTO + Finance) | Before anything else |
| 2 | Developer + DevOps + TI Analyst assigned | Week 0 |
| 3 | Raise API access tickets for all 5 tools | Week 0 — takes 1–2 weeks to process |
| 4 | Legal review on commercial TI licensing | Week 0 — takes 2–3 weeks |
| 5 | Claude API + embedding API accounts set up | Week 0 |
| 6 | Technical decisions locked (items 5.1–5.6) | Week 1 Day 1 |
| 7 | Schema design session completed | Week 1 |
| 8 | Intel corpus seed documents collected | Week 1–2 |
| 9 | Neo4j Docker environment running | Week 1 |
| 10 | Week 4 demo scheduled with stakeholders | Week 1 |
