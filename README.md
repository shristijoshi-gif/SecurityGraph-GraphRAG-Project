# SecurityGraph-GraphRAG-Project

**What this is:** A Security Knowledge Graph backed by Neo4j with GraphRAG on top — connecting operational posture data (Qualys, Prisma, Cortex XDR, CrowdStrike) and threat intelligence corpus so analysts can ask questions in plain English and get cited answers in seconds.

**Status:** Planning / Pre-build
**Last updated:** 2026-06-01
**Version:** v1.5

---

## Folder Structure

```
LATEST/        ← Start here — always the most current deliverable for each file type
archive/       ← Full version history, never deleted
source/        ← Working files: markdown, scripts, diagrams
references/    ← Original inputs and source documents this project is based on
```

---

## LATEST Files (current versions)

| File | What It Is | Version |
|------|------------|---------|
| LATEST_PRD_v1.0.docx | Product Requirements Document — all functional requirements, personas, KPIs | v1.0 |
| LATEST_Agentic-Architecture_v1.0.docx | Full multi-agent architecture design with Python implementation guide | v1.0 |
| LATEST_Future-Roadmap_v1.0.docx | 3-horizon improvement roadmap (Months 1–24 post-build) | v1.0 |
| LATEST_Full-Deck_v1.0.pptx | Full 15-slide presentation deck including agent block diagram | v1.0 |
| LATEST_Agent-Block-Diagram_v1.0.png | Block diagram of all 9 agents with data flow | v1.0 |
| LATEST_Pre-Execution-Checklist_v1.0.docx | Pre-execution checklist — approvals, API access, infrastructure, corpus, technical decisions | v1.0 |
| LATEST_GraphRAG-Demo-MultiCloud_v3.0.docx | Multi-cloud GraphRAG demonstration — Qualys, Prisma, CrowdStrike + Black Duck SCA. 5 attack path scenarios including shift-left timeline, 4 GraphRAG queries, 11-node schema, 7 Neo4j demo queries | v3.0 |

---

## Credentials & Configuration

**Neo4j Database Credentials** are stored securely in:
```
~/Documents/SecurityGraph-Credentials-Private/Neo4j-4fb4d48b-PRIVATE.txt
```

**⚠️ NEVER commit credentials to git.** Use `.env` file (already in .gitignore) for local development.

Template available: `.env.example`

---

## References

| File | What It Is |
|------|------------|
| security-graph-graphrag-brief-v3_original-extract.txt | Text extracted from the original source brief (security-graph-graphrag-brief-v3.docx) |
| document-comparison-analysis.md | Analysis comparing document versions |
| neo4j_query_table_data_2026-6-9.csv | Query results from Neo4j demo database (115 nodes across 11 types) |

---

## Key Facts

- **Budget:** $40–75K Year 1, $8–15K/year ongoing
- **Timeline:** 10 weeks, two parallel tracks (Operational + Intel/RAG)
- **Stack:** Neo4j, Claude API (Opus 4.7 / Sonnet 4.6 / Haiku 4.5), MCP servers, STIX 2.1
- **Tools integrated:** Qualys VMDR/CSAM, Prisma CSPM, Prisma Compute, Cortex XDR, CrowdStrike, WIZ (planned)
- **9 agents:** Orchestrator, Posture, Bridge, Intel, Hunt Query, Coverage Gap, Ingestion, TLP Enforcement, Citation Validator

---

## Original Source Document

`C:\Users\shristi.joshi\Downloads\security-graph-graphrag-brief-v3.docx`
