# Security Knowledge Graph — Multi-Cloud GraphRAG Demo
**Project:** SecurityGraph-GraphRAG-Project
**Version:** 3.0 | 2026-06-01 | Internal Use Only
**Purpose:** Demonstrates how Qualys VMDR, Prisma Compute, Prisma Cloud, CrowdStrike, and Black Duck SCA data combine into a Neo4j knowledge graph and how GraphRAG queries extract prioritised, cited answers — including full attack paths and shift-left library findings — that no single tool can provide.

---

## 1. Data Sources Used in This Demo

| Source | Scope | Records |
|--------|-------|---------|
| Qualys VMDR — OCI | Real sample: 6 of 97 VMs, 5 unique CVEs | 6 Asset nodes |
| Qualys VMDR — AWS | Dummy: 5 VMs, 4 CVEs | 5 Asset nodes |
| Qualys VMDR — GCP | Dummy: 4 VMs, 3 CVEs | 4 Asset nodes |
| Qualys VMDR — Azure | Dummy: 4 VMs, 3 CVEs | 4 Asset nodes |
| Prisma Compute K8s | Dummy: 6 containers, 4 CVEs | 6 Container nodes |
| Prisma Cloud CSPM | Dummy: 5 misconfigurations | 5 Misconfiguration nodes |
| CrowdStrike EDR | Dummy: 3 active threat alerts | 3 ThreatAlert nodes |
| Black Duck SCA | Dummy: 5 applications, 8 third-party components, 4 CVEs (non-prod scan) | 5 Application nodes, 8 Component nodes |

---

## 2. Raw Data Per Source

### 2A. Qualys VMDR — OCI VMs (real sample from scan 2023-10-16)

Schema fields used: IP, DNS, OS, Tags, QID, Title, CVE ID, CVSS3.1 Base, Severity, First Detected, Last Detected, Package (installed → required)

| IP | Hostname | OS | Env | QID | CVE | CVSS | Severity |
|----|----------|----|----|-----|-----|------|----------|
| 10.171.32.43 | cdi-prod-oci-use1-r44-cdi1-1 | CentOS 7.9.2009 | Production | 257247 | CVE-2023-2828 | 7.5 | 4 |
| 10.171.32.43 | cdi-prod-oci-use1-r44-cdi1-1 | CentOS 7.9.2009 | Production | 257246 | CVE-2022-3564 | 7.1 | 4 |
| 10.171.32.43 | cdi-prod-oci-use1-r44-cdi1-1 | CentOS 7.9.2009 | Production | 105936 | CVE-2020-15778 | 7.8 | 3 |
| 10.171.32.43 | cdi-prod-oci-use1-r44-cdi1-1 | CentOS 7.9.2009 | Production | 256988 | CVE-2020-8631 | 7.1 | 2 |
| 10.171.0.239 | iics-prod-use1-oci-r44-kafka01 | CentOS 7.9.2009 | Production | 257247 | CVE-2023-2828 | 7.5 | 4 |
| 10.171.0.239 | iics-prod-use1-oci-r44-kafka01 | CentOS 7.9.2009 | Production | 257246 | CVE-2022-3564 | 7.1 | 4 |
| 10.171.0.239 | iics-prod-use1-oci-r44-kafka01 | CentOS 7.9.2009 | Production | 105936 | CVE-2020-15778 | 7.8 | 3 |
| 10.171.0.239 | iics-prod-use1-oci-r44-kafka01 | CentOS 7.9.2009 | Production | 371126 | JMX Auth Disabled | 5.3 | 3 |
| 10.171.128.61 | iics-prod-maids-oci-r44-kafka01 | CentOS 7.9.2009 | Production | 257247 | CVE-2023-2828 | 7.5 | 4 |
| 10.171.128.61 | iics-prod-maids-oci-r44-kafka01 | CentOS 7.9.2009 | Production | 257246 | CVE-2022-3564 | 7.1 | 4 |
| 10.171.128.61 | iics-prod-maids-oci-r44-kafka01 | CentOS 7.9.2009 | Production | 371126 | JMX Auth Disabled | 5.3 | 3 |
| 10.174.128.94 | cdi-prod-oci-rel-glb-r44-cdiglbl-1 | CentOS 7.9.2009 | Production | 257247 | CVE-2023-2828 | 7.5 | 4 |
| 10.174.128.94 | cdi-prod-oci-rel-glb-r44-cdiglbl-1 | CentOS 7.9.2009 | Production | 257246 | CVE-2022-3564 | 7.1 | 4 |
| 10.174.128.94 | cdi-prod-oci-rel-glb-r44-cdiglbl-1 | CentOS 7.9.2009 | Production | 371126 | JMX Auth Disabled | 5.3 | 3 |
| 10.60.48.89 | cdi-staging-oci-use1-r44-cdi1-1 | CentOS 7.9.2009 | Staging | 257247 | CVE-2023-2828 | 7.5 | 4 |
| 10.60.48.89 | cdi-staging-oci-use1-r44-cdi1-1 | CentOS 7.9.2009 | Staging | 257246 | CVE-2022-3564 | 7.1 | 4 |
| 10.60.48.89 | cdi-staging-oci-use1-r44-cdi1-1 | CentOS 7.9.2009 | Staging | 105936 | CVE-2020-15778 | 7.8 | 3 |
| 10.60.56.194 | taskflow-staging-use1-oci-r44-app01 | CentOS 7.9.2009 | Staging | 378692 | CVE-2023-22043 (Azul Java) | 7.5 | 3 |
| 10.60.56.194 | taskflow-staging-use1-oci-r44-app01 | CentOS 7.9.2009 | Staging | 257246 | CVE-2022-3564 | 7.1 | 4 |

**Note on real data:** All 97 OCI hosts scanned 2023-10-16 carry CVE-2023-2828 (bind), CVE-2022-3564 (kernel), CVE-2020-15778 (OpenSSH), and CVE-2020-8631 (cloud-init). First detected as early as 2023-08-28 on staging hosts — some unpatched for 49+ days at scan time.

---

### 2B. Qualys VMDR — AWS VMs (dummy, same schema)

| IP | Hostname | OS | Region | Env | CVE | CVSS | Severity |
|----|----------|----|----|-----|-----|------|----------|
| 10.10.1.15 | aws-prod-us-east1-web01.infacloudops.net | Amazon Linux 2 | us-east-1 | Production | CVE-2023-44487 | 7.5 | 4 |
| 10.10.1.15 | aws-prod-us-east1-web01.infacloudops.net | Amazon Linux 2 | us-east-1 | Production | CVE-2023-38545 | 9.8 | 5 |
| 10.10.1.15 | aws-prod-us-east1-web01.infacloudops.net | Amazon Linux 2 | us-east-1 | Production | CVE-2023-2828 | 7.5 | 4 |
| 10.10.1.22 | aws-prod-us-east1-app01.infacloudops.net | Amazon Linux 2 | us-east-1 | Production | CVE-2022-3564 | 7.1 | 4 |
| 10.10.1.22 | aws-prod-us-east1-app01.infacloudops.net | Amazon Linux 2 | us-east-1 | Production | CVE-2023-38545 | 9.8 | 5 |
| 10.10.2.8 | aws-staging-us-east1-db01.infacloudops.net | RHEL 8.7 | us-east-1 | Staging | CVE-2023-44487 | 7.5 | 4 |
| 10.10.2.8 | aws-staging-us-east1-db01.infacloudops.net | RHEL 8.7 | us-east-1 | Staging | CVE-2023-28484 | 5.9 | 3 |
| 10.10.2.31 | aws-prod-eu-west1-app01.infacloudops.net | Amazon Linux 2 | eu-west-1 | Production | CVE-2023-2828 | 7.5 | 4 |
| 10.10.2.31 | aws-prod-eu-west1-app01.infacloudops.net | Amazon Linux 2 | eu-west-1 | Production | CVE-2022-3564 | 7.1 | 4 |
| 10.10.3.12 | aws-prod-ap-south1-api01.infacloudops.net | Ubuntu 22.04 | ap-south-1 | Production | CVE-2023-38545 | 9.8 | 5 |
| 10.10.3.12 | aws-prod-ap-south1-api01.infacloudops.net | Ubuntu 22.04 | ap-south-1 | Production | CVE-2023-44487 | 7.5 | 4 |

**New CVEs from AWS:**
- **CVE-2023-44487** — HTTP/2 Rapid Reset Attack (DoS), CVSS 7.5. CISA KEV listed 2023-10-10.
- **CVE-2023-38545** — curl/libcurl heap overflow (RCE potential), CVSS 9.8. CISA KEV listed 2023-10-11.
- **CVE-2023-28484** — libxml2 NULL dereference (DoS), CVSS 5.9.

---

### 2C. Qualys VMDR — GCP VMs (dummy, same schema)

| IP | Hostname | OS | Project | Env | CVE | CVSS | Severity |
|----|----------|----|----|-----|-----|------|----------|
| 10.128.0.5 | gcp-prod-us-central1-worker01.infacloudops.net | Debian 11 | infa-platform | Production | CVE-2023-2828 | 7.5 | 4 |
| 10.128.0.5 | gcp-prod-us-central1-worker01.infacloudops.net | Debian 11 | infa-platform | Production | CVE-2023-44487 | 7.5 | 4 |
| 10.128.0.12 | gcp-prod-us-central1-kafka01.infacloudops.net | CentOS 7.9 | infa-platform | Production | CVE-2022-3564 | 7.1 | 4 |
| 10.128.0.12 | gcp-prod-us-central1-kafka01.infacloudops.net | CentOS 7.9 | infa-platform | Production | CVE-2020-15778 | 7.8 | 3 |
| 10.128.1.7 | gcp-staging-eu-west1-app01.infacloudops.net | Debian 11 | infa-staging | Staging | CVE-2023-44487 | 7.5 | 4 |
| 10.128.2.3 | gcp-prod-asia-east1-api01.infacloudops.net | Ubuntu 22.04 | infa-platform | Production | CVE-2023-38545 | 9.8 | 5 |

---

### 2D. Qualys VMDR — Azure VMs (dummy, same schema)

| IP | Hostname | OS | Subscription | Env | CVE | CVSS | Severity |
|----|----------|----|----|-----|-----|------|----------|
| 10.50.0.8 | az-prod-eastus-web01.infacloudops.net | Windows Server 2019 | infa-prod | Production | CVE-2023-36884 | 8.8 | 5 |
| 10.50.0.8 | az-prod-eastus-web01.infacloudops.net | Windows Server 2019 | infa-prod | Production | CVE-2023-35311 | 8.8 | 4 |
| 10.50.0.14 | az-prod-eastus-app01.infacloudops.net | Windows Server 2022 | infa-prod | Production | CVE-2023-36884 | 8.8 | 5 |
| 10.50.0.14 | az-prod-eastus-app01.infacloudops.net | Windows Server 2022 | infa-prod | Production | CVE-2023-38545 | 9.8 | 5 |
| 10.50.1.5 | az-staging-eastus-api01.infacloudops.net | RHEL 8.8 | infa-nonprod | Staging | CVE-2022-3564 | 7.1 | 4 |
| 10.50.2.9 | az-prod-westeu-app01.infacloudops.net | Windows Server 2019 | infa-prod | Production | CVE-2023-36884 | 8.8 | 5 |

**New CVEs from Azure:**
- **CVE-2023-36884** — Windows MSHTML RCE (0-day), CVSS 8.8. Exploited by Storm-0978 (Russian GRU-linked). CISA KEV 2023-07-11.
- **CVE-2023-35311** — Microsoft Outlook security feature bypass, CVSS 8.8. Phishing vector.

---

### 2E. Prisma Compute — Kubernetes Containers (dummy)

| Container | Image | Namespace | Cluster | Cloud | CVE | CVSS | Status |
|-----------|-------|-----------|---------|-------|-----|------|--------|
| iics-channel-8f3d2 | infa/channel:3.4.0 | iics-prod | oci-prod-k8s | OCI | CVE-2021-44228 | 10.0 | Running |
| iics-channel-8f3d2 | infa/channel:3.4.0 | iics-prod | oci-prod-k8s | OCI | CVE-2023-44487 | 7.5 | Running |
| cdi-saas-a1b2c | infa/cdi-saas:4.1.2 | cdi-prod | oci-prod-k8s | OCI | CVE-2021-44228 | 10.0 | Running |
| cdi-saas-a1b2c | infa/cdi-saas:4.1.2 | cdi-prod | oci-prod-k8s | OCI | CVE-2023-2828 | 7.5 | Running |
| aws-api-gw-f7g8h | infa/api-gw:2.1.0 | platform | aws-eks-prod | AWS | CVE-2023-38545 | 9.8 | Running |
| aws-api-gw-f7g8h | infa/api-gw:2.1.0 | platform | aws-eks-prod | AWS | CVE-2023-44487 | 7.5 | Running |
| gcp-worker-d4e5f | infa/taskworker:1.8.3 | workers | gcp-gke-prod | GCP | CVE-2023-44487 | 7.5 | Running |
| gcp-worker-d4e5f | infa/taskworker:1.8.3 | workers | gcp-gke-prod | GCP | CVE-2022-3564 | 7.1 | Running |
| az-webapp-j9k0l | infa/webapp:5.2.1 | webapp | az-aks-prod | Azure | CVE-2023-36884 | 8.8 | Running |
| cdi-dtt-m1n2p | infa/dtt-service:3.1.0 | cdi-prod | oci-prod-k8s | OCI | CVE-2021-44228 | 10.0 | Running |

**New CVE from K8s:**
- **CVE-2021-44228** — Apache Log4Shell (RCE via JNDI), CVSS 10.0. In-container Java services. Massively exploited since Dec 2021. Still present in container images that have not been rebuilt.

---

### 2F. Prisma Cloud — CSPM Misconfigurations (dummy)

| Finding ID | Resource | Cloud | Policy Violated | Severity | Category |
|------------|----------|-------|-----------------|----------|----------|
| PC-OCI-001 | oci-prod-objectstorage-infa-logs | OCI | Object Storage bucket publicly readable | High | Data Exposure |
| PC-AWS-002 | sg-0d4f2a19 (app-servers-sg) | AWS | Security group allows unrestricted inbound SSH (0.0.0.0/0) | Critical | Network Exposure |
| PC-AWS-003 | iam-role-infa-cicd-deploy | AWS | IAM role has admin permissions + no MFA enforcement | High | IAM Privilege |
| PC-GCP-004 | default-allow-all (gcp firewall) | GCP | VPC firewall allows all ingress from 0.0.0.0/0 | Critical | Network Exposure |
| PC-AZ-005 | infa-prod-keyvault-01 | Azure | Key Vault soft delete not enabled — secrets unrecoverable if deleted | Medium | Data Protection |

---

### 2G. CrowdStrike — Active Threat Alerts (dummy)

| Detection ID | Host | Alert | Tactic (MITRE) | CVE Linked | Severity | Timestamp |
|--------------|------|-------|----------------|-----------|----------|-----------|
| CS-DET-001 | 10.50.0.8 (az-prod-eastus-web01) | Storm-0978 MSHTML exploit attempt — malicious Word doc callback | T1190 Exploit Public-Facing App | CVE-2023-36884 | Critical | 2023-10-14 03:22:11 UTC |
| CS-DET-002 | 10.10.1.15 (aws-prod-us-east1-web01) | curl heap overflow exploitation — crafted SOCKS5 proxy response | T1203 Exploitation for Client Execution | CVE-2023-38545 | High | 2023-10-15 11:47:33 UTC |
| CS-DET-003 | iics-channel-8f3d2 (OCI container) | Log4Shell JNDI DNS callback to external resolver (185.220.x.x) | T1059 Command and Scripting Interpreter | CVE-2021-44228 | Critical | 2023-10-16 08:05:52 UTC |

---

### 2H. Black Duck SCA — Third-Party Library Scans (dummy, non-prod)

**What Black Duck adds:** Black Duck scans application source code in non-production and identifies every third-party library (component) used, its version, its license, and any CVEs in that version. This is the "why" layer — it tells you exactly which library needs to be upgraded, not just that a CVE is present.

**Image name mapping used in this demo** (engineering team confirmed these match):

| Black Duck Project Name | Production Container Image |
|------------------------|---------------------------|
| infa/channel | infa/channel:3.4.0 |
| infa/cdi-saas | infa/cdi-saas:4.1.2 |
| infa/dtt-service | infa/dtt-service:3.1.0 |
| infa/api-gw | infa/api-gw:2.1.0 |
| infa/webapp | infa/webapp:5.2.1 |

**Black Duck scan results — components and CVEs per application:**

| BD Project | Component | Version | CVE | CVSS | Fix Version | License | Scan Date |
|------------|-----------|---------|-----|------|-------------|---------|-----------|
| infa/channel | log4j-core | 2.14.1 | CVE-2021-44228 | 10.0 | 2.17.1 | Apache-2.0 | 2023-10-10 |
| infa/channel | log4j-api | 2.14.1 | CVE-2021-44228 | 10.0 | 2.17.1 | Apache-2.0 | 2023-10-10 |
| infa/channel | netty-codec-http | 4.1.77 | CVE-2023-44487 | 7.5 | 4.1.100 | Apache-2.0 | 2023-10-10 |
| infa/cdi-saas | log4j-core | 2.14.1 | CVE-2021-44228 | 10.0 | 2.17.1 | Apache-2.0 | 2023-10-10 |
| infa/cdi-saas | commons-text | 1.9 | CVE-2022-42889 | 9.8 | 1.10.0 | Apache-2.0 | 2023-10-10 |
| infa/dtt-service | log4j-core | 2.14.1 | CVE-2021-44228 | 10.0 | 2.17.1 | Apache-2.0 | 2023-10-10 |
| infa/api-gw | curl | 7.88.1 | CVE-2023-38545 | 9.8 | 8.4.0 | curl | 2023-10-11 |
| infa/webapp | mshtml | 11.0.19041 | CVE-2023-36884 | 8.8 | 11.0.19041.3570 | Proprietary | 2023-10-12 |

**New CVE from Black Duck only:**
- **CVE-2022-42889** — Apache Commons Text RCE ("Text4Shell"), CVSS 9.8. Similar exploit pattern to Log4Shell — variable interpolation abuse. Present in infa/cdi-saas in dev. Not yet detected by Prisma Compute in production (image not rescanned after Black Duck flagged it).

**Key Black Duck insight:** Black Duck flagged log4j-core 2.14.1 (Log4Shell) across 3 applications on **2023-10-10** — six days before CrowdStrike detected active exploitation on **2023-10-16**. The graph can show: "Black Duck warned us 6 days before the attacker arrived."

---

## 3. Graph Schema — Nodes and Relationships

### 3A. Node Types

| Node Label | Source | Key Properties |
|-----------|--------|----------------|
| Asset | Qualys | ip, hostname, os, environment, cloud_provider, last_scan |
| Container | Prisma Compute | container_id, image, namespace, cluster, cloud_provider |
| Vulnerability | Qualys / Prisma | qid, title, severity, cvss_base, first_detected, last_detected |
| CVE | Bridge (all sources) | cve_id, cvss_base, description, kev_listed, patch_available |
| Misconfiguration | Prisma Cloud | finding_id, resource, policy, severity, category |
| ThreatAlert | CrowdStrike | detection_id, technique, tactic, timestamp, severity |
| ThreatActor | Intel / CrowdStrike | name, aliases, motivation, nation_state, tlp |
| CloudResource | Prisma Cloud | resource_id, type, cloud, region, subscription |
| Application | Black Duck | name, version, scan_date, environment, team_owner |
| Component | Black Duck | name, version, fix_version, license, language |
| AttackPath | Generated | path_id, score, entry_point, target, hop_count, last_updated |

### 3B. Relationship Types

```
(Asset)-[:HAS_VULNERABILITY]->(Vulnerability)
(Container)-[:HAS_VULNERABILITY]->(Vulnerability)
(Vulnerability)-[:MAPS_TO_CVE]->(CVE)
(ThreatAlert)-[:EXPLOITS_CVE]->(CVE)
(ThreatAlert)-[:TARGETS]->(Asset)
(ThreatAlert)-[:TARGETS]->(Container)
(ThreatAlert)-[:ATTRIBUTED_TO]->(ThreatActor)
(ThreatActor)-[:EXPLOITS]->(CVE)
(Asset)-[:HOSTED_IN]->(CloudResource)
(Container)-[:RUNS_IN]->(CloudResource)
(CloudResource)-[:HAS_MISCONFIGURATION]->(Misconfiguration)
(Misconfiguration)-[:AMPLIFIES_RISK_FOR]->(Asset)
(AttackPath)-[:ENTRY_POINT]->(Asset)
(AttackPath)-[:TARGET]->(Asset)
(AttackPath)-[:LEVERAGES]->(Vulnerability)
(AttackPath)-[:AMPLIFIED_BY]->(Misconfiguration)
(Application)-[:CONTAINS_COMPONENT]->(Component)
(Component)-[:HAS_CVE]->(CVE)
(Application)-[:DEPLOYED_AS]->(Container)
(CVE)-[:APPEARS_IN_INTEL]->(Report)
```

---

## 4. Attack Path Scenarios — Ordered by Severity

These scenarios are the core value of the knowledge graph. Each one requires data from at least three separate tools. No individual tool can construct any of these paths alone.

---

### Scenario 1 — NATION-STATE PIVOT: Storm-0978 Azure Entry → Cross-Cloud AWS Database Compromise
**Why this is most compelling:** A named GRU-linked threat actor is confirmed active in your Azure environment RIGHT NOW. In four hops, they can reach your AWS production databases — crossing cloud providers using a misconfigured IAM role as the bridge. No tool saw the full chain until the graph connected it.

**Attack Chain:**
```
ATTACKER: Storm-0978 (GRU-linked, Russian APT)
  |
  | T1190 — Exploit Public-Facing App
  v
[ENTRY] az-prod-eastus-web01 (Azure Prod, Windows Server 2019, 10.50.0.8)
  CVE-2023-36884 (CVSS 8.8, MSHTML RCE, unpatched)
  CrowdStrike CS-DET-001 FIRED — 2023-10-14 03:22 UTC
  |
  | T1021.002 — Lateral Movement via SMB/RDP (same Azure subnet 10.50.0.x)
  v
[HOP 1] az-prod-eastus-app01 (Windows Server 2022, 10.50.0.14)
  CVE-2023-36884 (same, unpatched) + CVE-2023-38545 (CVSS 9.8, also unpatched)
  az-prod-westeu-app01 (Windows Server 2019, 10.50.2.9)
  CVE-2023-36884 (same, unpatched, different region — same subscription)
  |
  | T1003 — Credential Dumping / T1078 — Valid Accounts
  v
[HOP 2] iam-role-infa-cicd-deploy (AWS IAM)
  Prisma Cloud PC-AWS-003: Admin permissions + NO MFA enforcement
  Credential harvested from compromised Azure VM grants full AWS admin access
  |
  | T1078.004 — Cloud Account — attacker assumes IAM role, pivots to AWS
  v
[HOP 3] aws-prod-us-east1-web01 (AWS Prod, Amazon Linux 2, 10.10.1.15)
  Open SSH 0.0.0.0/0 — Prisma Cloud PC-AWS-002 (unrestricted inbound)
  CVE-2023-38545 (CVSS 9.8, unpatched) — double exposure
  aws-prod-us-east1-app01 (same security group, same exposure)
  |
  | T1005 — Data from Local System / T1041 — Exfiltration
  v
[TARGET] aws-staging-us-east1-db01 (RHEL 8.7 — database, highest-value asset)
  Reachable from compromised app tier within same VPC
```

**What each tool saw individually:**
| Tool | What it saw | What it missed |
|------|-------------|----------------|
| CrowdStrike | CS-DET-001 — one alert on one Azure VM | No visibility into lateral movement, IAM pivot, or AWS exposure |
| Qualys | CVE-2023-36884 on 3 Azure VMs, unpatched | No alert data, no IAM context, no network path awareness |
| Prisma Cloud | PC-AWS-003 (IAM admin + no MFA) and PC-AWS-002 (open SSH) — as two separate findings | No connection to the active Azure compromise next door |
| Knowledge Graph | Full 4-hop path: Azure entry → lateral move → IAM credential theft → AWS production → database | — |

**Graph relationships powering this path:**
```
(ThreatAlert:CS-DET-001)-[:ATTRIBUTED_TO]->(ThreatActor:Storm-0978)
(ThreatAlert:CS-DET-001)-[:TARGETS]->(Asset:az-prod-eastus-web01)
(ThreatAlert:CS-DET-001)-[:EXPLOITS_CVE]->(CVE:2023-36884)
(CVE:2023-36884)<-[:MAPS_TO_CVE]-(Vulnerability)<-[:HAS_VULNERABILITY]-(Asset:az-prod-eastus-app01)
(Asset:az-prod-eastus-app01)-[:HOSTED_IN]->(CloudResource:infa-prod-subscription)
(CloudResource:aws-iam)-[:HAS_MISCONFIGURATION]->(Misconfiguration:PC-AWS-003)
(Misconfiguration:PC-AWS-002)-[:AMPLIFIES_RISK_FOR]->(Asset:aws-prod-us-east1-web01)
```

---

### Scenario 2 — LOG4SHELL BLAST RADIUS: Active Container Compromise → Invisible Adjacent Exposure + Data Exfil Path
**Why this is compelling:** CrowdStrike fired one alert. The graph reveals two more containers on the same cluster — equally vulnerable, no alert yet — and a publicly readable storage bucket in the same environment the attacker can exfiltrate to. Without the graph, incident response scopes the wrong blast radius.

**Attack Chain:**
```
ATTACKER: Unknown external (Log4Shell mass scanning)
  |
  | T1190 — Exploit Public-Facing App (JNDI injection via HTTP header)
  v
[ENTRY] iics-channel-8f3d2 (OCI prod container, image infa/channel:3.4.0)
  CVE-2021-44228 (CVSS 10.0, Log4Shell, unpatched image)
  CrowdStrike CS-DET-003 FIRED — 2023-10-16 08:05 UTC
  JNDI DNS callback to 185.220.x.x (external Tor exit node resolver)
  |
  | T1210 — Exploitation of Remote Services (same k8s cluster, same namespace)
  v
[HOP 1] cdi-saas-a1b2c (OCI prod container, image infa/cdi-saas:4.1.2)
  CVE-2021-44228 (CVSS 10.0, same vulnerability, NO CROWDSTRIKE ALERT YET)
  Running in cdi-prod namespace — same oci-prod-k8s cluster
  cdi-dtt-m1n2p (OCI prod container, image infa/dtt-service:3.1.0)
  CVE-2021-44228 (CVSS 10.0, same vulnerability, NO CROWDSTRIKE ALERT YET)
  |
  | T1005 — Data Collection / T1083 — File Discovery
  v
[TARGET] oci-prod-objectstorage-infa-logs (OCI Object Storage)
  Prisma Cloud PC-OCI-001: Publicly readable — no authentication required
  Attacker can read production logs directly from the internet
  Attacker can also write to this bucket to plant malicious payloads
```

**What each tool saw individually:**
| Tool | What it saw | What it missed |
|------|-------------|----------------|
| CrowdStrike | CS-DET-003 — exploit callback on iics-channel-8f3d2 | No visibility into the 2 adjacent containers on the same cluster |
| Prisma Compute | Log4Shell on all 3 containers — equal severity | No context that one is already being actively exploited right now |
| Prisma Cloud | PC-OCI-001 — public bucket | No connection to the active container compromise in the same environment |
| Knowledge Graph | Active exploit + 2 adjacent exposed containers + public exfil target — full blast radius | — |

**Graph relationships powering this path:**
```
(ThreatAlert:CS-DET-003)-[:TARGETS]->(Container:iics-channel-8f3d2)
(ThreatAlert:CS-DET-003)-[:EXPLOITS_CVE]->(CVE:2021-44228)
(CVE:2021-44228)<-[:MAPS_TO_CVE]-(Vulnerability)<-[:HAS_VULNERABILITY]-(Container:cdi-saas-a1b2c)
(CVE:2021-44228)<-[:MAPS_TO_CVE]-(Vulnerability)<-[:HAS_VULNERABILITY]-(Container:cdi-dtt-m1n2p)
(Container:iics-channel-8f3d2)-[:RUNS_IN]->(CloudResource:oci-prod-k8s/iics-prod)
(CloudResource:oci-prod-objectstorage)-[:HAS_MISCONFIGURATION]->(Misconfiguration:PC-OCI-001)
```

---

### Scenario 2B — SHIFT-LEFT VALUE: Black Duck Warned 6 Days Before the Attacker Arrived
**Why this is compelling:** The Log4Shell attack on iics-channel-8f3d2 was not a surprise — Black Duck flagged the exact vulnerable library (log4j-core 2.14.1) in non-prod on 2023-10-10. The container image reached production unpatched. CrowdStrike detected active exploitation on 2023-10-16. The graph makes this timeline visible and connects the shift-left warning to the production incident.

**Timeline the graph reconstructs:**
```
2023-10-10  Black Duck scans infa/channel (non-prod)
            FINDS: log4j-core 2.14.1 → CVE-2021-44228 (CVSS 10.0)
            FIX AVAILABLE: upgrade to 2.17.1
            STATUS: finding raised, fix not applied

            ALSO FINDS: infa/cdi-saas uses commons-text 1.9 → CVE-2022-42889
            (Text4Shell, CVSS 9.8) — NOT YET DETECTED IN PRODUCTION

2023-10-10  infa/channel:3.4.0 image deployed to OCI production cluster
            DEPLOYED_AS: iics-channel-8f3d2, cdi-saas-a1b2c, cdi-dtt-m1n2p
            STATUS: vulnerable log4j-core went to production with the image

2023-10-16  CrowdStrike CS-DET-003 FIRES — JNDI DNS callback confirmed
            ENTRY: iics-channel-8f3d2
            GAP: 6 days between Black Duck warning and active exploitation
```

**What the graph adds that no tool sees alone:**
```
(Application:infa/channel)-[:CONTAINS_COMPONENT]->(Component:log4j-core 2.14.1)
    -[:HAS_CVE]->(CVE:2021-44228)
        <-[:EXPLOITS_CVE]-(ThreatAlert:CS-DET-003)

(Application:infa/channel)-[:DEPLOYED_AS]->(Container:iics-channel-8f3d2)
    <-[:TARGETS]-(ThreatAlert:CS-DET-003)

(Application:infa/cdi-saas)-[:CONTAINS_COMPONENT]->(Component:commons-text 1.9)
    -[:HAS_CVE]->(CVE:2022-42889)
    ← NO production alert yet — but graph flags it as next likely target
```

**What each tool saw individually:**
| Tool | What it saw | What it missed |
|------|-------------|----------------|
| Black Duck | log4j-core 2.14.1 + commons-text 1.9 vulnerable in dev on 2023-10-10 | No visibility into whether fix was applied before production deployment |
| Prisma Compute | CVE-2021-44228 on 3 production containers | No knowledge that Black Duck had already flagged the root cause 6 days earlier |
| CrowdStrike | Active Log4Shell exploit on 2023-10-16 | No library-level context, no shift-left timeline |
| Knowledge Graph | Full timeline: Black Duck warning → unpatched deployment → active exploit. Plus: commons-text 1.9 (Text4Shell) also in production via infa/cdi-saas — pre-emptive warning before next attack | — |

---

### Scenario 3 — COMPLETE KILL CHAIN: AWS curl RCE → Open Network → Cloud Admin Takeover
**Why this is compelling:** Three findings from three different tools — an active exploit, an open firewall, and an over-privileged IAM role — each look routine in isolation. The graph connects them into a complete path from initial access to full cloud admin control.

**Attack Chain:**
```
ATTACKER: Unknown external
  |
  | T1203 — Exploitation for Client Execution (crafted SOCKS5 proxy response)
  v
[ENTRY] aws-prod-us-east1-web01 (AWS Prod, Amazon Linux 2, 10.10.1.15)
  CVE-2023-38545 (CVSS 9.8, curl/libcurl heap overflow, unpatched)
  CrowdStrike CS-DET-002 FIRED — 2023-10-15 11:47 UTC
  |
  | T1021.004 — Remote Services: SSH
  | Prisma Cloud PC-AWS-002: unrestricted SSH 0.0.0.0/0 — no network barrier
  v
[HOP 1] aws-prod-us-east1-app01 (Amazon Linux 2, 10.10.1.22)
  Same security group sg-0d4f2a19 — SSH equally open
  CVE-2023-38545 (CVSS 9.8, also unpatched) + CVE-2022-3564 (kernel, unpatched)
  aws-prod-ap-south1-api01 (Ubuntu 22.04, 10.10.3.12)
  CVE-2023-38545 (CVSS 9.8, unpatched) — also reachable via open security group
  |
  | T1078.004 — Cloud Account abuse (IAM role accessible from compromised app tier)
  v
[TARGET] iam-role-infa-cicd-deploy (AWS IAM)
  Prisma Cloud PC-AWS-003: admin permissions + no MFA
  Attacker gains: create/delete users, access all S3 buckets, modify security groups,
  deploy malicious code through CI/CD pipelines, shut down production workloads
```

**What each tool saw individually:**
| Tool | What it saw | What it missed |
|------|-------------|----------------|
| CrowdStrike | CS-DET-002 — exploit attempt on one host | No visibility into SSH exposure or IAM escalation path |
| Qualys | CVE-2023-38545 on 3 AWS VMs | No network config context, no IAM awareness |
| Prisma Cloud | PC-AWS-002 (open SSH) and PC-AWS-003 (IAM admin) as two separate Medium/High findings | No connection to the active exploit running on the same host right now |
| Knowledge Graph | Active exploit → open network path → IAM admin takeover — complete kill chain | — |

**Graph relationships powering this path:**
```
(ThreatAlert:CS-DET-002)-[:TARGETS]->(Asset:aws-prod-us-east1-web01)
(ThreatAlert:CS-DET-002)-[:EXPLOITS_CVE]->(CVE:2023-38545)
(Asset:aws-prod-us-east1-web01)-[:HOSTED_IN]->(CloudResource:sg-0d4f2a19)
(CloudResource:sg-0d4f2a19)-[:HAS_MISCONFIGURATION]->(Misconfiguration:PC-AWS-002)
(Misconfiguration:PC-AWS-002)-[:AMPLIFIES_RISK_FOR]->(Asset:aws-prod-us-east1-web01)
(CloudResource:aws-iam)-[:HAS_MISCONFIGURATION]->(Misconfiguration:PC-AWS-003)
```

---

### Scenario 4 — CROSS-CLOUD VULNERABILITY BREADTH: CVE-2022-3564 Across 101 Assets, 3 Clouds
**Why this is compelling:** The same kernel vulnerability sits unpatched across OCI, AWS, GCP, and a container — but each cloud team only sees their own Qualys report. The graph makes this a single CVE node with 101 edges. Patching can be planned once, prioritised by environment criticality, and tracked centrally.

**Cross-Cloud Exposure:**
```
CVE-2022-3564 (Linux kernel Bluetooth use-after-free, CVSS 7.1)
  |
  |--- 97 OCI Production VMs  (Qualys OCI scan 2023-10-16)
  |     Kafka nodes iics-prod-use1-oci-r44-kafka01 and iics-prod-maids-oci-r44-kafka01
  |     handle real-time data pipelines — highest priority within OCI group
  |
  |--- 2 AWS Production VMs   (aws-prod-us-east1-app01, aws-prod-eu-west1-app01)
  |
  |--- 1 GCP Production VM    (gcp-prod-us-central1-kafka01)
  |
  |--- 1 OCI Container        (gcp-worker-d4e5f in gcp-gke-prod)
  |
  TOTAL: 101 assets. One CVE node. One patching plan.
```

**Patching priority the graph provides:**
1. OCI Production Kafka nodes first — customer data pipelines, highest business impact if exploited
2. AWS Production app servers — active CVE-2023-38545 also present, compounding risk
3. GCP Production Kafka — same role as OCI Kafka, same risk profile
4. OCI staging + containers — lower priority, no active exploitation confirmed

No individual Qualys report across OCI, AWS, and GCP has this view. Each cloud team would plan patching independently, potentially scheduling OCI and GCP kafka nodes in the same maintenance window with no awareness of the combined exposure.

---

## 5. GraphRAG Queries — Example Answers with Citations

### Query 1: "Which production assets are exposed to CVEs under active exploitation right now — and what should I fix first?"

**How GraphRAG processes this:**
1. Vector search retrieves TI chunks on active exploitation for CVE-2023-36884, CVE-2023-38545, CVE-2021-44228
2. Graph traversal: CVE nodes → ThreatAlert nodes (confirmed active) → Asset/Container nodes (unpatched)
3. Bridge Agent joins Qualys unpatched status + CrowdStrike active detection + Prisma amplifying misconfigs
4. Orchestrator ranks by: CVSS × exploitation confirmed × environment=production × amplifying misconfiguration
5. Citation Validator confirms every claim has a source reference before including in the answer

**GraphRAG Answer:**

> **PRIORITY 1 — ISOLATE NOW (Nation-State, Active Exploitation, Cross-Cloud Pivot Risk):**
>
> **az-prod-eastus-web01** (Azure Production, Windows Server 2019) carries **CVE-2023-36884** (CVSS 8.8, Windows MSHTML RCE). CrowdStrike detection **CS-DET-001** (2023-10-14 03:22 UTC) confirms an active exploit attempt by **Storm-0978**, a GRU-linked Russian APT. The vulnerability remains unpatched as of last Qualys scan (2023-10-16). Graph traversal shows this host is the entry point of a 4-hop attack path that reaches AWS production databases via a misconfigured IAM role with admin privileges (PC-AWS-003). Two additional Azure VMs (az-prod-eastus-app01, az-prod-westeu-app01) carry the same CVE and are reachable via lateral movement.
> *[Sources: Qualys Azure scan 2023-10-16 | CrowdStrike CS-DET-001 | CISA KEV 2023-07-11 | Prisma Cloud PC-AWS-003]*
>
> **PRIORITY 2 — PATCH IMMEDIATELY (CVSS 10.0, Active Exploitation in OCI Containers):**
>
> Container **iics-channel-8f3d2** (OCI prod cluster oci-prod-k8s, image infa/channel:3.4.0) carries **CVE-2021-44228** (Log4Shell, CVSS 10.0). CrowdStrike **CS-DET-003** (2023-10-16 08:05 UTC) confirms a JNDI DNS callback to external IP 185.220.x.x — active exploitation in progress. Two additional containers on the same cluster (**cdi-saas-a1b2c**, **cdi-dtt-m1n2p**) carry the same vulnerability with no CrowdStrike alert yet. Prisma Cloud PC-OCI-001 flags a publicly readable OCI storage bucket in the same environment that represents a ready exfiltration target.
> *[Sources: Prisma Compute oci-prod-k8s | CrowdStrike CS-DET-003 | Prisma Cloud PC-OCI-001 | CISA KEV (persistent)]*
>
> **PRIORITY 3 — FIX THIS WEEK (CVSS 9.8, Active Exploit + Open Firewall + Admin IAM):**
>
> **aws-prod-us-east1-web01** (AWS Production, Amazon Linux 2) carries **CVE-2023-38545** (curl heap overflow, CVSS 9.8). CrowdStrike **CS-DET-002** (2023-10-15 11:47 UTC) confirms an active exploitation attempt. This host is further exposed by two Prisma Cloud findings: **PC-AWS-002** (unrestricted inbound SSH 0.0.0.0/0) creates an open network path, and **PC-AWS-003** (IAM admin role with no MFA) sits one hop away — giving a successful attacker full cloud admin access.
> *[Sources: Qualys AWS scan 2023-10-16 | CrowdStrike CS-DET-002 | Prisma Cloud PC-AWS-002, PC-AWS-003]*
>
> **PRIORITY 4 — NEXT PATCH CYCLE (High, No Active Exploitation Yet):**
>
> 97 OCI production VMs carry **CVE-2022-3564** (Linux kernel, CVSS 7.1) and **CVE-2023-2828** (BIND9, CVSS 7.5), both unpatched. Kafka nodes handling real-time data pipelines should be prioritised within this group. No active exploitation in your environment yet, but both CVEs are on CISA KEV. Same CVE-2022-3564 also present on 2 AWS VMs, 1 GCP VM, and 1 container — 101 total assets, one patching plan.
> *[Sources: Qualys OCI scan 2023-10-16, 97 hosts, first detected 2023-08-28]*

---

### Query 2: "Is OCI more or less exposed than AWS and Azure right now?"

**GraphRAG Answer:**

> **Azure Production — CRITICAL (Nation-State Active):**
> 3 production Windows VMs all carry CVE-2023-36884 (CVSS 8.8). Active exploitation by Storm-0978 confirmed on web01. This is the only cloud environment where a nation-state threat actor is confirmed active in your footprint today. Risk elevated further by a cross-cloud attack path to AWS databases.
> *[Sources: Qualys Azure scan | CrowdStrike CS-DET-001]*
>
> **AWS Production — HIGH (Active Exploit + Amplifying Misconfigurations):**
> 5 VMs scanned. CVE-2023-38545 (CVSS 9.8) active on web01 with confirmed CrowdStrike detection. Open SSH (PC-AWS-002) and admin IAM with no MFA (PC-AWS-003) amplify the exposure. The IAM finding is the highest-consequence single item in the entire multi-cloud environment.
> *[Sources: Qualys AWS scan | Prisma Cloud PC-AWS-002, PC-AWS-003 | CrowdStrike CS-DET-002]*
>
> **OCI Production — HIGH (Breadth + Active Container Exploit):**
> 97 VMs carrying 4 common CVEs — broad exposure but lower individual severity than Azure/AWS. However, OCI k8s cluster has active Log4Shell exploitation on iics-channel-8f3d2 with two adjacent unalerted containers. Combined: highest asset count, second-highest active exploitation count.
> *[Sources: Qualys OCI scan | Prisma Compute | CrowdStrike CS-DET-003 | Prisma Cloud PC-OCI-001]*
>
> **GCP Production — MEDIUM (Unpatched, No Active Exploitation):**
> 4 VMs including CVE-2023-38545 (CVSS 9.8) on api01 — same high-severity curl vulnerability present in AWS. GCP firewall PC-GCP-004 (allow-all ingress) is a Critical finding but no active exploitation confirmed today.
> *[Sources: Qualys GCP scan | Prisma Cloud PC-GCP-004]*
>
> **Risk Summary:**
>
> | Cloud | Prod VMs | Active Exploits Confirmed | Highest CVSS Exposed | Amplifying Misconfigs | Risk |
> |-------|----------|--------------------------|----------------------|-----------------------|------|
> | Azure | 3 (+ 1 container) | 1 (Storm-0978, nation-state) | 8.8 | None flagged | CRITICAL |
> | AWS | 5 (+ 2 containers) | 1 (curl, CS-DET-002) | 9.8 | PC-AWS-002, PC-AWS-003 | HIGH |
> | OCI | 97 (+ 3 containers) | 1 container (Log4Shell) | 10.0 (container) | PC-OCI-001 | HIGH |
> | GCP | 4 (+ 1 container) | 0 | 9.8 (api01, unconfirmed) | PC-GCP-004 | MEDIUM |

---

### Query 3: "If Storm-0978 already has a foothold on az-prod-eastus-web01, what is the blast radius and what should we isolate first?"

**How GraphRAG processes this:**
1. ThreatActor node for Storm-0978 → all linked ThreatAlert nodes → confirmed entry point
2. Graph traversal from compromised Asset → same subnet Assets (lateral movement candidates)
3. Graph traversal from Asset → CloudResource → Misconfiguration (amplifying paths)
4. Cross-cloud pivot: CloudResource → IAM Misconfiguration → downstream Assets in other clouds
5. Orchestrator scores each hop by: reachability × consequence × ease of isolation
6. Answer orders isolation actions by blast radius reduction per action

**GraphRAG Answer:**

> **CONFIRMED FOOTHOLD:** az-prod-eastus-web01 (Azure Production, 10.50.0.8, Windows Server 2019)
> Storm-0978 exploitation of CVE-2023-36884 confirmed — CrowdStrike CS-DET-001, 2023-10-14 03:22 UTC. Vulnerability unpatched at last Qualys scan (2023-10-16).
>
> **BLAST RADIUS — 4 hops from confirmed entry point:**
>
> **Hop 1 — Same Azure subnet (reachable via SMB/RDP without additional exploitation):**
> - az-prod-eastus-app01 (10.50.0.14, Windows Server 2022) — CVE-2023-36884 (same, unpatched) + CVE-2023-38545 (CVSS 9.8, also unpatched). Reachable via lateral movement within Azure eastus subnet.
> - az-prod-westeu-app01 (10.50.2.9, Windows Server 2019) — CVE-2023-36884 unpatched. Different region, same infa-prod subscription — reachable via subscription-level access.
> *[Source: Qualys Azure scan 2023-10-16]*
>
> **Hop 2 — Container cluster (reachable if web server has k8s API access):**
> - az-webapp-j9k0l (az-aks-prod cluster) — Windows container, CVE-2023-36884 unpatched. If web01 has a service account bound to az-aks-prod, attacker gains container cluster access.
> *[Source: Prisma Compute az-aks-prod]*
>
> **Hop 3 — Cross-cloud IAM pivot (highest consequence — changes everything):**
> - iam-role-infa-cicd-deploy (AWS) — admin permissions, no MFA enforcement (Prisma Cloud PC-AWS-003). If Storm-0978 harvests credentials from any compromised Azure VM, they can assume this role and gain full AWS cloud admin access: create/delete IAM users, read all S3 buckets, modify security groups, push code through CI/CD pipelines.
> *[Source: Prisma Cloud PC-AWS-003]*
>
> **Hop 4 — AWS production assets via stolen IAM (full lateral cloud compromise):**
> - aws-prod-us-east1-web01 (10.10.1.15) — open SSH 0.0.0.0/0 (PC-AWS-002), directly accessible from internet once IAM pivot is complete
> - aws-prod-us-east1-app01 — same security group, same open SSH exposure
> - aws-staging-us-east1-db01 — database server, highest data value target in the entire environment
> *[Source: Qualys AWS scan | Prisma Cloud PC-AWS-002]*
>
> **ISOLATION PRIORITY — ordered by blast radius reduction per action:**
>
> | # | Action | What it stops | Owner | Urgency |
> |---|--------|---------------|-------|---------|
> | 1 | Network isolate az-prod-eastus-web01 (Azure NSG block all outbound) | Stops lateral movement to Hop 1, breaks Storm-0978 C2 channel | Azure team | Immediate |
> | 2 | Revoke or scope-down iam-role-infa-cicd-deploy (remove admin, enforce MFA) | Closes the cross-cloud pivot — single action that protects all of AWS | AWS team | Immediate |
> | 3 | Patch CVE-2023-36884 on az-prod-eastus-app01 and az-prod-westeu-app01 | Eliminates Hop 1 lateral movement targets | Windows/patch team | Within 4 hours |
> | 4 | Remove unrestricted SSH on sg-0d4f2a19 (PC-AWS-002) | Closes open network path to AWS prod even if IAM compromise occurs | AWS team | Within 4 hours |
> | 5 | Rebuild OCI containers iics-channel-8f3d2, cdi-saas-a1b2c, cdi-dtt-m1n2p (Log4Shell) | Prevents secondary attacker entry during primary incident response | Container/OCI team | Within 24 hours |
>
> *[All sources: CrowdStrike CS-DET-001 | Qualys Azure scan | Prisma Cloud PC-AWS-002, PC-AWS-003 | Prisma Compute az-aks-prod]*

---

### Query 4: "Which production containers are running libraries that Black Duck already flagged in dev — and did we get exploited because of them?"

**How GraphRAG processes this:**
1. Graph traversal: Application nodes (Black Duck) → Component nodes → CVE nodes
2. Cross-link via DEPLOYED_AS: Application → Container (production) — the name-matching join
3. Check each CVE for active ThreatAlert nodes — was this library actually exploited?
4. Check for any CVEs Black Duck found that have no production detection yet — pre-emptive warnings
5. Reconstruct timeline: Black Duck scan date vs production deployment date vs CrowdStrike alert date

**GraphRAG Answer:**

> **ALREADY EXPLOITED — Library flagged in dev, now under active attack in production:**
>
> **infa/channel** (Black Duck project) contains **log4j-core 2.14.1** which carries **CVE-2021-44228** (Log4Shell, CVSS 10.0). Black Duck flagged this on **2023-10-10** with fix available: upgrade to **2.17.1**. The fix was not applied before deployment. Container **iics-channel-8f3d2** (OCI production, image infa/channel:3.4.0) deployed this vulnerable library to production and CrowdStrike detected active Log4Shell exploitation on **2023-10-16** — **6 days after Black Duck's warning**. Two additional containers on the same cluster (cdi-saas-a1b2c, cdi-dtt-m1n2p) carry the same library, no CrowdStrike alert yet.
> *[Sources: Black Duck scan 2023-10-10 | Prisma Compute oci-prod-k8s | CrowdStrike CS-DET-003]*
>
> **PRE-EMPTIVE WARNING — Black Duck flagged this in dev, not yet exploited in production:**
>
> **infa/cdi-saas** contains **commons-text 1.9** which carries **CVE-2022-42889** (Apache Text4Shell, CVSS 9.8). Black Duck flagged this on **2023-10-10** with fix available: upgrade to **1.10.0**. Production container **cdi-saas-a1b2c** is running this library right now. No CrowdStrike detection yet — but given that the same team missed Log4Shell, this should be treated as imminent.
> *[Sources: Black Duck scan 2023-10-10 | Prisma Compute oci-prod-k8s]*
>
> **ALSO IN PRODUCTION — curl 7.88.1 in api-gw container:**
>
> **infa/api-gw** contains **curl 7.88.1** carrying **CVE-2023-38545** (CVSS 9.8). Production container **aws-api-gw-f7g8h** (AWS EKS) is running this version. Black Duck provides the exact fix: **upgrade to curl 8.4.0**. CrowdStrike CS-DET-002 has already confirmed active exploitation of this CVE on aws-prod-us-east1-web01 — the same CVE is now confirmed active in your environment.
> *[Sources: Black Duck scan 2023-10-11 | Prisma Compute aws-eks-prod | CrowdStrike CS-DET-002]*
>
> **SHIFT-LEFT SUMMARY — Time between Black Duck warning and active exploitation:**
>
> | Application | Library | CVE | Black Duck Warning | Active Exploit Detected | Gap |
> |-------------|---------|-----|--------------------|------------------------|-----|
> | infa/channel | log4j-core 2.14.1 | CVE-2021-44228 | 2023-10-10 | 2023-10-16 (CS-DET-003) | 6 days |
> | infa/api-gw | curl 7.88.1 | CVE-2023-38545 | 2023-10-11 | 2023-10-15 (CS-DET-002) | 4 days |
> | infa/cdi-saas | commons-text 1.9 | CVE-2022-42889 | 2023-10-10 | Not yet | — |
>
> *All three applications had actionable fix versions available before exploitation. The graph proves the shift-left signal existed — it was not acted on in time.*

---

## 6. What This Demonstrates That No Single Tool Can Show

| Question | Qualys Only | CrowdStrike Only | Prisma Cloud Only | Black Duck Only | Knowledge Graph |
|----------|-------------|-----------------|-------------------|-----------------|-----------------|
| Which unpatched vulns are under active nation-state exploit? | No alert data | No patch status | No patch status | No production visibility | Joins all sources |
| What is the blast radius from a confirmed compromise? | No lateral movement logic | Single-alert scope only | No vuln or exploit context | No runtime data | Full 4-hop traversal |
| Which assets can an attacker reach via open misconfigs after initial access? | No network config | No config data | No exploit context | No runtime data | Joins vuln + alert + config |
| Which containers on the same cluster as an attacked container are also exposed? | No container data | Single-container alert scope | Limited cluster context | No runtime data | Graph traversal across cluster |
| Which unpatched hosts are behind open firewalls AND under active exploit? | No network config | No patch status | No patch status | No runtime data | Joins all sources |
| How many assets share the same CVE across all clouds? | Per-cloud reports only | Not a vuln scanner | Not a vuln scanner | Non-prod only | Single CVE node, all edges |
| Which exact library needs to be upgraded and to what version? | No library data | No library data | No library data | Yes — library + fix version | Library + fix + production impact |
| Were we warned in dev before the attacker arrived in production? | No dev data | No dev data | No dev data | Yes — scan date only | Full timeline: warning → deployment → exploit |
| Which dev-flagged CVEs are in production but not yet exploited — pre-emptive warnings? | No dev data | No detections yet | No dev data | Dev only, no production link | Joins Black Duck dev + Prisma production |
| Ranked isolation actions to minimise blast radius? | Per-tool priority only | Alert-only view | Config-only view | Fix-version only | GraphRAG answer with citations |

---

## 7. Next Steps

1. **Build ingestion agents** for each source using the field mappings in Section 2
2. **Create Cypher statements** for each node/relationship type in Section 3B to load demo data into Neo4j
3. **Load dummy data** into Neo4j to validate the graph schema and run the three queries above against real graph traversals
4. **Test GraphRAG queries** against dummy data to tune vector retrieval and agent prompts
5. **Connect live APIs** (Qualys, Prisma, CrowdStrike) via MCP servers once credentials are provided

**Estimated time to load this demo into Neo4j and run the three queries above: 2–3 hours of developer time.**
