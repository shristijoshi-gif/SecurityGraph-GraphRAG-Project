# Product Requirements Document
## Security Knowledge Graph with GraphRAG

**Document Version:** 1.0  
**Source Brief:** SecurityLed / Strategy Brief v3.0 (2026-05-12)  
**Status:** Draft  
**Audience:** Engineers, DevOps, Security Architects  
**Classification:** Internal Use Only

---

## Table of Contents

1. [Product Overview](#1-product-overview)
2. [Problem Statement](#2-problem-statement)
3. [Goals and Non-Goals](#3-goals-and-non-goals)
4. [User Personas](#4-user-personas)
5. [Functional Requirements](#5-functional-requirements)
6. [Non-Functional Requirements](#6-non-functional-requirements)
7. [Integration Requirements](#7-integration-requirements)
8. [Data Requirements](#8-data-requirements)
9. [Acceptance Criteria](#9-acceptance-criteria)
10. [Out of Scope](#10-out-of-scope)
11. [Dependencies and Risks](#11-dependencies-and-risks)

---

## 1. Product Overview

The Security Knowledge Graph with GraphRAG is an analyst-facing intelligence and posture correlation platform built on a Neo4j graph database with a GraphRAG retrieval layer on top. It ingests structured posture data from operational security tools (Qualys, Prisma CSPM, Prisma Compute/Kubernetes, Cortex XDR, CrowdStrike) and unstructured threat intelligence documents (vendor TI reports, CISA advisories, MITRE ATT\&CK, internal IR postmortems), stores them as a unified knowledge graph using STIX 2.1 as the intel schema backbone, and exposes both data sets through a natural-language query interface powered by Claude. Answers are grounded in cited source text and graph traversal paths — every factual claim must reference a chunk ID or graph path, and uncited claims are rejected and regenerated. The intended users are SOC analysts, threat intelligence analysts, and security managers who need cross-tool posture context and operationalized threat intelligence without spending hours on manual data wrangling.

---

## 2. Problem Statement

### Problem A — Posture Correlation

Security posture data is fragmented across tools that share no common data model.

| Challenge | Impact | Concrete Example |
|---|---|---|
| Data silos | No single view of asset risk | Qualys reports CVE-2024-1234 on a server; Qualys alone cannot confirm whether that server is internet-facing |
| Manual correlation | 60–70% of analyst time consumed by data wrangling | Analysts manually match IP addresses across 4 tools, then check reachability separately |
| Alert fatigue | True attack paths buried under noise | 5,000 open CVEs; analysts cannot identify the 50 that compose real attack chains |
| No blast radius mapping | Incident response delayed by exposure enumeration | Log4Shell dropped at 9 PM — 3 days to map full exposure |
| Stale data | Posture decisions made on outdated state | Posture changes hourly; environment is refreshed weekly |

**Without this solution:** Blast radius mapping for a critical vulnerability takes 3 days. Most incoming TI reports are never processed due to time cost.

**With this solution:** Blast radius mapping takes under 10 minutes. TI report operationalization drops from 8–12 hours to 5–10 minutes; every report gets processed.

---

### Problem B — Intel Operationalization

Threat intelligence exists as prose documents that analysts must manually parse, map, and translate into operational queries.

| Challenge | Impact | Concrete Example |
|---|---|---|
| TI reports are unstructured prose | 8–12 hours per report to extract and map TTPs | Mandiant publishes on UNC1069 — 12 hours to pull TTPs and map to our environment |
| No hunt query generation | Each hunt requires 1–2 hours of manual translation before hunting begins | TTP extracted from report → analyst writes KQL/XQL/SPL by hand |
| No retrospective correlation | Historical tradecraft comparisons require reading every prior postmortem | 'Have we seen this before?' has no automated answer |
| No detection coverage mapping | TTPs from intel never compared against detection inventory | Coverage gaps are unknown until after a breach |
| No provenance on analyst conclusions | Audit trail for decisions does not exist | Analyst conclusions cannot be traced back to source material |

---

## 3. Goals and Non-Goals

### Goals — What the System SHALL Do

- Ingest and normalize posture data from Qualys, Prisma CSPM, Prisma Compute, Cortex XDR, and CrowdStrike into a unified Neo4j graph
- Ingest, parse, chunk, embed, and extract entities and relations from threat intelligence documents (PDF, HTML, Markdown, DOCX)
- Tag extracted techniques with MITRE ATT\&CK T-IDs
- Enforce STIX 2.1 as the schema backbone for all intel-side entities
- Bridge operational and intel data through shared keys: CVE ID, IP address, file hash, software product name
- Provide hybrid retrieval combining vector similarity search and graph traversal
- Return answers via Claude where every factual claim cites a source chunk ID or graph path; enforce citation at generation time; regenerate uncited claims
- Enforce TLP (Traffic Light Protocol) data handling controls on all retrieved content
- Support the eight use cases defined in this document (UC1–UC8)
- Generate community summaries using Leiden algorithm for global analytical queries
- Deliver a working POC within 6 weeks and production system within 10 weeks

### Non-Goals — What the System SHALL NOT Do

- **Real-time blocking:** The system does not take any automated blocking or firewall action
- **Automated remediation:** The system does not patch, reconfigure, or remediate any asset
- **Active penetration testing:** The system does not perform offensive probing of any environment
- **Replace existing tools:** Qualys, Prisma, Cortex XDR, and CrowdStrike remain the authoritative sources; this system reads from them
- **Replace the TI program:** This system operationalizes analyst output; it does not replace human intelligence judgment
- **Automatic patching:** No patch deployment or change management actions are performed

---

## 4. User Personas

### Persona 1 — SOC Analyst

| Attribute | Detail |
|---|---|
| Role | Tier 2/Tier 3 analyst triaging alerts and investigating incidents |
| Primary pain today | Spends 60–70% of shift correlating the same asset across Qualys, Prisma, and Cortex XDR by hand; no single view of whether a vulnerable asset is exposed |
| What they need from this product | Ask in plain English: "Which vulnerable hosts are internet-facing and targeted by active campaigns?" and receive a cited answer with graph-backed evidence in under 10 seconds; get attack path analysis without manually chaining tools; generate blast radius maps in minutes, not days |

---

### Persona 2 — Threat Intelligence Analyst

| Attribute | Detail |
|---|---|
| Role | Analyst responsible for ingesting vendor TI reports, CISA advisories, and internal IR postmortems and translating them into actionable output |
| Primary pain today | Each TI report takes 8–12 hours to manually extract TTPs, map to the environment, and generate hunt queries; most reports are never processed due to backlog |
| What they need from this product | Submit a TI report PDF and receive an exposure analysis with cited sources and environment-scoped KQL/XQL/SPL hunt queries in 5–10 minutes; run retrospective correlation against all prior postmortems automatically; identify detection coverage gaps without manual set comparison |

---

### Persona 3 — Security Manager

| Attribute | Detail |
|---|---|
| Role | Manager or VP responsible for security posture reporting, risk prioritization, and program metrics |
| Primary pain today | Risk prioritization relies on raw CVSS scores with no context; cannot answer "what are our top 10 risk chains?" without a multi-day analyst effort; detection coverage gaps are unknown |
| What they need from this product | Context-aware risk prioritization that surfaces a CVSS 6.5 internet-facing asset over a CVSS 9.0 isolated one; trend and sector summaries that answer dominant-TTP questions; a measurable reduction in MTTR and analyst hours on data wrangling |

---

## 5. Functional Requirements

### FR-01 to FR-05 — Operational Track: Data Ingestion

**FR-01 — Qualys Integration**  
The system SHALL ingest vulnerability and asset data from Qualys via MCP server. The integration MUST support: `qualys_get_vulnerabilities`, `qualys_get_asset_details`, `qualys_search_cves`, `qualys_get_detection_details`. Ingested data SHALL be mapped to `Asset` and `Vulnerability` node types in Neo4j and linked via `HAS_VULN` edges.

**FR-02 — Prisma CSPM Integration**  
The system SHALL ingest cloud configuration alert and compliance data from Prisma CSPM via MCP server. The integration MUST support: `prisma_get_alerts`, `prisma_get_resources`, `prisma_get_compliance`, `prisma_search_config`. Ingested data SHALL be mapped to `CloudResource` and `Misconfiguration` node types.

**FR-03 — Prisma Compute / Kubernetes Integration**  
The system SHALL ingest container vulnerability, image, compliance, and incident data from Prisma Compute via MCP server. The integration MUST support: `prisma_compute_get_images`, `prisma_compute_get_vulnerabilities`, `prisma_compute_get_compliance`, `prisma_compute_get_incidents`. Ingested data SHALL be mapped to `Container` node types.

**FR-04 — Cortex XDR Integration**  
The system SHALL ingest alert, incident, endpoint, and threat data from Cortex XDR via MCP server. The integration MUST support: `cortex_get_alerts`, `cortex_get_incidents`, `cortex_get_endpoints`, `cortex_search_threats`. Ingested data SHALL be mapped to `ThreatAlert` node types.

**FR-05 — CrowdStrike Integration**  
The system SHALL ingest threat and endpoint data from CrowdStrike via MCP server. Ingested data SHALL be mapped to `ThreatAlert` node types and linked to relevant `Asset` nodes via shared identifiers (IP, hostname, hash).

---

### FR-06 to FR-12 — Intel Corpus Ingestion Pipeline

**FR-06 — Source Acquisition**  
The system SHALL acquire intelligence documents from the following source types: vendor TI reports (PDF, DOCX, HTML), CISA advisories, MITRE ATT\&CK framework data, and internal IR postmortems (Markdown, DOCX). Acquisition SHALL support both scheduled pull and manual upload.

**FR-07 — Document Parsing**  
The system SHALL parse ingested documents from the following formats: PDF, HTML, Markdown, DOCX. Parsed output SHALL preserve document structure (title, section headings, body text) as metadata on resulting `Report` nodes.

**FR-08 — Semantic Chunking**  
The system SHALL split parsed documents into semantic chunks of 500–1,500 tokens with configurable overlap. Each chunk SHALL be stored as a `Chunk` node in Neo4j with a `PART_OF` edge to its parent `Report` node. Chunk boundaries SHALL respect sentence boundaries and SHALL NOT split mid-sentence.

**FR-09 — Embedding Generation**  
The system SHALL generate vector embeddings for each `Chunk` node using voyage-3 or text-embedding-3-large. Embeddings SHALL be stored in a vector index in Neo4j and SHALL be used as the primary vector retrieval index.

**FR-10 — LLM-Driven NER and Relation Extraction**  
The system SHALL perform named entity recognition (NER) on each chunk using Claude, extracting entities that conform to STIX 2.1 types and ATT\&CK schema (threat actors, campaigns, malware, techniques, IOCs, sectors, geographies). The system SHALL extract relations between entities with confidence scores. Extracted entities SHALL be created as nodes; relations SHALL be created as edges. IOCs SHALL be defanged on storage and refanged on retrieval as required.

**FR-11 — ATT\&CK Technique Tagging**  
The system SHALL tag all extracted techniques with MITRE ATT\&CK T-IDs (e.g., T1059.001). Each `Technique` node SHALL carry the canonical T-ID as a required property. Tagging SHALL be performed during the extraction pipeline, not as a post-process.

**FR-12 — Graph Load and Coreference Resolution**  
The system SHALL perform coreference resolution across chunks within a document before graph load, merging references to the same entity into a single node. The system SHALL load all extracted nodes and edges into Neo4j and update the vector index atomically per document. Failed loads SHALL be logged and SHALL NOT corrupt existing graph state.

---

### FR-13 to FR-17 — Hybrid Retrieval

**FR-13 — Vector Search (Semantic Recall)**  
The system SHALL embed incoming analyst queries and perform top-k semantic recall against the chunk vector index. The value of k SHALL be configurable. Results SHALL include chunk text, source document metadata, and relevance score.

**FR-14 — Graph Traversal**  
The system SHALL identify entities mentioned in top-k semantic recall results via `Mention` edges and perform n-hop graph traversal outward from those entities. Traversal SHALL span both the intel-side and operational-side of the graph. The hop depth SHALL be configurable with a default of 2.

**FR-15 — Re-Ranking**  
The system SHALL re-rank the candidate subgraph and chunk set for relevance to the original query before passing context to Claude. Re-ranking SHALL consider both semantic similarity and graph path relevance.

**FR-16 — Citation Enforcement**  
The system SHALL enforce a citation contract on all Claude-generated answers. Every factual claim in a response MUST cite either a chunk ID or a graph path. The system SHALL detect uncited claims and SHALL reject and regenerate the response until citation compliance is achieved. The citation contract SHALL be enforced at the prompt level, not post-hoc.

**FR-17 — TLP Enforcement**  
The system SHALL enforce TLP (Traffic Light Protocol) data handling controls on all retrieved content. `Chunk` and `Report` nodes SHALL carry a TLP classification property. Retrieved content SHALL only be surfaced to users with appropriate TLP clearance. TLP:RED content SHALL NOT be included in responses to users without explicit authorization.

---

### FR-18 to FR-25 — Use Cases

**FR-18 — UC1: Entity Resolution**  
The system SHALL correlate the same physical or logical asset across multiple operational tools using shared identifiers: IP address, hostname, and tags. A query for a given asset SHALL return a unified node view aggregating all tool-reported properties, vulnerabilities, misconfigurations, and alerts associated with that asset.

**FR-19 — UC2: Attack Path Analysis**  
The system SHALL evaluate joint exploitability of vulnerabilities and misconfigurations on an asset or asset group, score attack chains, and return ranked attack paths. Attack path scoring SHALL account for both individual vulnerability severity and configuration context (e.g., network exposure, privilege level).

**FR-20 — UC3: Risk Contextualization**  
The system SHALL perform context-aware risk re-prioritization. A CVSS 6.5 vulnerability on an internet-facing asset SHALL rank higher than a CVSS 9.0 vulnerability on an isolated, non-reachable asset. Contextual factors used in re-prioritization SHALL include: network exposure, asset criticality, presence of active threat activity, and known exploitation status.

**FR-21 — UC4: TI Report Operationalization**  
The system SHALL accept a TI report document as input and return a cited exposure analysis that maps extracted TTPs to assets in the operational graph. The output SHALL identify which assets in the environment are at risk based on the TTPs described in the report and SHALL cite the specific report chunks that support each finding.

**FR-22 — UC5: Hunt Query Generation**  
The system SHALL generate environment-scoped hunt queries in KQL, XQL, and SPL formats from TTPs extracted from intel reports. Generated queries SHALL be scoped to the organization's data sources and asset inventory. Each generated query SHALL cite the TTP and source chunk that drove its generation.

**FR-23 — UC6: Retrospective Correlation**  
The system SHALL answer retrospective tradecraft queries (e.g., "Have we seen this tradecraft before?") by searching the internal IR postmortem corpus. Results SHALL identify prior incidents, campaigns, or techniques that match the queried tradecraft and SHALL cite the relevant postmortem chunks.

**FR-24 — UC7: Trend and Sector Analysis**  
The system SHALL answer dominant-TTP and sector-trend questions using community summaries generated from the intel corpus. Queries SHALL be answerable at the community level (e.g., "What are the dominant TTPs targeting financial sector in the last 90 days?") without requiring full graph traversal on every query.

**FR-25 — UC8: Detection Coverage Gap Mapping**  
The system SHALL compute the set difference between TTPs present in the intel corpus and techniques covered by the current detection inventory. The output SHALL be a ranked list of detection gaps, each citing the source reports that establish the TTP's relevance to the organization.

---

### FR-26 to FR-28 — Community Summarization

**FR-26 — Community Detection**  
The system SHALL run the Leiden community detection algorithm over the intel-side graph to identify densely connected entity clusters. Community detection SHALL be re-run on a configurable schedule as new documents are ingested.

**FR-27 — Hierarchical Summarization**  
The system SHALL generate natural-language summaries for each detected community using Claude, creating `CommunitySummary` nodes in the graph. Summaries SHALL be hierarchical: leaf-level summaries for individual communities and roll-up summaries for parent clusters. Every community summary SHALL cite the source chunks that contributed to it.

**FR-28 — Global Query Routing**  
The system SHALL route global/trend queries (e.g., sector-level TTP questions) to community summary nodes rather than performing full graph traversal. The retrieval layer SHALL determine at query time whether to route to community summaries or perform direct retrieval based on query type classification.

---

## 6. Non-Functional Requirements

### Performance

| Requirement | Target |
|---|---|
| Query response time (end-to-end, NL query to cited answer) | < 10 seconds for 95th percentile |
| TI report ingestion time (document → nodes in graph) | < 5 minutes for documents up to 50 pages |
| Vector index query latency | < 500 ms for top-k retrieval |
| Graph traversal latency (2-hop) | < 2 seconds |

### Availability

| Requirement | Target |
|---|---|
| System availability during business hours | 99% uptime |
| Scheduled ingestion jobs | MUST complete within defined maintenance windows and MUST NOT impact query availability |
| Failed ingestion jobs | MUST log failure, alert on-call, and MUST NOT corrupt graph state |

### Scalability

| Requirement | Target |
|---|---|
| Graph node capacity | > 10 million nodes without performance degradation |
| Concurrent analyst queries | Minimum 10 concurrent sessions |
| Intel corpus size | > 10,000 documents |

### Security

| Requirement | Detail |
|---|---|
| Neo4j access control | Role-based access control (RBAC) enforced at the database layer |
| Authentication | MFA required for all user-facing access |
| Encryption at rest | All Neo4j data and vector index storage SHALL be encrypted at rest |
| Encryption in transit | All API calls (MCP servers, LLM API, embedding API) SHALL use TLS 1.2 or higher |
| Secret management | API keys and credentials SHALL be stored in a secrets manager; no credentials in source code or configuration files |

### Compliance

| Requirement | Detail |
|---|---|
| TLP enforcement | Enforced at retrieval time per FR-17; TLP classification is a required property on all intel nodes |
| Data handling | Intel documents classified TLP:RED SHALL NOT be stored in shared indexes; they require isolated index partitions |
| Audit logging | All analyst queries, retrieved chunks, and generated answers SHALL be logged with user ID and timestamp |
| Data residency | All data SHALL remain within the organization's infrastructure boundary; no external data exfiltration via LLM prompts containing raw customer data without review |

---

## 7. Integration Requirements

### MCP Server Inventory

| Tool | MCP Type | Key Functions | Estimated Build Hours |
|---|---|---|---|
| Qualys | Custom MCP | `qualys_get_vulnerabilities`, `qualys_get_asset_details`, `qualys_search_cves`, `qualys_get_detection_details` | ~8 hours |
| Prisma CSPM | Custom MCP | `prisma_get_alerts`, `prisma_get_resources`, `prisma_get_compliance`, `prisma_search_config` | ~8 hours |
| Prisma Compute / K8s | Custom MCP | `prisma_compute_get_images`, `prisma_compute_get_vulnerabilities`, `prisma_compute_get_compliance`, `prisma_compute_get_incidents` | ~8 hours |
| Cortex XDR | Custom MCP | `cortex_get_alerts`, `cortex_get_incidents`, `cortex_get_endpoints`, `cortex_search_threats` | ~8 hours |
| CrowdStrike | Custom MCP | Threat and endpoint data retrieval | ~8 hours |
| **Total custom MCP build** | | | **~40 hours** |

### LLM and Embedding APIs

| Service | Purpose | Notes |
|---|---|---|
| Claude API | NER extraction, relation extraction, answer generation, community summarization | Citation contract enforced at prompt layer |
| voyage-3 or text-embedding-3-large | Chunk embedding generation, query embedding | Selection to be confirmed at project kickoff |

### Graph Database

| Component | Specification |
|---|---|
| Database | Neo4j (self-hosted) |
| Vector index | Native Neo4j vector index |
| Schema enforcement | STIX 2.1 for intel entities; custom schema for operational entities |

---

## 8. Data Requirements

### Node Types

| Node Type | Track | Description |
|---|---|---|
| Asset | Operational | Physical or virtual host ingested from Qualys, Cortex XDR, or CrowdStrike |
| Vulnerability | Bridge | CVE-identified vulnerability; bridges operational posture and intel corpus |
| CloudResource | Operational | Cloud resource ingested from Prisma CSPM |
| Misconfiguration | Operational | Configuration finding ingested from Prisma CSPM |
| Container | Operational | Container image or running container from Prisma Compute |
| ThreatAlert | Operational | Alert or incident from Cortex XDR or CrowdStrike |
| Report | Intel | Source intelligence document (vendor report, advisory, postmortem) |
| Chunk | Intel | Semantic chunk derived from a Report; carries embedding vector |
| ThreatActor | Intel | Named threat group or actor (STIX 2.1: threat-actor) |
| Campaign | Intel | Named threat campaign (STIX 2.1: campaign) |
| Malware | Intel | Malware family or sample (STIX 2.1: malware) |
| Technique | Intel | MITRE ATT\&CK technique with T-ID |
| IOC | Bridge | Indicator of compromise (IP, hash, domain); bridges intel and operational |
| Sector | Intel | Industry vertical targeted by campaigns or actors |
| Geography | Intel | Geographic region associated with campaigns or actors |
| AttackPath | Generated | Computed attack chain from vulnerability + misconfiguration analysis |
| CommunitySummary | Generated | Natural-language summary of a Leiden-detected entity community |

### Key Edge / Relationship Types

| Edge | From | To | Description |
|---|---|---|---|
| HAS_VULN | Asset | Vulnerability | Asset has a known vulnerability |
| HAS_MISCONFIGURATION | CloudResource | Misconfiguration | Cloud resource has a configuration finding |
| PART_OF | Chunk | Report | Chunk belongs to source report |
| MENTIONS | Chunk | ThreatActor / Malware / Technique / IOC | Chunk references this entity |
| USES | ThreatActor / Campaign | Technique / Malware | Actor or campaign uses this technique or malware |
| TARGETS | ThreatActor / Campaign | Sector / Asset / Geography | Actor or campaign targets this sector or asset |
| INDICATES | IOC | ThreatActor / Campaign / Malware | IOC is attributed to this entity |
| OBSERVED_ON | ThreatAlert | Asset | Alert was observed on this asset |
| BRIDGES | IOC / Vulnerability | Asset / Chunk | Shared identifier bridges intel and operational nodes |
| MEMBER_OF | ThreatActor / Technique | CommunitySummary | Entity belongs to this community |

### Data Quality Prerequisites

- Asset records from all operational tools MUST carry at least one of: IP address, hostname, or unique asset tag to enable entity resolution (FR-18)
- Vulnerability records MUST carry a CVE ID to enable bridging to the intel corpus
- Intel documents MUST be complete, machine-readable files; scanned image-only PDFs require OCR pre-processing before ingestion
- IOC values MUST be defanged on storage (e.g., `hxxp://` notation for URLs, bracket notation for IPs) and refanged on retrieval
- All ingested intel documents MUST have a TLP classification assigned before indexing; documents without TLP classification SHALL default to TLP:AMBER

---

## 9. Acceptance Criteria

### Phase 1 — POC (Weeks 1–6)

| # | Acceptance Criterion |
|---|---|
| AC-P1-01 | Neo4j instance deployed and accessible; RBAC and encryption at rest confirmed |
| AC-P1-02 | At least one operational tool (Qualys recommended) successfully ingesting data into graph via MCP server; Asset and Vulnerability nodes created with correct schema |
| AC-P1-03 | Intel corpus ingestion pipeline complete: at least 20 documents parsed, chunked, embedded, and loaded into graph with entity extraction |
| AC-P1-04 | ATT\&CK T-ID tagging confirmed on at least 80% of extracted Technique nodes |
| AC-P1-05 | Hybrid retrieval returns results for a test query set: vector recall + graph traversal both contributing to candidate set |
| AC-P1-06 | Citation enforcement active: a test set of 20 queries produces zero uncited factual claims in final answers |
| AC-P1-07 | UC1 (Entity Resolution) and UC4 (TI Report Operationalization) demonstrate end-to-end functionality with live data |

### Phase 2 — Production (Weeks 7–10)

| # | Acceptance Criterion |
|---|---|
| AC-P2-01 | All five operational tool integrations (Qualys, Prisma CSPM, Prisma Compute, Cortex XDR, CrowdStrike) ingesting data on scheduled intervals |
| AC-P2-02 | All eight use cases (UC1–UC8) functional and validated against real analyst queries |
| AC-P2-03 | Community detection (Leiden) executed over full intel corpus; CommunitySummary nodes present in graph; global trend queries routing to summaries |
| AC-P2-04 | TLP enforcement validated: TLP:RED content confirmed inaccessible to users without RED authorization |
| AC-P2-05 | Query response time < 10 seconds confirmed under simulated concurrent load (10 users) |
| AC-P2-06 | Audit log confirmed active: all queries, retrieved chunks, and answers logged with user ID and timestamp |
| AC-P2-07 | Hunt queries (UC5) generated in KQL, XQL, and SPL and reviewed by TI analyst for accuracy |

### 12-Month KPIs

| KPI | Target | Measurement Method |
|---|---|---|
| Time to operationalize TI report | < 15 minutes | Timed end-to-end from PDF upload to cited exposure analysis |
| TI reports processed per quarter | 100+ | Count of Report nodes created per quarter |
| Hunt queries generated per quarter | 30+ | Count of hunt queries produced via UC5 |
| Analyst time on data wrangling | 50% reduction vs. baseline | Time-tracking comparison pre/post deployment |
| Detection coverage gaps closed in Year 1 | 20+ | Detections added based on UC8 gap output |
| MTTR improvement | 75–90% faster vs. baseline | Incident ticket open-to-close time comparison |
| Entity extraction accuracy | > 90% | Spot-check validation of extracted entities against source documents |
| Answer citation rate | 100% enforced | System-level enforcement; zero tolerance for uncited claims |
| Cross-track queries (intel + operational) as share of total | > 50% of analyst queries | Query log analysis |

---

## 10. Out of Scope

The following are explicitly excluded from this project. Any request to add these capabilities requires a separate project initiation and approval.

| Excluded Capability | Rationale |
|---|---|
| Real-time blocking or firewall rule generation | Out of charter; requires separate change management and approval workflow |
| Automated remediation of vulnerabilities or misconfigurations | Risk of unintended production impact; remediation remains a human decision |
| Active penetration testing or offensive probing | Out of charter; governed by separate pentesting program |
| Replacement of source tools (Qualys, Prisma, Cortex XDR, CrowdStrike) | This system is a read-only consumer of those tools; it does not replace them |
| Replacement of the human TI program | This system operationalizes and accelerates TI analyst work; it does not replace analyst judgment |
| Automatic patch deployment | Out of charter; patching is governed by change management |
| Real-time streaming ingestion from SIEM | Phase 1 and 2 use scheduled polling; streaming is a future phase consideration |
| End-user self-service onboarding of new data sources | New source integrations require engineering involvement in this version |

---

## 11. Dependencies and Risks

### Technical Dependencies

- API access to all five operational tools (Qualys, Prisma CSPM, Prisma Compute, Cortex XDR, CrowdStrike) with sufficient permissions for the required MCP functions
- Infrastructure to host Neo4j (self-hosted) and Python pipeline services
- Claude API access with sufficient rate limits for extraction and generation workloads
- Access to embedding API (voyage-3 or text-embedding-3-large)
- Python developer resource available for the full 10-week build period

### Risk Register

| # | Risk | Probability | Impact | Mitigation |
|---|---|---|---|---|
| R-01 | NER extraction quality below 90% threshold; LLM hallucinating entities not in source text | Medium | High | Validate extraction against 50-document gold set before full corpus run; implement confidence score threshold filter; human spot-check on first 500 extracted entities |
| R-02 | MCP server API access blocked or delayed by tool vendor permissions / procurement | Medium | High | Begin API access requests and credential provisioning in Week 1; identify fallback to CSV/SFTP export if live API is unavailable for POC |
| R-03 | Neo4j performance degradation as graph exceeds 10M nodes | Low | High | Benchmark at 1M, 5M, and 10M node counts during Phase 1; implement index tuning and query optimization before production load; define node archival policy |
| R-04 | Citation enforcement adds latency that pushes query response over 10-second SLA | Medium | Medium | Benchmark citation enforcement overhead in isolation during Phase 1; if latency budget exceeded, evaluate streaming response with citation post-validation as fallback |
| R-05 | Intel document quality issues (image-only PDFs, inconsistent formatting) block ingestion pipeline | Medium | Medium | Audit intel corpus before pipeline build; implement OCR pre-processing step for image PDFs; define a document quality gate with clear pass/fail criteria before ingestion |

---

*Document prepared from SecurityLed Strategy Brief v3.0 (2026-05-12). All requirements derived directly from source document. No content invented beyond structure and PRD formatting.*
