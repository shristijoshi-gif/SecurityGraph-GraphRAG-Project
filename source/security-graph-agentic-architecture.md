# Security Knowledge Graph + GraphRAG — Multi-Agent Architecture

**Version:** 1.0 | **Date:** 2026-05-18 | **Classification:** Internal Use Only  
**Audience:** Python developers implementing on the Anthropic SDK

---

## Table of Contents

1. [System Overview](#1-system-overview)
2. [ASCII Architecture Diagram](#2-ascii-architecture-diagram)
3. [Agent Specifications](#3-agent-specifications)
4. [Query Routing Logic](#4-query-routing-logic)
5. [Agent Handoff Protocol](#5-agent-handoff-protocol)
6. [Parallel vs Sequential Execution](#6-parallel-vs-sequential-execution)
7. [State Management](#7-state-management)
8. [Failure Handling](#8-failure-handling)
9. [Python Implementation Guide](#9-python-implementation-guide)
10. [Worked Example — UNC1069 Exposure Query](#10-worked-example--unc1069-exposure-query)

---

## 1. System Overview

This architecture spans two data tracks:

| Track | Sources | Purpose |
|---|---|---|
| **Operational** | Qualys, Prisma CSPM, Prisma Compute, Cortex XDR, CrowdStrike | "What does our environment look like right now?" |
| **Intel** | Mandiant/Unit 42/CrowdStrike TI reports, CISA advisories, MITRE ATT&CK, IR postmortems | "What do threat actors do, and how?" |

The system's primary value proposition is the **Bridge**: connecting intel TTPs to specific assets in the operational graph to answer "are we actually exposed to this threat?"

**Schema backbone:** STIX 2.1 for all intel entities, normalized to Neo4j node/relationship types.

**Retrieval layer:** Hybrid — vector search (embeddings on chunk text) + graph traversal (Cypher queries on relationship chains) + LLM synthesis (Claude) with mandatory citation enforcement.

**MCP servers:** Live API connectivity to each data source. Every agent that touches live data does so through a named MCP tool, not raw HTTP.

---

## 2. ASCII Architecture Diagram

```
ANALYST NATURAL LANGUAGE QUERY
            │
            ▼
┌───────────────────────────────────────────┐
│          ORCHESTRATOR AGENT               │
│          claude-opus-4-7                  │
│  - Query classification & routing         │
│  - Parallel execution management          │
│  - Citation chain assembly                │
│  - Final answer synthesis                 │
└──────┬────────┬──────────┬────────────────┘
       │        │          │
       │    [TLP CHECK]    │           ← TLP Enforcement runs BEFORE any source
       │        │          │             is loaded into any agent context
       ▼        ▼          ▼
┌──────────┐ ┌─────────┐ ┌──────────────┐
│  POSTURE │ │  INTEL  │ │    BRIDGE    │
│  AGENT   │ │  AGENT  │ │    AGENT     │
│ sonnet-  │ │ sonnet- │ │  opus-4-7    │
│  4-6     │ │  4-6    │ │              │
│          │ │         │ │ Cross-track  │
│ Cypher   │ │ Vector+ │ │ queries.     │
│ queries  │ │ graph   │ │ Calls Posture│
│ on ops   │ │ retriev.│ │ + Intel,     │
│ graph    │ │ on intel│ │ joins results│
│          │ │ corpus  │ │              │
└────┬─────┘ └────┬────┘ └──────┬───────┘
     │            │              │
     │            │              │
     ▼            ▼              ▼
┌──────────────────────────────────────────┐
│          CITATION VALIDATOR AGENT        │
│          claude-haiku-4-5                │
│  Last gate before answer reaches analyst │
│  Rejects any claim without source ref    │
└──────────────────────────────────────────┘
            │
            ▼
     CITED ANSWER TO ANALYST

═══════════════════════════════════════════
SUPPORTING AGENTS (invoked independently)
═══════════════════════════════════════════

┌──────────────────┐  ┌──────────────────┐
│  HUNT QUERY      │  │  COVERAGE GAP    │
│  AGENT           │  │  AGENT           │
│  sonnet-4-6      │  │  sonnet-4-6      │
│                  │  │                  │
│  TTP → KQL/      │  │  TTPs in corpus  │
│  XQL/SPL         │  │  minus detection │
│  scoped to org   │  │  inventory =     │
│                  │  │  prioritized gap │
└──────────────────┘  └──────────────────┘

┌──────────────────┐  ┌──────────────────┐
│  INGESTION       │  │  TLP ENFORCEMENT │
│  AGENT           │  │  AGENT           │
│  sonnet-4-6      │  │  haiku-4-5       │
│                  │  │                  │
│  Parse → Chunk   │  │  Checks TLP      │
│  → Embed → NER   │  │  before ANY      │
│  → STIX → Load   │  │  source enters   │
│                  │  │  context         │
└──────────────────┘  └──────────────────┘

═══════════════════════════════════════════
DATA LAYER
═══════════════════════════════════════════

┌─────────────────────────────────────────────────────────┐
│                    NEO4J GRAPH DATABASE                  │
│                                                          │
│  Operational Subgraph          Intel Subgraph            │
│  ┌─────────────────────┐      ┌─────────────────────┐   │
│  │ Asset nodes         │      │ STIX 2.1 entities   │   │
│  │ Vulnerability nodes │◄────►│ ThreatActor nodes   │   │
│  │ Finding nodes       │ BRIDGE│ TTP/Technique nodes │   │
│  │ Alert nodes         │ JOINS │ Malware nodes       │   │
│  │ Container nodes     │      │ Campaign nodes      │   │
│  │ CloudResource nodes │      │ Indicator nodes     │   │
│  └─────────────────────┘      └─────────────────────┘   │
└─────────────────────────────────────────────────────────┘

┌───────────────────┐    ┌───────────────────────────────┐
│  VECTOR STORE     │    │  MCP SERVERS (live APIs)       │
│  (embeddings on   │    │  ┌───────────┐ ┌───────────┐  │
│  intel chunks,    │    │  │  qualys   │ │  prisma   │  │
│  IR postmortems,  │    │  │  mcp      │ │  cspm mcp │  │
│  CISA advisories) │    │  └───────────┘ └───────────┘  │
└───────────────────┘    │  ┌───────────┐ ┌───────────┐  │
                         │  │  xdr mcp  │ │  crowdstr │  │
                         │  │           │ │  ike mcp  │  │
                         │  └───────────┘ └───────────┘  │
                         └───────────────────────────────┘
```

---

## 3. Agent Specifications

### 3.1 Orchestrator Agent

| Property | Value |
|---|---|
| **Model** | `claude-opus-4-7` |
| **Thinking** | `{"type": "adaptive"}` |
| **Effort** | `"xhigh"` |

**Role:** Receives the analyst's natural language query, classifies the query type, routes to the appropriate specialist agents (in parallel where possible), assembles all sub-results into a single cited answer, and enforces the citation validator as the final gate.

**Input:**
```python
{
    "query": str,                    # analyst's natural language question
    "session_id": str,               # for state tracking across multi-hop queries
    "analyst_clearance": str,        # e.g. "TLP:GREEN", "TLP:AMBER"
    "context": dict | None           # optional: prior conversation turns
}
```

**Output:**
```python
{
    "answer": str,                   # final synthesized answer
    "citations": list[CitationRef],  # every claim → source
    "confidence": float,             # 0.0 - 1.0
    "agents_invoked": list[str],     # audit trail
    "query_type": str,               # "posture" | "intel" | "bridge" | "hunt" | "gap"
    "session_id": str
}
```

**Tools the orchestrator calls:**
- `route_to_posture_agent(query, filters)` — dispatches to Posture Agent
- `route_to_intel_agent(query, filters)` — dispatches to Intel Agent
- `route_to_bridge_agent(query, asset_scope, threat_actor)` — dispatches to Bridge Agent
- `route_to_hunt_query_agent(ttp_list, platform_targets)` — dispatches to Hunt Query Agent
- `route_to_coverage_gap_agent(ttp_list, detection_inventory)` — dispatches to Coverage Gap Agent
- `validate_citations(answer_draft, citations)` — calls Citation Validator before returning
- `get_session_state(session_id)` — retrieves prior agent results for multi-hop

**When invoked:** Every analyst query. The orchestrator is the single entry point.

---

### 3.2 Posture Agent

| Property | Value |
|---|---|
| **Model** | `claude-sonnet-4-6` |
| **Thinking** | `{"type": "adaptive"}` |
| **Effort** | `"high"` |

**Role:** Answers questions about the current state of the organisation's environment — what assets exist, what vulnerabilities are present, what misconfigs are active, what alerts are firing — by translating natural language questions into Cypher queries against the operational subgraph.

**Input:**
```python
{
    "question": str,                 # e.g. "Which internet-facing assets have CVSS >= 9?"
    "filters": dict,                 # asset scope, time range, severity thresholds
    "max_results": int,              # cap on returned nodes (default 50)
    "session_id": str
}
```

**Output:**
```python
{
    "results": list[dict],           # Neo4j query results
    "cypher_queries_run": list[str], # for audit / citation
    "node_ids": list[str],           # Neo4j node IDs for graph traversal by Bridge
    "summary": str,                  # natural language summary of findings
    "citations": list[CitationRef],  # each finding → data source + timestamp
    "row_count": int
}
```

**Tools:**
- `neo4j_cypher(query: str) -> list[dict]` — executes read-only Cypher against operational subgraph
- `mcp_qualys_assets(filters: dict) -> list[dict]` — live asset/vuln data from Qualys MCP
- `mcp_prisma_cspm_findings(filters: dict) -> list[dict]` — live cloud misconfig findings
- `mcp_prisma_compute_alerts(filters: dict) -> list[dict]` — K8s/container alerts
- `mcp_xdr_alerts(filters: dict, severity: str) -> list[dict]` — Cortex XDR endpoint alerts
- `mcp_crowdstrike_indicators(ioc_type: str) -> list[dict]` — CrowdStrike threat indicators

**When invoked:** Orchestrator routes here when `query_type == "posture"`. Also called internally by Bridge Agent.

---

### 3.3 Intel Agent

| Property | Value |
|---|---|
| **Model** | `claude-sonnet-4-6` |
| **Thinking** | `{"type": "adaptive"}` |
| **Effort** | `"high"` |

**Role:** Answers questions about threat actor behaviour, TTPs, malware capabilities, and campaign context by querying the intel corpus via hybrid vector + graph retrieval. All results are citation-tagged to their source document with TLP classification verified before inclusion.

**Input:**
```python
{
    "question": str,                 # e.g. "What TTPs does UNC1069 use?"
    "entity_names": list[str],       # e.g. ["UNC1069", "DARKGATE"]
    "stix_types": list[str],         # filter by STIX object type
    "tlp_max": str,                  # caller's clearance ceiling
    "retrieval_depth": int,          # graph traversal hops (default 2)
    "session_id": str
}
```

**Output:**
```python
{
    "entities": list[STIXEntity],    # matched STIX nodes from graph
    "chunks": list[ChunkResult],     # vector-retrieved passages with scores
    "ttps": list[str],               # ATT&CK technique IDs (e.g. ["T1059.001"])
    "iocs": list[str],               # indicators from the intel
    "summary": str,
    "citations": list[CitationRef],  # chunk_id, doc_title, page, TLP, date
    "tlp_flags": dict                # which sources were TLP-filtered out
}
```

**Tools:**
- `neo4j_cypher_intel(query: str) -> list[dict]` — read-only Cypher on intel subgraph
- `vector_search(text: str, top_k: int, filters: dict) -> list[ChunkResult]` — hybrid vector + BM25
- `stix_entity_lookup(entity_name: str, stix_type: str) -> STIXEntity` — STIX node resolution
- `mitre_attack_lookup(technique_id: str) -> dict` — ATT&CK technique details
- `tlp_check(source_id: str, caller_clearance: str) -> bool` — enforces TLP before use

**When invoked:** Orchestrator routes here when `query_type == "intel"`. Also called internally by Bridge Agent and Hunt Query Agent.

---

### 3.4 Bridge Agent

| Property | Value |
|---|---|
| **Model** | `claude-opus-4-7` |
| **Thinking** | `{"type": "adaptive"}` |
| **Effort** | `"xhigh"` |

**Role:** Executes cross-track queries that span both the operational posture and the intel corpus — the system's primary value proposition. Given a threat actor, campaign, or TTP set, the Bridge Agent determines which specific organisational assets are exposed, maps the exposure chain, and produces an actionable risk statement. This requires complex multi-hop reasoning across both graph and vector results.

**Input:**
```python
{
    "query": str,                    # e.g. "Are we exposed to UNC1069's initial access TTPs?"
    "threat_scope": dict,            # threat actor / campaign / TTP list to investigate
    "asset_filters": dict,           # scope the posture side (e.g. internet-facing only)
    "tlp_max": str,
    "session_id": str
}
```

**Output:**
```python
{
    "exposed_assets": list[dict],    # assets with matched exposure paths
    "exposure_chains": list[dict],   # TTP → technique → asset → vuln/misconfig chain
    "risk_score": float,             # composite risk (0.0 - 10.0)
    "priority_actions": list[str],   # remediation steps, ordered by impact
    "summary": str,
    "citations": list[CitationRef],  # every claim has a source from either track
    "posture_results": dict,         # raw output from Posture Agent sub-call
    "intel_results": dict            # raw output from Intel Agent sub-call
}
```

**Tools:** The Bridge Agent delegates to Posture Agent and Intel Agent as sub-calls, then does the join reasoning itself. It also has direct access to:
- `neo4j_bridge_query(cypher: str) -> list[dict]` — queries that span both subgraphs via shared node keys (e.g. CVE IDs, technique IDs)
- `compute_exposure_path(asset_node_ids: list, ttp_ids: list) -> list[dict]` — graph path algorithm finding shortest attack path
- `risk_score_calculator(exposure_chains: list) -> float` — CVSS + exploitability + asset criticality

**When invoked:** Orchestrator routes here for queries that mention both an asset/environment dimension and a threat actor/TTP dimension simultaneously. Bridge Agent routes here directly for the most complex "which assets are exposed to threat X" queries.

---

### 3.5 Ingestion Agent

| Property | Value |
|---|---|
| **Model** | `claude-sonnet-4-6` |
| **Thinking** | `{"type": "adaptive"}` |
| **Effort** | `"high"` |

**Role:** Processes new documents (TI reports, CISA advisories, IR postmortems) from ingest to graph-ready STIX entities. Handles parsing, chunking, embedding, NER, entity resolution against existing graph nodes, TLP classification, and graph load — fully automated pipeline.

**Input:**
```python
{
    "document": bytes,               # raw document content
    "document_type": str,            # "ti_report" | "cisa_advisory" | "ir_postmortem"
    "source_org": str,               # e.g. "Mandiant", "Unit42", "CISA"
    "tlp_classification": str,       # "TLP:WHITE" | "TLP:GREEN" | "TLP:AMBER" | "TLP:RED"
    "document_metadata": dict        # title, date, author, original_url
}
```

**Output:**
```python
{
    "chunks_created": int,
    "stix_entities_created": int,
    "stix_entities_merged": int,     # resolved to existing nodes
    "graph_relationships_created": int,
    "vector_embeddings_created": int,
    "doc_id": str,                   # persistent document identifier
    "processing_errors": list[str]
}
```

**Tools:**
- `document_parser(content: bytes, doc_type: str) -> str` — PDF/DOCX/HTML → clean text
- `chunk_splitter(text: str, chunk_size: int, overlap: int) -> list[str]` — semantic chunking
- `embedding_generator(chunks: list[str]) -> list[list[float]]` — text → vector embeddings
- `ner_extractor(text: str) -> list[Entity]` — NER for threat actors, CVEs, IPs, domains, malware
- `stix_entity_resolver(entities: list[Entity]) -> list[STIXEntity]` — dedup/merge against graph
- `neo4j_batch_load(nodes: list, relationships: list) -> dict` — transactional graph write
- `vector_store_upsert(chunk_id: str, embedding: list[float], metadata: dict) -> bool`

**When invoked:** Event-driven — triggered by new document arrival in the ingest queue (not by analyst queries). Can also be invoked explicitly by the orchestrator if a user submits a document for analysis.

---

### 3.6 Hunt Query Agent

| Property | Value |
|---|---|
| **Model** | `claude-sonnet-4-6` |
| **Thinking** | `{"type": "adaptive"}` |
| **Effort** | `"high"` |

**Role:** Takes a set of ATT&CK technique IDs from the Intel Agent and generates production-ready hunt queries in KQL (Microsoft Sentinel / Defender), XQL (Cortex XDR), and SPL (Splunk), scoped to the organisation's specific asset inventory, hostname patterns, and known data sources.

**Input:**
```python
{
    "ttps": list[str],               # ATT&CK technique IDs e.g. ["T1059.001", "T1078"]
    "threat_actor": str,             # for context/naming
    "target_platforms": list[str],   # ["kql", "xql", "spl"] — which SIEM(s) to generate for
    "asset_scope": dict,             # hostnames, IP ranges, cloud accounts to scope queries
    "time_window_days": int,         # lookback window for the query
    "session_id": str
}
```

**Output:**
```python
{
    "queries": list[HuntQuery],      # each: platform, query_text, technique_id, notes
    "total_queries": int,
    "platforms_covered": list[str],
    "citations": list[CitationRef],  # TTP source for each query
    "tuning_notes": str              # false-positive reduction notes
}
```

**HuntQuery structure:**
```python
{
    "platform": str,                 # "kql" | "xql" | "spl"
    "technique_id": str,             # ATT&CK ID
    "technique_name": str,
    "query_text": str,               # ready-to-run query
    "data_sources_required": list[str],
    "expected_fp_rate": str,         # "low" | "medium" | "high"
    "source_citation": CitationRef
}
```

**Tools:**
- `mitre_attack_datasources(technique_id: str) -> list[str]` — what logs the TTP generates
- `asset_inventory_query(scope: dict) -> dict` — asset list from Posture Agent for scoping
- `kql_template_library(technique_id: str) -> str` — base KQL patterns per TTP
- `xql_template_library(technique_id: str) -> str` — base XQL patterns per TTP
- `spl_template_library(technique_id: str) -> str` — base SPL patterns per TTP
- `scope_query_to_org(query: str, asset_scope: dict, platform: str) -> str` — injects org-specific filters

**When invoked:** Orchestrator routes here when analyst asks for hunt queries, detection content, or query generation from a TI report.

---

### 3.7 Coverage Gap Agent

| Property | Value |
|---|---|
| **Model** | `claude-sonnet-4-6` |
| **Thinking** | `{"type": "adaptive"}` |
| **Effort** | `"high"` |

**Role:** Computes the set-difference between the TTPs present in the intel corpus (or a specific report) and the organisation's current detection inventory, then produces a prioritised gap list weighted by threat actor prevalence, asset exposure, and detection difficulty.

**Input:**
```python
{
    "ttp_scope": dict,               # source: "report:{doc_id}" | "actor:{name}" | "all"
    "detection_inventory": list[dict], # each: technique_id, tool, rule_name, status
    "asset_context": dict,           # for exposure-weighted prioritisation
    "session_id": str
}
```

**Output:**
```python
{
    "gaps": list[GapItem],           # prioritised list
    "coverage_percentage": float,    # % of in-scope TTPs with detection
    "critical_gaps": list[str],      # technique IDs with no coverage + high exposure
    "citations": list[CitationRef],
    "summary": str
}
```

**GapItem structure:**
```python
{
    "technique_id": str,
    "technique_name": str,
    "tactic": str,
    "threat_actors_using": list[str],
    "current_coverage": str,         # "none" | "partial" | "full"
    "priority_score": float,         # 0.0 - 10.0 (higher = more urgent)
    "recommended_data_sources": list[str],
    "source_citation": CitationRef
}
```

**Tools:**
- `fetch_ttp_corpus(scope: dict) -> list[str]` — all technique IDs in scope from intel graph
- `fetch_detection_inventory() -> list[dict]` — current detection rules from SIEM/EDR
- `set_difference(corpus_ttps: list, covered_ttps: list) -> list[str]` — gap computation
- `exposure_weight_score(technique_id: str, asset_context: dict) -> float` — exposure-based priority
- `threat_actor_prevalence(technique_id: str) -> dict` — how many actors use this TTP

**When invoked:** Orchestrator routes here for detection gap analysis, coverage assessment, or "what are we missing" questions.

---

### 3.8 Citation Validator Agent

| Property | Value |
|---|---|
| **Model** | `claude-haiku-4-5` |
| **Thinking** | none (disabled for speed) |
| **Effort** | N/A (not supported on Haiku 4.5) |

**Role:** The final gate before any answer reaches the analyst. Reviews the complete answer draft and its citation list. Verifies that every factual claim is backed by at least one citation with a valid source reference. Rejects the answer and triggers regeneration if any claim is unsupported. This agent is fast and cheap — it runs on every single query.

**Input:**
```python
{
    "answer_draft": str,             # the complete answer text
    "citations": list[CitationRef],  # proposed citations
    "strict_mode": bool              # True = reject if ANY claim uncited
}
```

**Output:**
```python
{
    "valid": bool,                   # True = answer passes, False = reject
    "uncited_claims": list[str],     # claims that lack citation (if any)
    "invalid_citations": list[str],  # citations pointing to non-existent sources
    "validation_notes": str,
    "approved_answer": str | None,   # populated only if valid == True
    "approved_citations": list[CitationRef] | None
}
```

**Tools:**
- `source_exists(citation_ref: CitationRef) -> bool` — verifies the source is in the knowledge base
- `claim_extractor(text: str) -> list[str]` — NLP extraction of factual claims from answer text
- `citation_matcher(claim: str, citations: list[CitationRef]) -> CitationRef | None`

**When invoked:** Mandatory final step on every query that produces an answer. Orchestrator calls this before returning any result to the analyst. If `valid == False`, orchestrator retries answer synthesis (max 2 retries before returning a partial answer with explicit warnings).

---

### 3.9 TLP Enforcement Agent

| Property | Value |
|---|---|
| **Model** | `claude-haiku-4-5` |
| **Thinking** | none (disabled for speed) |
| **Effort** | N/A (not supported on Haiku 4.5) |

**Role:** Checks the TLP classification of every intel source **before** that source is loaded into any agent's context. Acts as a pre-filter. Runs fast and runs first. No source with a TLP classification above the analyst's clearance level ever enters a context window.

**Input:**
```python
{
    "source_ids": list[str],         # document/chunk IDs being considered
    "analyst_clearance": str,        # caller's max TLP level
    "purpose": str                   # audit log: which agent is requesting this
}
```

**Output:**
```python
{
    "allowed_sources": list[str],    # source IDs cleared for use
    "blocked_sources": list[str],    # source IDs above clearance
    "block_reasons": dict,           # source_id → reason string
    "audit_log_entry": dict          # for security audit trail
}
```

**Tools:**
- `fetch_source_tlp(source_id: str) -> str` — retrieves TLP from metadata store
- `tlp_compare(source_tlp: str, caller_clearance: str) -> bool` — TLP hierarchy check
- `audit_log_write(entry: dict) -> None` — writes to immutable audit log

**When invoked:** Called by Intel Agent, Bridge Agent, and Hunt Query Agent **before** any source is included in retrieval results. The Orchestrator also calls it during initial query setup to establish which sources are available for the session.

---

## 4. Query Routing Logic

The Orchestrator classifies each query and routes it using this decision table:

| Query Characteristics | Classification | Agents Invoked | Execution |
|---|---|---|---|
| About assets, vulns, alerts, cloud config only | `posture` | Posture → Citation Validator | Sequential |
| About threat actors, TTPs, malware, campaigns only | `intel` | TLP Check + Intel → Citation Validator | Sequential |
| Mentions both a threat/actor AND assets/environment | `bridge` | TLP Check + Bridge (calls Posture + Intel internally) → Citation Validator | Bridge sequential; Posture+Intel parallel within Bridge |
| "Generate hunt queries" / "detection content" | `hunt` | TLP Check + Intel → Hunt Query → Citation Validator | Sequential |
| "Coverage gaps" / "what are we missing" / "detection gaps" | `gap` | TLP Check + Intel + Coverage Gap → Citation Validator | Intel + posture parallel, then Gap Agent |
| Multi-part queries with explicit separate questions | `composite` | Multiple agents in parallel per sub-question | Parallel per sub-question |

### Routing Prompt Template (inside Orchestrator)

```python
ROUTING_SYSTEM_PROMPT = """
You are the routing component of a security intelligence platform.

Classify the incoming query into EXACTLY ONE of these categories:
- posture: questions about our environment, assets, vulnerabilities, alerts, cloud config
- intel: questions about threat actors, TTPs, malware, campaigns, CVEs in threat context
- bridge: questions that require connecting threat intelligence to our specific environment
- hunt: requests to generate detection/hunt queries
- gap: requests to identify detection coverage gaps
- composite: a query with multiple distinct parts that each belong to different categories

Output valid JSON only:
{
    "query_type": "<category>",
    "confidence": 0.0-1.0,
    "posture_component": "<extracted posture sub-question or null>",
    "intel_component": "<extracted intel sub-question or null>",
    "threat_actor": "<named threat actor or null>",
    "asset_scope": "<asset filter description or null>",
    "reasoning": "<one sentence>"
}
"""
```

---

## 5. Agent Handoff Protocol

### Citation Reference Schema

Every agent that produces a claim must attach a `CitationRef`. This is the unit of trust in the system — it must be preserved intact through every handoff.

```python
from dataclasses import dataclass
from datetime import datetime
from typing import Optional

@dataclass
class CitationRef:
    citation_id: str           # UUID, unique per citation
    source_type: str           # "graph_node" | "vector_chunk" | "mcp_live" | "cypher_result"
    source_id: str             # Neo4j node ID, chunk ID, or MCP response ID
    doc_title: str             # human-readable source name
    doc_date: Optional[str]    # publication date (ISO 8601)
    page_or_section: Optional[str]
    tlp_classification: str    # the TLP of this specific source
    retrieval_timestamp: str   # when this was retrieved (ISO 8601)
    relevance_score: Optional[float]  # vector similarity if applicable
    quote_snippet: Optional[str]      # exact text that supports the claim (max 500 chars)
```

### Handoff Envelope

When one agent passes results to another (e.g., Bridge Agent receiving Posture + Intel results), all data travels in a `HandoffEnvelope`:

```python
@dataclass
class HandoffEnvelope:
    from_agent: str            # agent name that produced this
    to_agent: str              # intended recipient
    session_id: str            # shared across the entire query lifecycle
    query_id: str              # unique per sub-query
    payload: dict              # agent-specific result dict
    citations: list[CitationRef]  # ALL citations from this result
    confidence: float
    timestamp: str
    tlp_ceiling: str           # max TLP of any source in this result
```

**Rule:** Citations are NEVER stripped or summarised during handoff. If Bridge Agent calls Posture Agent, the posture citations pass through the Bridge Agent's output unchanged, tagged with their origin.

### Handoff Sequence for Bridge Query

```
Orchestrator → Bridge Agent
    envelope: {query, threat_scope, asset_filters}

Bridge Agent → Posture Agent (parallel dispatch)
    envelope: {asset_question derived from threat_scope}

Bridge Agent → Intel Agent (parallel dispatch)
    envelope: {intel_question about threat_scope}

Posture Agent → Bridge Agent
    envelope: {results, citations=[posture_citations]}

Intel Agent → Bridge Agent
    envelope: {results, citations=[intel_citations]}

Bridge Agent performs join reasoning
    citations = posture_citations + intel_citations + bridge_derivations

Bridge Agent → Orchestrator
    envelope: {joined_results, citations=[all_citations]}

Orchestrator → Citation Validator
    envelope: {answer_draft, citations=[all_citations]}

Citation Validator → Orchestrator
    envelope: {valid=True/False, approved_answer}
```

---

## 6. Parallel vs Sequential Execution

```
SEQUENTIAL (order matters):
┌──────────────────────────────────────────────────────────┐
│ 1. TLP Enforcement (always first — blocks if clearance   │
│    check fails)                                          │
│ 2. Specialist agents (Posture / Intel / Bridge)          │
│ 3. Citation Validator (always last — blocks on failure)  │
└──────────────────────────────────────────────────────────┘

PARALLEL (independent, can run simultaneously):
┌──────────────────────────────────────────────────────────┐
│ - Posture Agent + Intel Agent (within Bridge Agent)      │
│ - Multiple sub-questions in a composite query            │
│ - Hunt Query generation across different platforms       │
│   (KQL / XQL / SPL can be generated simultaneously)     │
│ - Coverage gap computation + posture query (in gap flow) │
└──────────────────────────────────────────────────────────┘
```

**Python implementation for parallel dispatch (within Bridge Agent):**

```python
import asyncio
import anthropic

async def bridge_parallel_dispatch(
    posture_question: str,
    intel_question: str,
    session_id: str,
    analyst_clearance: str
) -> tuple[dict, dict]:
    """
    Bridge Agent dispatches to Posture and Intel agents in parallel.
    Both calls run concurrently; we await both before joining.
    """
    client = anthropic.AsyncAnthropic()

    posture_task = asyncio.create_task(
        call_posture_agent(client, posture_question, session_id)
    )
    intel_task = asyncio.create_task(
        call_intel_agent(client, intel_question, session_id, analyst_clearance)
    )

    # Wait for both — if either fails, the exception propagates
    posture_result, intel_result = await asyncio.gather(
        posture_task, intel_task
    )
    return posture_result, intel_result
```

---

## 7. State Management

The orchestrator maintains a `QuerySession` object for the lifetime of a multi-agent query. This is an in-memory object (not persisted to Neo4j — that's the data layer, not session state).

```python
from dataclasses import dataclass, field
from typing import Optional
import time

@dataclass
class QuerySession:
    session_id: str
    original_query: str
    analyst_clearance: str
    start_time: float = field(default_factory=time.time)
    query_type: Optional[str] = None

    # Accumulated results from each agent
    posture_results: Optional[dict] = None
    intel_results: Optional[dict] = None
    bridge_results: Optional[dict] = None
    hunt_results: Optional[dict] = None
    gap_results: Optional[dict] = None

    # Citation chain — every citation from every agent, merged here
    all_citations: list[CitationRef] = field(default_factory=list)

    # TLP audit
    allowed_sources: list[str] = field(default_factory=list)
    blocked_sources: list[str] = field(default_factory=list)

    # Retry tracking
    citation_validation_attempts: int = 0
    MAX_CITATION_RETRIES: int = 2

    # Agent execution log
    agents_invoked: list[str] = field(default_factory=list)
    agent_timings: dict = field(default_factory=dict)

    def add_citation(self, citation: CitationRef):
        """Merge citations deduplicating on citation_id."""
        existing_ids = {c.citation_id for c in self.all_citations}
        if citation.citation_id not in existing_ids:
            self.all_citations.append(citation)

    def add_agent_result(self, agent_name: str, result: dict):
        """Log agent result and merge its citations."""
        setattr(self, f"{agent_name}_results", result)
        self.agents_invoked.append(agent_name)
        for citation in result.get("citations", []):
            self.add_citation(citation)
```

**Session scope:** One `QuerySession` per analyst query. For multi-hop conversational sessions (analyst asks a follow-up question), the session accumulates state across turns and prior agent results are available to subsequent routing decisions.

**State is not persisted.** Agent results and sessions are in-memory only. The Neo4j graph is the system of record for all knowledge — sessions are ephemeral query execution contexts.

---

## 8. Failure Handling

### Agent Timeout and Retry Matrix

| Agent | Timeout | Retry Policy | Fallback |
|---|---|---|---|
| Orchestrator | 120s | No retry (top-level handler) | Return partial answer with explicit warning |
| Posture Agent | 30s | 2 retries with exponential backoff | Return empty posture results + flag to analyst |
| Intel Agent | 45s | 2 retries | Return empty intel results + flag to analyst |
| Bridge Agent | 90s | 1 retry | Decompose into separate Posture + Intel calls, skip join |
| Ingestion Agent | 300s | 3 retries per stage (chunking/embedding/load separately) | Log failed doc ID, skip, continue |
| Hunt Query Agent | 60s | 2 retries | Return partial query list for completed platforms |
| Coverage Gap Agent | 60s | 2 retries | Return uncovered TTPs without priority scoring |
| Citation Validator | 15s | 2 retries | On 3rd failure, return answer with "CITATION VALIDATION FAILED" warning |
| TLP Enforcement | 5s | 3 retries | On failure, BLOCK ALL SOURCES (fail closed, not open) |

### Low-Confidence Results

If any agent returns `confidence < 0.5`:
1. Orchestrator flags the low-confidence portion in the final answer
2. Answer text is prefixed: `[LOW CONFIDENCE — based on limited data]`
3. Analyst is shown which data sources are missing or incomplete

### TLP Enforcement Failure

TLP Enforcement is the only agent that **fails closed** — if the TLP check cannot complete, no sources are permitted. This is a hard security requirement. The analyst receives an error explaining the TLP check failure rather than a potentially over-privileged answer.

### Citation Validation Failure Loop

```python
async def orchestrate_with_citation_retry(
    session: QuerySession,
    answer_draft: str,
    max_retries: int = 2
) -> dict:
    """
    Citation validator is the last gate. If it fails, regenerate.
    Max 2 retries before returning a partial answer with warnings.
    """
    for attempt in range(max_retries + 1):
        validation = await call_citation_validator(answer_draft, session.all_citations)

        if validation["valid"]:
            return {
                "answer": validation["approved_answer"],
                "citations": validation["approved_citations"],
                "validation_status": "passed"
            }

        if attempt < max_retries:
            # Regenerate answer targeting the uncited claims
            answer_draft = await regenerate_with_citation_guidance(
                original_answer=answer_draft,
                uncited_claims=validation["uncited_claims"],
                available_citations=session.all_citations
            )

    # All retries exhausted — return partial answer with explicit warning
    return {
        "answer": answer_draft + "\n\n⚠️ WARNING: Some claims could not be fully cited.",
        "citations": session.all_citations,
        "validation_status": "failed_after_retries",
        "uncited_claims": validation.get("uncited_claims", [])
    }
```

---

## 9. Python Implementation Guide

### Core Data Structures

```python
# models.py
from dataclasses import dataclass, field
from typing import Optional, Literal
from datetime import datetime


@dataclass
class CitationRef:
    citation_id: str
    source_type: Literal["graph_node", "vector_chunk", "mcp_live", "cypher_result"]
    source_id: str
    doc_title: str
    tlp_classification: Literal["TLP:WHITE", "TLP:GREEN", "TLP:AMBER", "TLP:RED"]
    retrieval_timestamp: str
    doc_date: Optional[str] = None
    page_or_section: Optional[str] = None
    relevance_score: Optional[float] = None
    quote_snippet: Optional[str] = None


@dataclass
class HandoffEnvelope:
    from_agent: str
    to_agent: str
    session_id: str
    query_id: str
    payload: dict
    citations: list[CitationRef]
    confidence: float
    timestamp: str
    tlp_ceiling: str


@dataclass
class HuntQuery:
    platform: Literal["kql", "xql", "spl"]
    technique_id: str
    technique_name: str
    query_text: str
    data_sources_required: list[str]
    expected_fp_rate: Literal["low", "medium", "high"]
    source_citation: CitationRef


@dataclass
class GapItem:
    technique_id: str
    technique_name: str
    tactic: str
    threat_actors_using: list[str]
    current_coverage: Literal["none", "partial", "full"]
    priority_score: float
    recommended_data_sources: list[str]
    source_citation: CitationRef
```

### Orchestrator Agent Implementation

```python
# orchestrator.py
import anthropic
import asyncio
import json
from models import CitationRef, HandoffEnvelope, QuerySession

client = anthropic.AsyncAnthropic()

ORCHESTRATOR_SYSTEM = """
You are the orchestrator of a Security Knowledge Graph + GraphRAG system.
Your job:
1. Classify the analyst's query (posture | intel | bridge | hunt | gap | composite)
2. Invoke the appropriate specialist agents
3. Assemble a final cited answer
4. NEVER state a fact without a citation reference

Always output structured JSON when invoking agents.
Every claim in your final answer MUST reference a citation_id from the sources provided.
"""

async def run_orchestrator(
    query: str,
    analyst_clearance: str,
    session_id: str
) -> dict:
    session = QuerySession(
        session_id=session_id,
        original_query=query,
        analyst_clearance=analyst_clearance
    )

    # Step 1: TLP enforcement — establish allowed sources for this session
    tlp_result = await call_tlp_enforcement_agent(
        source_ids=await get_candidate_source_ids(query),
        analyst_clearance=analyst_clearance,
        purpose="orchestrator_session_init"
    )
    session.allowed_sources = tlp_result["allowed_sources"]
    session.blocked_sources = tlp_result["blocked_sources"]

    # Step 2: Classify the query
    classification = await classify_query(query)
    session.query_type = classification["query_type"]

    # Step 3: Route to appropriate agent(s)
    if session.query_type == "posture":
        result = await call_posture_agent(query, session)

    elif session.query_type == "intel":
        result = await call_intel_agent(query, session, analyst_clearance)

    elif session.query_type == "bridge":
        result = await call_bridge_agent(query, session, analyst_clearance)

    elif session.query_type == "hunt":
        intel_result = await call_intel_agent(query, session, analyst_clearance)
        result = await call_hunt_query_agent(
            ttps=intel_result["ttps"],
            threat_actor=classification.get("threat_actor"),
            session=session
        )

    elif session.query_type == "gap":
        posture_task = asyncio.create_task(
            call_posture_agent(query, session)
        )
        intel_task = asyncio.create_task(
            call_intel_agent(query, session, analyst_clearance)
        )
        posture_result, intel_result = await asyncio.gather(posture_task, intel_task)
        result = await call_coverage_gap_agent(
            intel_result["ttps"], posture_result, session
        )

    # Step 4: Synthesise answer
    answer_draft = await synthesise_answer(query, result, session.all_citations)

    # Step 5: Citation validation (final gate — mandatory)
    final_result = await orchestrate_with_citation_retry(
        session=session,
        answer_draft=answer_draft
    )

    return {
        **final_result,
        "query_type": session.query_type,
        "agents_invoked": session.agents_invoked,
        "blocked_sources": session.blocked_sources,
        "session_id": session_id
    }


async def classify_query(query: str) -> dict:
    """Fast classification pass — uses Haiku for speed."""
    fast_client = anthropic.AsyncAnthropic()
    response = await fast_client.messages.create(
        model="claude-haiku-4-5",
        max_tokens=256,
        system="""Classify security queries. Output ONLY valid JSON:
{
  "query_type": "posture|intel|bridge|hunt|gap|composite",
  "threat_actor": null,
  "asset_scope": null,
  "confidence": 0.0-1.0
}""",
        messages=[{"role": "user", "content": query}]
    )
    return json.loads(response.content[0].text)


async def synthesise_answer(
    query: str,
    agent_results: dict,
    citations: list[CitationRef]
) -> str:
    """Orchestrator synthesises final answer using Opus 4.7."""
    citation_context = "\n".join([
        f"[{c.citation_id}] {c.doc_title} ({c.tlp_classification}, {c.doc_date}): {c.quote_snippet}"
        for c in citations
    ])

    with client.messages.stream(
        model="claude-opus-4-7",
        max_tokens=4096,
        thinking={"type": "adaptive", "display": "omitted"},
        output_config={"effort": "xhigh"},
        system=ORCHESTRATOR_SYSTEM,
        messages=[{
            "role": "user",
            "content": f"""
Analyst question: {query}

Agent results:
{json.dumps(agent_results, indent=2, default=str)}

Available citations:
{citation_context}

Synthesise a complete answer. Every factual claim MUST reference a [citation_id].
"""
        }]
    ) as stream:
        return stream.get_final_message().content[0].text
```

### Posture Agent Tool Loop

```python
# posture_agent.py
import anthropic
import json
from models import CitationRef, HandoffEnvelope

client = anthropic.AsyncAnthropic()

POSTURE_TOOLS = [
    {
        "name": "neo4j_cypher",
        "description": "Execute a read-only Cypher query against the operational subgraph. "
                       "Returns asset, vulnerability, alert, and finding nodes.",
        "input_schema": {
            "type": "object",
            "properties": {
                "query": {"type": "string", "description": "Valid Cypher query"},
                "parameters": {"type": "object", "description": "Query parameters"}
            },
            "required": ["query"]
        }
    },
    {
        "name": "mcp_qualys_assets",
        "description": "Query live asset and vulnerability data from Qualys via MCP.",
        "input_schema": {
            "type": "object",
            "properties": {
                "asset_group": {"type": "string"},
                "severity_min": {"type": "integer"},
                "limit": {"type": "integer"}
            }
        }
    },
    {
        "name": "mcp_prisma_cspm_findings",
        "description": "Query live cloud misconfiguration findings from Prisma CSPM via MCP.",
        "input_schema": {
            "type": "object",
            "properties": {
                "severity": {"type": "string", "enum": ["critical", "high", "medium", "low"]},
                "cloud_provider": {"type": "string"},
                "policy_id": {"type": "string"}
            }
        }
    }
]

POSTURE_SYSTEM = """
You are the Posture Agent for a Security Knowledge Graph system.
You answer questions about the organisation's current security posture.
Use the provided tools to query the operational graph and live data sources.

CRITICAL: Every fact you state must be backed by a specific tool result.
When you return your final answer, include citation metadata for every finding.
"""

async def run_posture_agent(
    question: str,
    session_id: str,
    allowed_sources: list[str]
) -> HandoffEnvelope:
    messages = [{"role": "user", "content": question}]
    citations = []

    # Agentic tool loop
    while True:
        response = await client.messages.create(
            model="claude-sonnet-4-6",
            max_tokens=4096,
            thinking={"type": "adaptive"},
            output_config={"effort": "high"},
            system=POSTURE_SYSTEM,
            tools=POSTURE_TOOLS,
            messages=messages
        )

        if response.stop_reason == "end_turn":
            # Extract final answer and citations
            final_text = next(
                (b.text for b in response.content if b.type == "text"), ""
            )
            break

        if response.stop_reason == "tool_use":
            # Append assistant response
            messages.append({"role": "assistant", "content": response.content})

            # Execute each tool call
            tool_results = []
            for block in response.content:
                if block.type == "tool_use":
                    result = await execute_posture_tool(block.name, block.input)

                    # Create citation for this tool result
                    citation = CitationRef(
                        citation_id=f"posture_{block.id}",
                        source_type="mcp_live" if block.name.startswith("mcp_") else "cypher_result",
                        source_id=block.id,
                        doc_title=f"{block.name} result",
                        tlp_classification="TLP:AMBER",  # operational data is internal
                        retrieval_timestamp=get_utc_now(),
                        quote_snippet=str(result)[:500]
                    )
                    citations.append(citation)

                    tool_results.append({
                        "type": "tool_result",
                        "tool_use_id": block.id,
                        "content": json.dumps(result, default=str)
                    })

            messages.append({"role": "user", "content": tool_results})

    return HandoffEnvelope(
        from_agent="posture_agent",
        to_agent="orchestrator",
        session_id=session_id,
        query_id=f"posture_{session_id}",
        payload={"summary": final_text, "raw_results": messages},
        citations=citations,
        confidence=0.85,
        timestamp=get_utc_now(),
        tlp_ceiling="TLP:AMBER"
    )
```

### TLP Enforcement Agent Implementation

```python
# tlp_enforcement.py
import anthropic
from models import CitationRef

client = anthropic.Anthropic()

TLP_HIERARCHY = {
    "TLP:WHITE": 0,
    "TLP:GREEN": 1,
    "TLP:AMBER": 2,
    "TLP:RED": 3
}

def run_tlp_enforcement(
    source_ids: list[str],
    analyst_clearance: str,
    purpose: str
) -> dict:
    """
    TLP enforcement is synchronous and fast — Haiku, no thinking.
    Fails closed: if check fails, blocks all sources.
    """
    allowed = []
    blocked = []
    block_reasons = {}

    clearance_level = TLP_HIERARCHY.get(analyst_clearance, 0)

    for source_id in source_ids:
        source_tlp = fetch_source_tlp_from_metadata(source_id)
        source_level = TLP_HIERARCHY.get(source_tlp, 99)  # unknown = block

        if source_level <= clearance_level:
            allowed.append(source_id)
        else:
            blocked.append(source_id)
            block_reasons[source_id] = (
                f"Source TLP {source_tlp} exceeds analyst clearance {analyst_clearance}"
            )

    # Log to immutable audit trail
    write_tlp_audit_log({
        "purpose": purpose,
        "analyst_clearance": analyst_clearance,
        "sources_checked": len(source_ids),
        "sources_allowed": len(allowed),
        "sources_blocked": len(blocked),
        "timestamp": get_utc_now()
    })

    return {
        "allowed_sources": allowed,
        "blocked_sources": blocked,
        "block_reasons": block_reasons
    }
```

### Citation Validator Agent Implementation

```python
# citation_validator.py
import anthropic
import json

client = anthropic.Anthropic()

VALIDATOR_SYSTEM = """
You are a citation validator for a security intelligence system.
Your ONLY job: verify that every factual claim in an answer has a valid citation.

Rules:
1. Extract every factual claim from the answer text
2. For each claim, find a matching citation in the provided list
3. A claim is "uncited" if no citation supports it
4. A citation is "invalid" if its source_id does not appear in the knowledge base

Output ONLY valid JSON:
{
  "valid": true/false,
  "uncited_claims": ["claim text..."],
  "invalid_citations": ["citation_id..."],
  "validation_notes": "brief explanation"
}
"""

def validate_citations(
    answer_draft: str,
    citations: list[dict],  # serialised CitationRef list
    strict_mode: bool = True
) -> dict:
    """
    Synchronous, fast validation using Haiku.
    No streaming needed — we need the full JSON response before proceeding.
    """
    response = client.messages.create(
        model="claude-haiku-4-5",
        max_tokens=1024,
        system=VALIDATOR_SYSTEM,
        messages=[{
            "role": "user",
            "content": f"""
Answer to validate:
{answer_draft}

Available citations:
{json.dumps(citations, indent=2, default=str)}

Strict mode: {strict_mode}
Validate now.
"""
        }]
    )

    result = json.loads(response.content[0].text)

    if result["valid"]:
        result["approved_answer"] = answer_draft
        result["approved_citations"] = citations

    return result
```

---

## 10. Worked Example — UNC1069 Exposure Query

**Analyst query:** `"What is our exposure to the new UNC1069 Mandiant report?"`

**Session ID:** `sess_20260518_001`  
**Analyst clearance:** `TLP:AMBER`

---

### Step 1 — Orchestrator receives query

```
Orchestrator (claude-opus-4-7)
→ classifies query

Classification output:
{
  "query_type": "bridge",
  "threat_actor": "UNC1069",
  "confidence": 0.97,
  "reasoning": "Query asks about org exposure to a specific threat actor — requires both intel (UNC1069 TTPs) and posture (our assets/vulns) with cross-track join"
}
```

---

### Step 2 — TLP Enforcement (before any source is loaded)

```
TLP Enforcement Agent (claude-haiku-4-5)
→ Input: all source_ids tagged UNC1069 or related to Mandiant report
→ Checks: TLP:AMBER sources pass (analyst has TLP:AMBER clearance)
→ Blocks: any TLP:RED sources (none in this case)

Output:
{
  "allowed_sources": ["mandiant_unc1069_may2026", "cisa_advisory_aa26_112a", "mitre_t1059_001", ...],
  "blocked_sources": [],
  "audit_log_entry": {session_id, timestamp, purpose: "bridge_query_init"}
}
```

---

### Step 3 — Bridge Agent dispatches in parallel

```
Bridge Agent (claude-opus-4-7, adaptive thinking, effort=xhigh)
→ Decomposes into two parallel sub-queries:

PARALLEL DISPATCH:
┌─────────────────────────────────────┐  ┌─────────────────────────────────────┐
│ Posture Agent call:                 │  │ Intel Agent call:                   │
│ "Which of our assets are internet-  │  │ "What are UNC1069's TTPs, initial   │
│ facing with Windows OS, and what    │  │ access vectors, targeted industries, │
│ critical vulns exist on them?"      │  │ and indicators from the May 2026    │
│                                     │  │ Mandiant report?"                   │
└─────────────────────────────────────┘  └─────────────────────────────────────┘
```

---

### Step 4a — Posture Agent executes

```
Posture Agent (claude-sonnet-4-6)
→ Tool calls:
  1. neo4j_cypher("MATCH (a:Asset)-[:HAS_VULNERABILITY]->(v:Vulnerability) 
                   WHERE a.internet_facing = true 
                   AND v.cvss >= 7.0 
                   RETURN a.hostname, a.os, v.cve_id, v.cvss 
                   ORDER BY v.cvss DESC LIMIT 50")
     → Returns: 47 assets, 156 critical/high vulns

  2. mcp_qualys_assets({"severity_min": 4, "asset_group": "internet_facing"})
     → Returns: live confirmed scan data (23 assets with CVSS 9+)

  3. mcp_prisma_cspm_findings({"severity": "critical", "cloud_provider": "aws"})
     → Returns: 14 S3 buckets misconfigured, 3 IAM over-privilege findings

Citations generated:
  [posture_001] neo4j_cypher result — 47 internet-facing assets with critical vulns
  [posture_002] Qualys live scan — 23 assets CVSS 9+, retrieved 2026-05-18T14:23:11Z
  [posture_003] Prisma CSPM — 14 critical cloud misconfigs, TLP:AMBER

Posture Agent output → Bridge Agent (HandoffEnvelope)
```

---

### Step 4b — Intel Agent executes (in parallel with Step 4a)

```
Intel Agent (claude-sonnet-4-6)
→ Tool calls:
  1. stix_entity_lookup("UNC1069", "threat-actor")
     → Returns: STIX ThreatActor node, linked to 3 campaigns

  2. neo4j_cypher_intel(
       "MATCH (ta:ThreatActor {name: 'UNC1069'})-[:USES]->(ttp:Technique)
        RETURN ttp.technique_id, ttp.name, ttp.tactic
        ORDER BY ttp.technique_id")
     → Returns: 19 techniques including T1078, T1059.001, T1021.001, T1190, T1566.001

  3. vector_search("UNC1069 initial access techniques vulnerabilities exploited", 
                   top_k=10, filters={"tlp_max": "TLP:AMBER", "allowed_sources": [...]})
     → Returns: 10 chunks from Mandiant report + CISA advisory with relevance 0.82-0.96

  4. mitre_attack_lookup("T1190")
     → Returns: Exploit Public-Facing Application — data sources, mitigations

Citations generated:
  [intel_001] Mandiant UNC1069 May 2026 report, chunk 3, TLP:AMBER — "UNC1069 exploits CVE-2024-21887 in internet-facing appliances"
  [intel_002] MITRE ATT&CK T1190, TLP:WHITE — Exploit Public-Facing Application
  [intel_003] Mandiant report chunk 7, TLP:AMBER — "UNC1069 uses valid accounts (T1078) after initial compromise"
  [intel_004] CISA Advisory AA26-112A, TLP:GREEN — "UNC1069 observed targeting financial sector in APAC"
  ... (10 total citations)

Intel Agent output → Bridge Agent (HandoffEnvelope)
```

---

### Step 5 — Bridge Agent joins results

```
Bridge Agent (claude-opus-4-7, adaptive thinking, effort=xhigh)
→ Receives both HandoffEnvelopes
→ Merges all citations: [posture_001..003] + [intel_001..010]

→ Tool calls:
  1. neo4j_bridge_query(
       "MATCH (a:Asset)-[:HAS_VULNERABILITY]->(v:Vulnerability)
        WHERE v.cve_id IN ['CVE-2024-21887', 'CVE-2024-20353', 'CVE-2024-20359']
        AND a.internet_facing = true
        RETURN a.hostname, a.ip, v.cve_id, v.cvss")
     → Returns: 7 assets vulnerable to CVE-2024-21887 (Ivanti VPN — UNC1069's primary initial access vector)

  2. compute_exposure_path(
       asset_node_ids=["asset_001", "asset_003", "asset_007", ...],
       ttp_ids=["T1190", "T1078", "T1059.001"])
     → Returns: Attack paths for each exposed asset

  3. risk_score_calculator(exposure_chains)
     → Returns: composite risk 8.7/10 — high

Bridge Agent synthesises:
- 7 internet-facing assets vulnerable to UNC1069's primary initial access CVE
- T1078 exposure: 4 assets with stale/shared credentials matching UNC1069 pattern
- T1059.001 post-exploitation path viable on 11 Windows assets
- Overall exposure score: 8.7/10

Citations for bridge derivations:
  [bridge_001] neo4j_bridge_query — 7 assets match CVE-2024-21887, TLP:AMBER
  [bridge_002] compute_exposure_path — T1190→T1078 chain viable on 4 assets

Bridge Agent output → Orchestrator (HandoffEnvelope with all 15 citations)
```

---

### Step 6 — Orchestrator synthesises answer

```
Orchestrator (claude-opus-4-7, adaptive thinking, effort=xhigh)
→ Receives Bridge Agent HandoffEnvelope
→ Synthesises answer referencing all citations

Answer draft:
"Your organisation has significant exposure to UNC1069 as detailed in the 
Mandiant May 2026 report [intel_001]. 

Key findings:
1. CRITICAL: 7 internet-facing assets are vulnerable to CVE-2024-21887 
   (Ivanti Connect Secure) [bridge_001], which is UNC1069's primary initial 
   access vector [intel_001]. Patch immediately.

2. HIGH: 4 assets show credential patterns consistent with T1078 (Valid Accounts) 
   post-compromise technique used by UNC1069 [intel_003, bridge_002].

3. MEDIUM: 11 Windows assets are exposed to UNC1069's T1059.001 PowerShell 
   execution TTPs [intel_004, posture_001] if initial access succeeds.

UNC1069 primarily targets financial sector in APAC [intel_004]. Your 
internet-facing asset count of 47 [posture_001] with 23 CVSS 9+ vulnerabilities 
[posture_002] presents a broad attack surface for this actor.

Immediate priority: patch CVE-2024-21887 on [hostname list from bridge_001]."
```

---

### Step 7 — Citation Validator (final gate)

```
Citation Validator (claude-haiku-4-5)
→ Input: answer draft + 15 citations
→ Extracts 12 factual claims from the answer text
→ Validates each claim against citation list

Validation result:
{
  "valid": true,
  "uncited_claims": [],
  "invalid_citations": [],
  "validation_notes": "All 12 factual claims have valid citations. Citation IDs present in knowledge base confirmed.",
  "approved_answer": "[full answer text]",
  "approved_citations": [all 15 CitationRef objects]
}
```

---

### Step 8 — Final answer returned to analyst

```
{
  "answer": "Your organisation has significant exposure to UNC1069...",
  "citations": [
    {
      "citation_id": "intel_001",
      "doc_title": "Mandiant UNC1069 Threat Report May 2026",
      "tlp_classification": "TLP:AMBER",
      "doc_date": "2026-05-14",
      "quote_snippet": "UNC1069 exploits CVE-2024-21887 in internet-facing Ivanti appliances..."
    },
    {
      "citation_id": "bridge_001",
      "doc_title": "Neo4j bridge query: assets vs CVE-2024-21887",
      "tlp_classification": "TLP:AMBER",
      "retrieval_timestamp": "2026-05-18T14:23:45Z",
      "quote_snippet": "7 assets: webgw01.corp, vpn02.corp, ... match CVE-2024-21887"
    },
    ... (13 more citations)
  ],
  "confidence": 0.94,
  "agents_invoked": [
    "tlp_enforcement",
    "bridge_agent",
    "posture_agent",
    "intel_agent",
    "citation_validator"
  ],
  "query_type": "bridge",
  "blocked_sources": [],
  "session_id": "sess_20260518_001",
  "total_elapsed_seconds": 18.4
}
```

**Total time breakdown:**
- TLP check: 0.4s
- Posture + Intel (parallel): 8.2s
- Bridge join + synthesis: 6.1s
- Orchestrator answer synthesis: 2.9s
- Citation validation: 0.8s
- **Total: 18.4s** end-to-end

---

## Appendix A — Environment Variables

```bash
# Anthropic
ANTHROPIC_API_KEY=sk-ant-...

# Neo4j
NEO4J_URI=bolt://localhost:7687
NEO4J_USERNAME=neo4j
NEO4J_PASSWORD=...

# Vector Store (e.g. Weaviate, Qdrant, or Pinecone)
VECTOR_STORE_URL=...
VECTOR_STORE_API_KEY=...

# MCP Servers (live data)
MCP_QUALYS_URL=https://qualys-mcp.internal/sse
MCP_PRISMA_CSPM_URL=https://prisma-cspm-mcp.internal/sse
MCP_PRISMA_COMPUTE_URL=https://prisma-compute-mcp.internal/sse
MCP_XDR_URL=https://xdr-mcp.internal/sse
MCP_CROWDSTRIKE_URL=https://crowdstrike-mcp.internal/sse

# TLP Metadata Store
TLP_METADATA_DB_URL=...

# Audit Log (append-only)
AUDIT_LOG_ENDPOINT=...
```

## Appendix B — Model Selection Summary

| Agent | Model | Rationale |
|---|---|---|
| Orchestrator | `claude-opus-4-7` | Complex routing decisions, multi-agent synthesis, needs to reason about partial results |
| Bridge Agent | `claude-opus-4-7` | Cross-track join reasoning is the hardest task — needs Opus-level inference |
| Posture Agent | `claude-sonnet-4-6` | Standard Cypher generation + result summarisation — Sonnet is sufficient |
| Intel Agent | `claude-sonnet-4-6` | Hybrid retrieval + STIX reasoning — Sonnet handles this well |
| Hunt Query Agent | `claude-sonnet-4-6` | Query generation from TTP patterns — structured output task |
| Coverage Gap Agent | `claude-sonnet-4-6` | Set-difference computation + prioritisation — deterministic enough for Sonnet |
| Ingestion Agent | `claude-sonnet-4-6` | NER + STIX extraction — Sonnet-level accuracy sufficient |
| Citation Validator | `claude-haiku-4-5` | Structured validation only — speed matters, runs on every query |
| TLP Enforcement | `claude-haiku-4-5` | Binary allow/block decision — deterministic, needs to be fast and cheap |
