---
title: Security Knowledge Graph + GraphRAG
subtitle: Agentic Architecture Overview
author: SecurityLed
date: May 2026
---

# Security Knowledge Graph + GraphRAG
## Agentic Architecture Overview
**Version 3.0 | Internal Use Only | May 2026**

---

# The Two Problems We Are Solving

## Problem A — Posture Correlation
Security telemetry is fragmented across tools. Analysts manually stitch the picture together.

- Qualys shows vulnerabilities — but not whether the asset is internet-facing
- Prisma shows misconfigurations — but not which CVEs are on the same asset
- Cortex XDR shows alerts — but not the full blast radius
- **Result: 60–70% of analyst time spent on data wrangling**

## Problem B — Intel Operationalization
Threat intelligence sits in PDFs and blog posts with no fast path to action.

- Mandiant publishes on UNC1069 — 12 hours to manually extract TTPs
- Hunt queries hand-written from prose — 1–2 hours each
- Past IR postmortems not queryable — "have we seen this before?" requires reading everything
- **Result: 8–10 hours per TI report. Most reports never get processed.**

---

# Solution Architecture Overview

## Two-Track Design Converging in One Graph

```
OPERATIONAL TRACK                    INTEL TRACK
─────────────────                    ───────────
Qualys VMDR / CSAM                   Vendor TI Reports
Prisma CSPM                          CISA Advisories
Prisma Compute (K8s)                 MITRE ATT&CK
Cortex XDR                           Internal IR Postmortems
CrowdStrike                          Hunt Writeups
        |                                    |
        v                                    v
  MCP SERVERS                     INGESTION PIPELINE
  (live API queries)               (PDF/HTML/MD parsing)
        |                                    |
        +──────────────┬─────────────────────+
                       |
                       v
         NEO4J KNOWLEDGE GRAPH
         (Single unified instance)
                       |
                       v
         GRAPHRAG RETRIEVAL LAYER
         (Hybrid vector + graph)
                       |
                       v
         ANALYST INTERFACES
         (Natural language Q&A + Hunt Queries)
```

---

# Node Schema — What Lives in the Graph

## Operational Nodes (Your Environment)

| Node Type | Represents |
|-----------|------------|
| Asset | Servers, endpoints, devices |
| Vulnerability | CVEs linked to assets |
| CloudResource | AWS / Azure / GCP resources |
| Misconfiguration | Security policy violations |
| Container | Container images and runtime |
| ThreatAlert | Detections from XDR / EDR |

## Intel Nodes (Threat Knowledge)

| Node Type | Represents |
|-----------|------------|
| Report | TI reports, advisories, postmortems |
| Chunk | Text segments with embeddings |
| ThreatActor | Groups (UNC, APT, FIN designations) |
| Technique | MITRE ATT&CK techniques (T-IDs) |
| Malware | Named malware families |
| IOC | IPs, hashes, domains |

## Bridge Entities (The Connectors)

| Node Type | Represents |
|-----------|------------|
| CVE | Links operational vulns to intel reports |
| IPAddress | Links asset telemetry to IOCs |
| SoftwareProduct | Links affected products across both tracks |

---

# Agentic Architecture — The 9 Agents

## How Agents Are Organised

```
                    ANALYST QUERY
                         |
                         v
              ┌─────────────────────┐
              │   ORCHESTRATOR      │  ← Claude Opus 4.7
              │   (Routes + Assembles)│    Complex reasoning
              └──────────┬──────────┘
                         |
          ┌──────────────┼──────────────┐
          |              |              |
          v              v              v
   ┌──────────┐  ┌──────────────┐  ┌──────────┐
   │ POSTURE  │  │    BRIDGE    │  │  INTEL   │
   │  AGENT   │  │    AGENT     │  │  AGENT   │
   │ (Cypher) │  │(Cross-track) │  │(Vector+  │
   │Sonnet 4.6│  │  Opus 4.7   │  │  Graph)  │
   └──────────┘  └──────────────┘  │Sonnet 4.6│
                                   └──────────┘
          |              |              |
          v              v              v
   ┌──────────┐  ┌──────────────┐  ┌──────────────┐
   │  HUNT    │  │  COVERAGE    │  │  INGESTION   │
   │  QUERY   │  │    GAP       │  │    AGENT     │
   │  AGENT   │  │    AGENT     │  │  (Pipeline)  │
   │Sonnet 4.6│  │  Sonnet 4.6  │  │  Sonnet 4.6  │
   └──────────┘  └──────────────┘  └──────────────┘
          |              |
          v              v
   ┌─────────────────────────────┐
   │     TLP ENFORCEMENT         │  ← Haiku 4.5
   │  (Checks BEFORE context)    │    Fast checks
   └─────────────────────────────┘
                    |
                    v
   ┌─────────────────────────────┐
   │    CITATION VALIDATOR       │  ← Haiku 4.5
   │  (Last gate before analyst) │    Every claim cited
   └─────────────────────────────┘
                    |
                    v
             CITED ANSWER
           (Returned to Analyst)
```

---

# Agent Specifications

## Orchestrator + Bridge Agents (Claude Opus 4.7)

| Agent | Role | Input | Output |
|-------|------|-------|--------|
| Orchestrator | Receives analyst query, routes to specialist agents, assembles final cited answer | Natural language query | Assembled cited answer |
| Bridge Agent | Executes cross-track queries spanning posture + intel — the unique value proposition | Query + posture context + intel context | Combined cited analysis |

## Specialist Agents (Claude Sonnet 4.6)

| Agent | Role | Tools Used |
|-------|------|------------|
| Posture Agent | Queries operational graph via Cypher — answers "what is our environment state" | Neo4j Cypher, MCP tools |
| Intel Agent | Queries intel corpus via hybrid vector + graph retrieval | Vector index, graph traversal |
| Hunt Query Agent | Generates KQL / XQL / SPL queries from extracted TTPs scoped to your environment | Neo4j Cypher, ATT&CK lookup |
| Coverage Gap Agent | Set-difference between TTPs in corpus and detection inventory | Neo4j Cypher, detection inventory |
| Ingestion Agent | Parses, chunks, embeds, extracts entities, loads to graph | PDF parser, embedding API, NER, Neo4j |

## Gate Agents (Claude Haiku 4.5)

| Agent | Role | When It Runs |
|-------|------|--------------|
| TLP Enforcement Agent | Checks TLP classification of every source BEFORE it enters any context | Before any source is retrieved |
| Citation Validator | Verifies every claim has a valid source reference — rejects and triggers regeneration if not | Last gate before answer reaches analyst |

---

# Query Routing Logic

## How the Orchestrator Decides Which Agents to Call

| Query Type | Example | Agents Invoked | Execution |
|------------|---------|----------------|-----------|
| Local — specific entity | "What do we know about UNC1069?" | Intel Agent | Sequential |
| Posture — environment state | "Which assets have CVE-2024-1234?" | Posture Agent | Sequential |
| Bridge — cross-track | "What is our exposure to this report?" | Bridge Agent → Posture + Intel in parallel | Parallel then merge |
| Hunt — generate queries | "Generate hunts for T1059, T1078" | Hunt Query Agent | Sequential |
| Global — trend / sector | "What TTPs dominate our sector this quarter?" | Intel Agent (community summaries) | Sequential |
| Coverage — gap mapping | "What are our detection gaps?" | Coverage Gap Agent | Sequential |
| Ingestion — new document | New PDF dropped into pipeline | Ingestion Agent | Background |

---

# Hybrid Retrieval — How It Works

## 7-Step Flow From Question to Cited Answer

```
Step 1:  Analyst submits natural language query
              |
Step 2:  Query embedded → semantic search against
         chunk vector index (top-k recall)
              |
Step 3:  Entities in matching chunks identified
         via Mention edges in Neo4j
              |
Step 4:  N-hop graph traversal outward from those
         entities — spans BOTH intel and operational
         sides of the graph
              |
Step 5:  Candidate subgraph + chunks re-ranked
         for relevance to original query
              |
Step 6:  TLP check on every source before
         passing to generation layer
              |
Step 7:  Claude generates answer with citation
         contract enforced — every claim must cite
         a chunk ID or graph path
         Uncited claims → rejected → regenerated
              |
         CITED ANSWER RETURNED TO ANALYST
```

---

# Worked Example — UNC1069 Exposure Query

## Analyst Asks: "What is our exposure to the new UNC1069 Mandiant report?"

**Step 1 — Orchestrator (Opus 4.7)**
Classifies as Bridge query. Invokes Bridge Agent.

**Step 2 — TLP Enforcement (Haiku 4.5)**
Checks Mandiant report: TLP:AMBER. Confirms analyst has AMBER access. Approved.

**Step 3 — Intel Agent (Sonnet 4.6) + Posture Agent (Sonnet 4.6) — run in parallel**

- Intel Agent finds: UNC1069 uses T1190, T1078, T1133 against SaaS providers. Affected software: Apache 2.4.x, Confluence.
- Posture Agent finds: 47 assets running Apache 2.4.x. 3 are internet-facing. 2 have open CVE-2024-1234.

**Step 4 — Bridge Agent (Opus 4.7)**
Traverses graph: Intel chunks → Techniques → SoftwareProduct → Assets → Vulnerabilities → ThreatAlerts.

**Step 5 — Hunt Query Agent (Sonnet 4.6)**
Generates XQL queries for T1190, T1078, T1133 scoped to your asset inventory.

**Step 6 — Citation Validator (Haiku 4.5)**
Verifies all claims cite source. Approves.

**Step 7 — Analyst receives:**

```
47 assets exposed to UNC1069 TTPs
→ graph path: SoftwareProduct→Asset→Vuln→CVE
→ cited: Mandiant report chunk r412_c08

3 assets are internet-facing and critical priority
→ cited: Prisma CSPM + Qualys data, graph path

3 hunt queries generated (XQL) for T1190, T1078, T1133
→ cited: ATT&CK technique nodes + report chunks

2 detection gaps identified: T1133, T1078.004
→ cited: coverage diff against detection inventory

Total time: ~18 seconds
```

---

# Intel Corpus Ingestion Pipeline

## 10-Stage Process — New Document to Graph Node

| Stage | What Happens |
|-------|-------------|
| 1. Source Acquisition | Automated pull (CISA RSS, ATT&CK STIX JSON) or manual upload for licensed PDFs |
| 2. Document Parsing | PDF / HTML / MD / DOCX — structure preserved (headers, tables, code blocks) |
| 3. Semantic Chunking | 500–1500 token chunks with overlap, respecting section boundaries |
| 4. Embedding Generation | voyage-3 or text-embedding-3-large — stored in Neo4j native vector index |
| 5. Entity Extraction | LLM-driven NER against STIX 2.1 + ATT&CK schema |
| 6. Relation Extraction | Actor-uses-malware, technique-affects-product — stored with confidence scores |
| 7. IOC Normalisation | Defanging / refanging — hxxp://, [.] variants resolved |
| 8. ATT&CK Tagging | Every technique tagged with T-ID — deterministic regex fallback |
| 9. Coreference Resolution | "UNC1069", "the actor", "this group" resolved to same entity |
| 10. Graph Load | Nodes + edges written to Neo4j. Chunk embeddings to vector index. Mention edges with confidence. |

---

# MCP Tool Inventory

## Live API Connectivity to Security Tools

| Tool | MCP Type | Key Functions |
|------|----------|---------------|
| Qualys VMDR/CSAM | Custom MCP | get_vulnerabilities, get_asset_details, search_cves, get_detection_details |
| Prisma CSPM | Custom MCP | get_alerts, get_resources, get_compliance, search_config |
| Prisma Compute | Custom MCP | get_images, get_vulnerabilities, get_compliance, get_incidents |
| Cortex XDR | Custom MCP | get_alerts, get_incidents, get_endpoints, search_threats |
| CrowdStrike | Custom MCP | get_detections, get_incidents, get_indicators, search_threats |
| WIZ (planned) | Custom MCP | get_issues, get_resources, get_attack_paths |

**Build estimate: ~40 hours total for all custom MCP servers**

---

# Extensibility — Adding or Removing Tools

## How Flexible Is the Architecture?

| Scenario | Effort | Impact on Existing System |
|----------|--------|--------------------------|
| Add new tool (existing node types e.g. WIZ) | Low — 8–16 hrs per MCP server | None |
| Remove a tool (e.g. swap CrowdStrike for SentinelOne) | Low — rebuild MCP, remap to same node types | None |
| Add new intel source (PDF / feed) | Very low — configure pipeline source | None |
| Add tool with new entity types (e.g. OT/ICS) | Medium — schema extension needed | Low with testing |
| Add new data category (e.g. dark web) | Medium-High — new node types + extraction prompts | Low with testing |

**The graph stores data in node types — not tool-specific formats. Swapping the source tool does not break anything downstream.**

---

# Future Roadmap — Three Horizons

## Horizon 1 — Complete the Foundation (Months 1–3)

| Improvement | Why It Matters |
|-------------|----------------|
| Identity Layer (Okta / Entra ID) | Lateral movement is invisible without identity in the graph |
| CI/CD Provenance (GitHub / Jenkins) | Supply chain attacks undetectable without this lane |
| Network Flow (VPC logs) | Real reachability vs assumed reachability |
| WIZ Integration | Multi-cloud CSPM coverage |

## Horizon 2 — Reactive to Predictive (Months 4–12)

| Improvement | Why It Matters |
|-------------|----------------|
| Automated Detection Engineering | One-click proposed detection rules from generated hunts |
| Predictive Exposure Scoring | Early warning before a report about you drops |
| Automated IR Playbook Generation | Draft containment steps grounded in your own postmortems |
| Fine-Tuned Extraction Model | Better NER accuracy on your internal corpus language |

## Horizon 3 — Long-Term Vision (Months 12–24)

| Improvement | Why It Matters |
|-------------|----------------|
| Autonomous Purple Team Simulation | Continuous automated adversarial testing — nobody has shipped this yet |
| Federated Multi-Entity Graph | M&A exposure assessments across all entities simultaneously |
| ISAC Trusted Intel Sharing | Safe community sharing with TLP enforced by architecture |
| Persistent Conversational Analyst | AI analyst with investigation memory and proactive surfacing |

---

# Build Timeline — 10 Weeks, Two Parallel Tracks

## Operational Track

| Phase | Weeks | Deliverable |
|-------|-------|-------------|
| O1 — Foundation | Week 1 | Neo4j deployed, Claude API, schema design |
| O2 — MCP Integration | Weeks 2–4 | All tool MCP servers live |
| O3 — Operational AI | Weeks 4–6 | UC1 Entity Resolution, UC2 Attack Path, UC3 Risk Context |
| O4 — Expansion | Weeks 6–8 | Identity, CI/CD, network flow lanes added |

## Intel / RAG Track

| Phase | Weeks | Deliverable |
|-------|-------|-------------|
| I1 — Corpus Ingestion | Weeks 2–3 | Pipeline live, 50–100 seed reports ingested |
| I2 — Extraction Pipeline | Weeks 3–5 | STIX NER, ATT&CK tagging, Mention edges |
| I3 — Hybrid Retrieval | Weeks 5–7 | Vector + graph retrieval, citation enforcement |
| I4 — Community Summarisation | Weeks 7–9 | Leiden detection, global query support |
| I5 — Bridge & Use Cases | Weeks 8–10 | UC4–UC8 live, hunt query generation, coverage gaps |

---

# Decision Points

## Three Go / No-Go Gates

**Week 4 Demo**
Operational entity resolution working. Intel extraction running on 50 reports.
→ Continue or course-correct on schema and MCP integration.

**Week 7 Demo**
Hybrid retrieval delivering cited answers. Hunt queries being generated.
→ Continue to community summarisation or stop here if sufficient.

**Week 10 Review**
Full system end-to-end. Decide on production hardening and Horizon 1 expansion.
→ Identity, CI/CD, network flow lanes, WIZ integration.

---

# Summary

## What We Are Building

A **Security Knowledge Graph** backed by Neo4j with **GraphRAG** on top — connecting your operational posture data and your threat intelligence corpus so analysts can ask questions in plain English and get cited, grounded answers in seconds instead of hours.

| Aspect | Summary |
|--------|---------|
| Problem | Fragmented posture data + unoperationalized threat intel |
| Solution | Unified graph + GraphRAG + agentic retrieval layer |
| Unique value | Bridge queries spanning posture AND intel in one answer |
| Cost | $40–75K Year 1, then $8–15K/year ongoing |
| Timeline | 10 weeks, two parallel tracks |
| ROI | 98% faster TI operationalization. 50% analyst capacity recovered |
| Extensibility | Add/remove tools and intel sources with low effort — no rebuild |
| Innovation | Full posture + intel + GraphRAG + citation enforcement — not published anywhere |
| Next step | Approve build, assign team, Week 1 kickoff |
