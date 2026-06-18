// ============================================================
// SecurityGraph GraphRAG Demo — Neo4j AuraDB Load Script
// Version: 2.0 | 2026-06-01 | Added Black Duck SCA (Sections 14-18, Queries 6-7)
//
// HOW TO USE:
// 1. Go to https://console.neo4j.io → sign up free → Create Free instance
// 2. Save the auto-generated password shown on screen (you only see it once)
// 3. Click "Open" on your instance → Neo4j Browser opens
// 4. Connect with: username = neo4j, password = (what you saved)
// 5. Paste each SECTION below one at a time → press Ctrl+Enter to run
// 6. Run sections IN ORDER: 1 → 2 → 3 → ... → 18
// 7. After loading, run the DEMO QUERIES at the bottom (Queries 1-7)
//
// To see the visual graph after any query: click the graph icon
// (circle with dots) in the result panel, not the table icon
// ============================================================


// ============================================================
// SECTION 1: Constraints — Run this first
// Creates unique indexes so data loads cleanly
// ============================================================

CREATE CONSTRAINT cve_unique IF NOT EXISTS FOR (c:CVE) REQUIRE c.cve_id IS UNIQUE;
CREATE CONSTRAINT asset_unique IF NOT EXISTS FOR (a:Asset) REQUIRE a.ip IS UNIQUE;
CREATE CONSTRAINT container_unique IF NOT EXISTS FOR (c:Container) REQUIRE c.container_id IS UNIQUE;
CREATE CONSTRAINT misconfig_unique IF NOT EXISTS FOR (m:Misconfiguration) REQUIRE m.finding_id IS UNIQUE;
CREATE CONSTRAINT alert_unique IF NOT EXISTS FOR (t:ThreatAlert) REQUIRE t.detection_id IS UNIQUE;
CREATE CONSTRAINT actor_unique IF NOT EXISTS FOR (a:ThreatActor) REQUIRE a.name IS UNIQUE;
CREATE CONSTRAINT resource_unique IF NOT EXISTS FOR (r:CloudResource) REQUIRE r.resource_id IS UNIQUE;
CREATE CONSTRAINT app_unique IF NOT EXISTS FOR (a:Application) REQUIRE a.name IS UNIQUE;
CREATE CONSTRAINT component_unique IF NOT EXISTS FOR (c:Component) REQUIRE c.id IS UNIQUE;


// ============================================================
// SECTION 2: CVE Bridge Nodes
// One node per CVE — shared across all tools (the key architecture)
// ============================================================

UNWIND [
  {cve_id: 'CVE-2021-44228', cvss_base: 10.0, description: 'Apache Log4Shell — RCE via JNDI injection in Log4j', kev_listed: true},
  {cve_id: 'CVE-2023-38545', cvss_base: 9.8,  description: 'curl/libcurl heap overflow — RCE via SOCKS5 proxy', kev_listed: true},
  {cve_id: 'CVE-2023-36884', cvss_base: 8.8,  description: 'Windows MSHTML RCE 0-day — exploited by Storm-0978', kev_listed: true},
  {cve_id: 'CVE-2023-35311', cvss_base: 8.8,  description: 'Microsoft Outlook security feature bypass — phishing vector', kev_listed: false},
  {cve_id: 'CVE-2020-15778', cvss_base: 7.8,  description: 'OpenSSH scp command injection', kev_listed: false},
  {cve_id: 'CVE-2023-2828',  cvss_base: 7.5,  description: 'BIND9 NXDOMAIN flood denial of service', kev_listed: true},
  {cve_id: 'CVE-2023-44487', cvss_base: 7.5,  description: 'HTTP/2 Rapid Reset Attack — denial of service', kev_listed: true},
  {cve_id: 'CVE-2023-22043', cvss_base: 7.5,  description: 'Azul Java unspecified vulnerability', kev_listed: false},
  {cve_id: 'CVE-2022-3564',  cvss_base: 7.1,  description: 'Linux kernel Bluetooth use-after-free', kev_listed: false},
  {cve_id: 'CVE-2020-8631',  cvss_base: 7.1,  description: 'cloud-init sensitive data exposure', kev_listed: false},
  {cve_id: 'CVE-2023-28484', cvss_base: 5.9,  description: 'libxml2 NULL dereference — denial of service', kev_listed: false},
  {cve_id: 'CVE-2022-42889', cvss_base: 9.8,  description: 'Apache Commons Text RCE via variable interpolation (Text4Shell)', kev_listed: true}
] AS row
MERGE (c:CVE {cve_id: row.cve_id})
SET c.cvss_base = row.cvss_base,
    c.description = row.description,
    c.kev_listed = row.kev_listed;


// ============================================================
// SECTION 3: Asset Nodes — OCI (real sample data)
// ============================================================

UNWIND [
  {ip: '10.171.32.43',  hostname: 'cdi-prod-oci-use1-r44-cdi1-1',          os: 'CentOS 7.9.2009', environment: 'Production', cloud: 'OCI', region: 'us-east-1', role: 'app'},
  {ip: '10.171.0.239',  hostname: 'iics-prod-use1-oci-r44-kafka01',         os: 'CentOS 7.9.2009', environment: 'Production', cloud: 'OCI', region: 'us-east-1', role: 'kafka'},
  {ip: '10.171.128.61', hostname: 'iics-prod-maids-oci-r44-kafka01',        os: 'CentOS 7.9.2009', environment: 'Production', cloud: 'OCI', region: 'us-east-1', role: 'kafka'},
  {ip: '10.174.128.94', hostname: 'cdi-prod-oci-rel-glb-r44-cdiglbl-1',     os: 'CentOS 7.9.2009', environment: 'Production', cloud: 'OCI', region: 'global',   role: 'app'},
  {ip: '10.60.48.89',   hostname: 'cdi-staging-oci-use1-r44-cdi1-1',        os: 'CentOS 7.9.2009', environment: 'Staging',    cloud: 'OCI', region: 'us-east-1', role: 'app'},
  {ip: '10.60.56.194',  hostname: 'taskflow-staging-use1-oci-r44-app01',    os: 'CentOS 7.9.2009', environment: 'Staging',    cloud: 'OCI', region: 'us-east-1', role: 'app'}
] AS row
MERGE (a:Asset {ip: row.ip})
SET a.hostname = row.hostname,
    a.os = row.os,
    a.environment = row.environment,
    a.cloud_provider = row.cloud,
    a.region = row.region,
    a.role = row.role,
    a.last_scan = '2023-10-16';


// ============================================================
// SECTION 4: Asset Nodes — AWS, GCP, Azure (dummy data)
// ============================================================

UNWIND [
  {ip: '10.10.1.15',  hostname: 'aws-prod-us-east1-web01.infacloudops.net',    os: 'Amazon Linux 2',     environment: 'Production', cloud: 'AWS',   region: 'us-east-1',    role: 'web'},
  {ip: '10.10.1.22',  hostname: 'aws-prod-us-east1-app01.infacloudops.net',    os: 'Amazon Linux 2',     environment: 'Production', cloud: 'AWS',   region: 'us-east-1',    role: 'app'},
  {ip: '10.10.2.8',   hostname: 'aws-staging-us-east1-db01.infacloudops.net',  os: 'RHEL 8.7',           environment: 'Staging',    cloud: 'AWS',   region: 'us-east-1',    role: 'database'},
  {ip: '10.10.2.31',  hostname: 'aws-prod-eu-west1-app01.infacloudops.net',    os: 'Amazon Linux 2',     environment: 'Production', cloud: 'AWS',   region: 'eu-west-1',    role: 'app'},
  {ip: '10.10.3.12',  hostname: 'aws-prod-ap-south1-api01.infacloudops.net',   os: 'Ubuntu 22.04',       environment: 'Production', cloud: 'AWS',   region: 'ap-south-1',   role: 'api'},
  {ip: '10.128.0.5',  hostname: 'gcp-prod-us-central1-worker01.infacloudops.net', os: 'Debian 11',       environment: 'Production', cloud: 'GCP',   region: 'us-central1',  role: 'worker'},
  {ip: '10.128.0.12', hostname: 'gcp-prod-us-central1-kafka01.infacloudops.net',  os: 'CentOS 7.9',      environment: 'Production', cloud: 'GCP',   region: 'us-central1',  role: 'kafka'},
  {ip: '10.128.1.7',  hostname: 'gcp-staging-eu-west1-app01.infacloudops.net',   os: 'Debian 11',        environment: 'Staging',    cloud: 'GCP',   region: 'eu-west1',     role: 'app'},
  {ip: '10.128.2.3',  hostname: 'gcp-prod-asia-east1-api01.infacloudops.net',    os: 'Ubuntu 22.04',     environment: 'Production', cloud: 'GCP',   region: 'asia-east1',   role: 'api'},
  {ip: '10.50.0.8',   hostname: 'az-prod-eastus-web01.infacloudops.net',      os: 'Windows Server 2019', environment: 'Production', cloud: 'Azure', region: 'eastus',       role: 'web'},
  {ip: '10.50.0.14',  hostname: 'az-prod-eastus-app01.infacloudops.net',      os: 'Windows Server 2022', environment: 'Production', cloud: 'Azure', region: 'eastus',       role: 'app'},
  {ip: '10.50.1.5',   hostname: 'az-staging-eastus-api01.infacloudops.net',   os: 'RHEL 8.8',           environment: 'Staging',    cloud: 'Azure', region: 'eastus',       role: 'api'},
  {ip: '10.50.2.9',   hostname: 'az-prod-westeu-app01.infacloudops.net',      os: 'Windows Server 2019', environment: 'Production', cloud: 'Azure', region: 'westeurope',   role: 'app'}
] AS row
MERGE (a:Asset {ip: row.ip})
SET a.hostname = row.hostname,
    a.os = row.os,
    a.environment = row.environment,
    a.cloud_provider = row.cloud,
    a.region = row.region,
    a.role = row.role,
    a.last_scan = '2023-10-16';


// ============================================================
// SECTION 5: Container Nodes (Prisma Compute — dummy)
// ============================================================

UNWIND [
  {id: 'iics-channel-8f3d2', image: 'infa/channel:3.4.0',     namespace: 'iics-prod', cluster: 'oci-prod-k8s',  cloud: 'OCI'},
  {id: 'cdi-saas-a1b2c',     image: 'infa/cdi-saas:4.1.2',    namespace: 'cdi-prod',  cluster: 'oci-prod-k8s',  cloud: 'OCI'},
  {id: 'cdi-dtt-m1n2p',      image: 'infa/dtt-service:3.1.0', namespace: 'cdi-prod',  cluster: 'oci-prod-k8s',  cloud: 'OCI'},
  {id: 'aws-api-gw-f7g8h',   image: 'infa/api-gw:2.1.0',      namespace: 'platform',  cluster: 'aws-eks-prod',  cloud: 'AWS'},
  {id: 'gcp-worker-d4e5f',   image: 'infa/taskworker:1.8.3',  namespace: 'workers',   cluster: 'gcp-gke-prod',  cloud: 'GCP'},
  {id: 'az-webapp-j9k0l',    image: 'infa/webapp:5.2.1',      namespace: 'webapp',    cluster: 'az-aks-prod',   cloud: 'Azure'}
] AS row
MERGE (c:Container {container_id: row.id})
SET c.image = row.image,
    c.namespace = row.namespace,
    c.cluster = row.cluster,
    c.cloud_provider = row.cloud,
    c.status = 'Running';


// ============================================================
// SECTION 6: CloudResource Nodes
// Security groups, IAM roles, k8s clusters, storage
// ============================================================

UNWIND [
  {id: 'sg-0d4f2a19',                       type: 'SecurityGroup',  cloud: 'AWS',   name: 'app-servers-sg',              region: 'us-east-1'},
  {id: 'iam-role-infa-cicd-deploy',          type: 'IAMRole',        cloud: 'AWS',   name: 'infa-cicd-deploy',            region: 'global'},
  {id: 'oci-prod-k8s',                       type: 'K8sCluster',     cloud: 'OCI',   name: 'oci-prod-k8s',                region: 'us-east-1'},
  {id: 'aws-eks-prod',                       type: 'K8sCluster',     cloud: 'AWS',   name: 'aws-eks-prod',                region: 'us-east-1'},
  {id: 'gcp-gke-prod',                       type: 'K8sCluster',     cloud: 'GCP',   name: 'gcp-gke-prod',                region: 'us-central1'},
  {id: 'az-aks-prod',                        type: 'K8sCluster',     cloud: 'Azure', name: 'az-aks-prod',                 region: 'eastus'},
  {id: 'oci-prod-objectstorage-infa-logs',   type: 'ObjectStorage',  cloud: 'OCI',   name: 'oci-prod-objectstorage-infa-logs', region: 'us-east-1'},
  {id: 'default-allow-all',                  type: 'FirewallRule',   cloud: 'GCP',   name: 'default-allow-all',           region: 'global'},
  {id: 'infa-prod-keyvault-01',              type: 'KeyVault',       cloud: 'Azure', name: 'infa-prod-keyvault-01',       region: 'eastus'}
] AS row
MERGE (r:CloudResource {resource_id: row.id})
SET r.type = row.type,
    r.cloud_provider = row.cloud,
    r.name = row.name,
    r.region = row.region;


// ============================================================
// SECTION 7: Misconfiguration Nodes (Prisma Cloud CSPM — dummy)
// ============================================================

UNWIND [
  {id: 'PC-OCI-001', resource: 'oci-prod-objectstorage-infa-logs', cloud: 'OCI',   policy: 'Object Storage bucket publicly readable',                     severity: 'High',     category: 'Data Exposure'},
  {id: 'PC-AWS-002', resource: 'sg-0d4f2a19',                      cloud: 'AWS',   policy: 'Security group allows unrestricted inbound SSH 0.0.0.0/0',    severity: 'Critical', category: 'Network Exposure'},
  {id: 'PC-AWS-003', resource: 'iam-role-infa-cicd-deploy',        cloud: 'AWS',   policy: 'IAM role has admin permissions with no MFA enforcement',       severity: 'High',     category: 'IAM Privilege'},
  {id: 'PC-GCP-004', resource: 'default-allow-all',                cloud: 'GCP',   policy: 'VPC firewall allows all ingress from 0.0.0.0/0',              severity: 'Critical', category: 'Network Exposure'},
  {id: 'PC-AZ-005',  resource: 'infa-prod-keyvault-01',            cloud: 'Azure', policy: 'Key Vault soft delete not enabled — secrets unrecoverable',   severity: 'Medium',   category: 'Data Protection'}
] AS row
MERGE (m:Misconfiguration {finding_id: row.id})
SET m.resource = row.resource,
    m.cloud_provider = row.cloud,
    m.policy = row.policy,
    m.severity = row.severity,
    m.category = row.category;


// ============================================================
// SECTION 8: ThreatActor and ThreatAlert Nodes (CrowdStrike — dummy)
// ============================================================

MERGE (a:ThreatActor {name: 'Storm-0978'})
SET a.aliases = ['RomCom', 'DEV-0978'],
    a.motivation = 'Espionage, ransomware',
    a.nation_state = 'Russia',
    a.attribution = 'GRU-linked',
    a.tlp = 'TLP:WHITE';

UNWIND [
  {id: 'CS-DET-001', host_ip: '10.50.0.8',   alert: 'Storm-0978 MSHTML exploit — malicious Word doc callback',          tactic: 'T1190', tactic_name: 'Exploit Public-Facing App',             cve_id: 'CVE-2023-36884', severity: 'Critical', timestamp: '2023-10-14T03:22:11Z', actor: 'Storm-0978'},
  {id: 'CS-DET-002', host_ip: '10.10.1.15',  alert: 'curl heap overflow exploitation — crafted SOCKS5 proxy response',  tactic: 'T1203', tactic_name: 'Exploitation for Client Execution',     cve_id: 'CVE-2023-38545', severity: 'High',     timestamp: '2023-10-15T11:47:33Z', actor: null},
  {id: 'CS-DET-003', host_ip: 'container',   alert: 'Log4Shell JNDI DNS callback to external resolver 185.220.x.x',    tactic: 'T1059', tactic_name: 'Command and Scripting Interpreter',     cve_id: 'CVE-2021-44228', severity: 'Critical', timestamp: '2023-10-16T08:05:52Z', actor: null}
] AS row
MERGE (t:ThreatAlert {detection_id: row.id})
SET t.alert = row.alert,
    t.tactic = row.tactic,
    t.tactic_name = row.tactic_name,
    t.cve_linked = row.cve_id,
    t.severity = row.severity,
    t.timestamp = row.timestamp;


// ============================================================
// SECTION 9A: Asset Vulnerability Relationships — OCI
// Creates Vulnerability node per (Asset, CVE) pair, links both
// ============================================================

UNWIND [
  {ip: '10.171.32.43', cve_id: 'CVE-2023-2828',  qid: 257247, severity: 4, cvss: 7.5, first_detected: '2023-10-12', last_detected: '2023-10-16'},
  {ip: '10.171.32.43', cve_id: 'CVE-2022-3564',  qid: 257246, severity: 4, cvss: 7.1, first_detected: '2023-10-12', last_detected: '2023-10-16'},
  {ip: '10.171.32.43', cve_id: 'CVE-2020-15778', qid: 105936, severity: 3, cvss: 7.8, first_detected: '2023-10-12', last_detected: '2023-10-16'},
  {ip: '10.171.32.43', cve_id: 'CVE-2020-8631',  qid: 256988, severity: 2, cvss: 7.1, first_detected: '2023-10-12', last_detected: '2023-10-16'},
  {ip: '10.171.0.239', cve_id: 'CVE-2023-2828',  qid: 257247, severity: 4, cvss: 7.5, first_detected: '2023-10-12', last_detected: '2023-10-16'},
  {ip: '10.171.0.239', cve_id: 'CVE-2022-3564',  qid: 257246, severity: 4, cvss: 7.1, first_detected: '2023-10-12', last_detected: '2023-10-16'},
  {ip: '10.171.0.239', cve_id: 'CVE-2020-15778', qid: 105936, severity: 3, cvss: 7.8, first_detected: '2023-10-12', last_detected: '2023-10-16'},
  {ip: '10.171.128.61', cve_id: 'CVE-2023-2828', qid: 257247, severity: 4, cvss: 7.5, first_detected: '2023-10-12', last_detected: '2023-10-16'},
  {ip: '10.171.128.61', cve_id: 'CVE-2022-3564', qid: 257246, severity: 4, cvss: 7.1, first_detected: '2023-10-12', last_detected: '2023-10-16'},
  {ip: '10.174.128.94', cve_id: 'CVE-2023-2828', qid: 257247, severity: 4, cvss: 7.5, first_detected: '2023-10-12', last_detected: '2023-10-16'},
  {ip: '10.174.128.94', cve_id: 'CVE-2022-3564', qid: 257246, severity: 4, cvss: 7.1, first_detected: '2023-10-12', last_detected: '2023-10-16'},
  {ip: '10.60.48.89',  cve_id: 'CVE-2023-2828',  qid: 257247, severity: 4, cvss: 7.5, first_detected: '2023-08-28', last_detected: '2023-10-16'},
  {ip: '10.60.48.89',  cve_id: 'CVE-2022-3564',  qid: 257246, severity: 4, cvss: 7.1, first_detected: '2023-08-28', last_detected: '2023-10-16'},
  {ip: '10.60.48.89',  cve_id: 'CVE-2020-15778', qid: 105936, severity: 3, cvss: 7.8, first_detected: '2023-09-01', last_detected: '2023-10-16'},
  {ip: '10.60.56.194', cve_id: 'CVE-2023-22043', qid: 378692, severity: 3, cvss: 7.5, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.60.56.194', cve_id: 'CVE-2022-3564',  qid: 257246, severity: 4, cvss: 7.1, first_detected: '2023-09-01', last_detected: '2023-10-16'}
] AS row
MATCH (a:Asset {ip: row.ip})
MATCH (c:CVE {cve_id: row.cve_id})
MERGE (v:Vulnerability {id: row.ip + ':' + row.cve_id})
SET v.qid = row.qid,
    v.severity = row.severity,
    v.cvss_base = row.cvss,
    v.first_detected = row.first_detected,
    v.last_detected = row.last_detected
MERGE (a)-[:HAS_VULNERABILITY]->(v)
MERGE (v)-[:MAPS_TO_CVE]->(c);


// ============================================================
// SECTION 9B: Asset Vulnerability Relationships — AWS, GCP, Azure
// ============================================================

UNWIND [
  {ip: '10.10.1.15',  cve_id: 'CVE-2023-44487', severity: 4, cvss: 7.5, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.10.1.15',  cve_id: 'CVE-2023-38545', severity: 5, cvss: 9.8, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.10.1.15',  cve_id: 'CVE-2023-2828',  severity: 4, cvss: 7.5, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.10.1.22',  cve_id: 'CVE-2022-3564',  severity: 4, cvss: 7.1, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.10.1.22',  cve_id: 'CVE-2023-38545', severity: 5, cvss: 9.8, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.10.2.8',   cve_id: 'CVE-2023-44487', severity: 4, cvss: 7.5, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.10.2.8',   cve_id: 'CVE-2023-28484', severity: 3, cvss: 5.9, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.10.2.31',  cve_id: 'CVE-2023-2828',  severity: 4, cvss: 7.5, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.10.2.31',  cve_id: 'CVE-2022-3564',  severity: 4, cvss: 7.1, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.10.3.12',  cve_id: 'CVE-2023-38545', severity: 5, cvss: 9.8, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.10.3.12',  cve_id: 'CVE-2023-44487', severity: 4, cvss: 7.5, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.128.0.5',  cve_id: 'CVE-2023-2828',  severity: 4, cvss: 7.5, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.128.0.5',  cve_id: 'CVE-2023-44487', severity: 4, cvss: 7.5, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.128.0.12', cve_id: 'CVE-2022-3564',  severity: 4, cvss: 7.1, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.128.0.12', cve_id: 'CVE-2020-15778', severity: 3, cvss: 7.8, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.128.1.7',  cve_id: 'CVE-2023-44487', severity: 4, cvss: 7.5, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.128.2.3',  cve_id: 'CVE-2023-38545', severity: 5, cvss: 9.8, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.50.0.8',   cve_id: 'CVE-2023-36884', severity: 5, cvss: 8.8, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.50.0.8',   cve_id: 'CVE-2023-35311', severity: 4, cvss: 8.8, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.50.0.14',  cve_id: 'CVE-2023-36884', severity: 5, cvss: 8.8, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.50.0.14',  cve_id: 'CVE-2023-38545', severity: 5, cvss: 9.8, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.50.1.5',   cve_id: 'CVE-2022-3564',  severity: 4, cvss: 7.1, first_detected: '2023-10-14', last_detected: '2023-10-16'},
  {ip: '10.50.2.9',   cve_id: 'CVE-2023-36884', severity: 5, cvss: 8.8, first_detected: '2023-10-14', last_detected: '2023-10-16'}
] AS row
MATCH (a:Asset {ip: row.ip})
MATCH (c:CVE {cve_id: row.cve_id})
MERGE (v:Vulnerability {id: row.ip + ':' + row.cve_id})
SET v.severity = row.severity,
    v.cvss_base = row.cvss,
    v.first_detected = row.first_detected,
    v.last_detected = row.last_detected
MERGE (a)-[:HAS_VULNERABILITY]->(v)
MERGE (v)-[:MAPS_TO_CVE]->(c);


// ============================================================
// SECTION 9C: Container Vulnerability Relationships
// ============================================================

UNWIND [
  {container_id: 'iics-channel-8f3d2', cve_id: 'CVE-2021-44228', severity: 5, cvss: 10.0},
  {container_id: 'iics-channel-8f3d2', cve_id: 'CVE-2023-44487', severity: 4, cvss: 7.5},
  {container_id: 'cdi-saas-a1b2c',     cve_id: 'CVE-2021-44228', severity: 5, cvss: 10.0},
  {container_id: 'cdi-saas-a1b2c',     cve_id: 'CVE-2023-2828',  severity: 4, cvss: 7.5},
  {container_id: 'cdi-dtt-m1n2p',      cve_id: 'CVE-2021-44228', severity: 5, cvss: 10.0},
  {container_id: 'aws-api-gw-f7g8h',   cve_id: 'CVE-2023-38545', severity: 5, cvss: 9.8},
  {container_id: 'aws-api-gw-f7g8h',   cve_id: 'CVE-2023-44487', severity: 4, cvss: 7.5},
  {container_id: 'gcp-worker-d4e5f',   cve_id: 'CVE-2023-44487', severity: 4, cvss: 7.5},
  {container_id: 'gcp-worker-d4e5f',   cve_id: 'CVE-2022-3564',  severity: 4, cvss: 7.1},
  {container_id: 'az-webapp-j9k0l',    cve_id: 'CVE-2023-36884', severity: 5, cvss: 8.8}
] AS row
MATCH (con:Container {container_id: row.container_id})
MATCH (c:CVE {cve_id: row.cve_id})
MERGE (v:Vulnerability {id: row.container_id + ':' + row.cve_id})
SET v.severity = row.severity,
    v.cvss_base = row.cvss
MERGE (con)-[:HAS_VULNERABILITY]->(v)
MERGE (v)-[:MAPS_TO_CVE]->(c);


// ============================================================
// SECTION 10: Infrastructure Relationships
// HOSTED_IN (Assets → CloudResources), RUNS_IN (Containers → Clusters)
// ============================================================

// AWS web01 and app01 share the same security group
MATCH (a:Asset {ip: '10.10.1.15'}), (r:CloudResource {resource_id: 'sg-0d4f2a19'}) MERGE (a)-[:HOSTED_IN]->(r);
MATCH (a:Asset {ip: '10.10.1.22'}), (r:CloudResource {resource_id: 'sg-0d4f2a19'}) MERGE (a)-[:HOSTED_IN]->(r);

// AWS IAM role is accessible from AWS app tier
MATCH (a:Asset {ip: '10.10.1.15'}), (r:CloudResource {resource_id: 'iam-role-infa-cicd-deploy'}) MERGE (a)-[:CAN_ASSUME]->(r);
MATCH (a:Asset {ip: '10.10.1.22'}), (r:CloudResource {resource_id: 'iam-role-infa-cicd-deploy'}) MERGE (a)-[:CAN_ASSUME]->(r);

// OCI containers on oci-prod-k8s cluster
MATCH (c:Container {container_id: 'iics-channel-8f3d2'}), (r:CloudResource {resource_id: 'oci-prod-k8s'}) MERGE (c)-[:RUNS_IN]->(r);
MATCH (c:Container {container_id: 'cdi-saas-a1b2c'}),     (r:CloudResource {resource_id: 'oci-prod-k8s'}) MERGE (c)-[:RUNS_IN]->(r);
MATCH (c:Container {container_id: 'cdi-dtt-m1n2p'}),      (r:CloudResource {resource_id: 'oci-prod-k8s'}) MERGE (c)-[:RUNS_IN]->(r);

// Other cloud containers
MATCH (c:Container {container_id: 'aws-api-gw-f7g8h'}), (r:CloudResource {resource_id: 'aws-eks-prod'}) MERGE (c)-[:RUNS_IN]->(r);
MATCH (c:Container {container_id: 'gcp-worker-d4e5f'}), (r:CloudResource {resource_id: 'gcp-gke-prod'}) MERGE (c)-[:RUNS_IN]->(r);
MATCH (c:Container {container_id: 'az-webapp-j9k0l'}),  (r:CloudResource {resource_id: 'az-aks-prod'})  MERGE (c)-[:RUNS_IN]->(r);

// GCP firewall applies to GCP assets
MATCH (a:Asset {ip: '10.128.0.5'}),  (r:CloudResource {resource_id: 'default-allow-all'}) MERGE (a)-[:HOSTED_IN]->(r);
MATCH (a:Asset {ip: '10.128.0.12'}), (r:CloudResource {resource_id: 'default-allow-all'}) MERGE (a)-[:HOSTED_IN]->(r);
MATCH (a:Asset {ip: '10.128.2.3'}),  (r:CloudResource {resource_id: 'default-allow-all'}) MERGE (a)-[:HOSTED_IN]->(r);

// OCI storage is in same environment as OCI containers
MATCH (c:Container {container_id: 'iics-channel-8f3d2'}), (r:CloudResource {resource_id: 'oci-prod-objectstorage-infa-logs'}) MERGE (c)-[:ENVIRONMENT_PEER]->(r);


// ============================================================
// SECTION 11: Misconfiguration Relationships
// HAS_MISCONFIGURATION (CloudResource → Misconfig)
// AMPLIFIES_RISK_FOR (Misconfig → Asset)
// ============================================================

// Link misconfigs to their cloud resources
MATCH (r:CloudResource {resource_id: 'oci-prod-objectstorage-infa-logs'}), (m:Misconfiguration {finding_id: 'PC-OCI-001'}) MERGE (r)-[:HAS_MISCONFIGURATION]->(m);
MATCH (r:CloudResource {resource_id: 'sg-0d4f2a19'}),                      (m:Misconfiguration {finding_id: 'PC-AWS-002'}) MERGE (r)-[:HAS_MISCONFIGURATION]->(m);
MATCH (r:CloudResource {resource_id: 'iam-role-infa-cicd-deploy'}),         (m:Misconfiguration {finding_id: 'PC-AWS-003'}) MERGE (r)-[:HAS_MISCONFIGURATION]->(m);
MATCH (r:CloudResource {resource_id: 'default-allow-all'}),                 (m:Misconfiguration {finding_id: 'PC-GCP-004'}) MERGE (r)-[:HAS_MISCONFIGURATION]->(m);
MATCH (r:CloudResource {resource_id: 'infa-prod-keyvault-01'}),             (m:Misconfiguration {finding_id: 'PC-AZ-005'})  MERGE (r)-[:HAS_MISCONFIGURATION]->(m);

// Open SSH amplifies risk for both AWS assets behind that security group
MATCH (m:Misconfiguration {finding_id: 'PC-AWS-002'}), (a:Asset {ip: '10.10.1.15'}) MERGE (m)-[:AMPLIFIES_RISK_FOR]->(a);
MATCH (m:Misconfiguration {finding_id: 'PC-AWS-002'}), (a:Asset {ip: '10.10.1.22'}) MERGE (m)-[:AMPLIFIES_RISK_FOR]->(a);

// Admin IAM amplifies risk for all AWS production assets
MATCH (m:Misconfiguration {finding_id: 'PC-AWS-003'}), (a:Asset) WHERE a.cloud_provider = 'AWS' AND a.environment = 'Production' MERGE (m)-[:AMPLIFIES_RISK_FOR]->(a);

// GCP allow-all amplifies risk for all GCP production assets
MATCH (m:Misconfiguration {finding_id: 'PC-GCP-004'}), (a:Asset) WHERE a.cloud_provider = 'GCP' AND a.environment = 'Production' MERGE (m)-[:AMPLIFIES_RISK_FOR]->(a);


// ============================================================
// SECTION 12: Threat Relationships
// EXPLOITS_CVE, TARGETS, ATTRIBUTED_TO
// ============================================================

// CS-DET-001: Storm-0978 targeting Azure web01 via CVE-2023-36884
MATCH (t:ThreatAlert {detection_id: 'CS-DET-001'}), (c:CVE {cve_id: 'CVE-2023-36884'})   MERGE (t)-[:EXPLOITS_CVE]->(c);
MATCH (t:ThreatAlert {detection_id: 'CS-DET-001'}), (a:Asset {ip: '10.50.0.8'})           MERGE (t)-[:TARGETS]->(a);
MATCH (t:ThreatAlert {detection_id: 'CS-DET-001'}), (a:ThreatActor {name: 'Storm-0978'})  MERGE (t)-[:ATTRIBUTED_TO]->(a);
MATCH (a:ThreatActor {name: 'Storm-0978'}),          (c:CVE {cve_id: 'CVE-2023-36884'})   MERGE (a)-[:EXPLOITS]->(c);

// CS-DET-002: curl exploit on AWS web01
MATCH (t:ThreatAlert {detection_id: 'CS-DET-002'}), (c:CVE {cve_id: 'CVE-2023-38545'})   MERGE (t)-[:EXPLOITS_CVE]->(c);
MATCH (t:ThreatAlert {detection_id: 'CS-DET-002'}), (a:Asset {ip: '10.10.1.15'})          MERGE (t)-[:TARGETS]->(a);

// CS-DET-003: Log4Shell on OCI container
MATCH (t:ThreatAlert {detection_id: 'CS-DET-003'}), (c:CVE {cve_id: 'CVE-2021-44228'})            MERGE (t)-[:EXPLOITS_CVE]->(c);
MATCH (t:ThreatAlert {detection_id: 'CS-DET-003'}), (con:Container {container_id: 'iics-channel-8f3d2'}) MERGE (t)-[:TARGETS]->(con);


// ============================================================
// SECTION 13: AttackPath Nodes (pre-computed scenarios)
// ============================================================

// Attack Path 1: Storm-0978 Azure → AWS Database
MERGE (p:AttackPath {path_id: 'AP-001'})
SET p.name = 'Storm-0978: Azure Web → AWS Database',
    p.entry_point = 'az-prod-eastus-web01.infacloudops.net',
    p.target = 'aws-staging-us-east1-db01.infacloudops.net',
    p.hop_count = 4,
    p.score = 9.5,
    p.scenario = 'Nation-state pivot',
    p.status = 'ACTIVE — exploit confirmed on entry point';

MATCH (p:AttackPath {path_id: 'AP-001'}), (a:Asset {ip: '10.50.0.8'})     MERGE (p)-[:ENTRY_POINT]->(a);
MATCH (p:AttackPath {path_id: 'AP-001'}), (a:Asset {ip: '10.10.2.8'})     MERGE (p)-[:TARGET]->(a);
MATCH (p:AttackPath {path_id: 'AP-001'}), (c:CVE {cve_id: 'CVE-2023-36884'}) MERGE (p)-[:LEVERAGES]->(c);
MATCH (p:AttackPath {path_id: 'AP-001'}), (m:Misconfiguration {finding_id: 'PC-AWS-003'}) MERGE (p)-[:AMPLIFIED_BY]->(m);

// Attack Path 2: Log4Shell Container Blast Radius
MERGE (p:AttackPath {path_id: 'AP-002'})
SET p.name = 'Log4Shell: Active Container → Adjacent Containers + Exfil',
    p.entry_point = 'iics-channel-8f3d2',
    p.target = 'oci-prod-objectstorage-infa-logs',
    p.hop_count = 2,
    p.score = 9.2,
    p.scenario = 'Container blast radius',
    p.status = 'ACTIVE — DNS callback confirmed';

MATCH (p:AttackPath {path_id: 'AP-002'}), (con:Container {container_id: 'iics-channel-8f3d2'})  MERGE (p)-[:ENTRY_POINT]->(con);
MATCH (p:AttackPath {path_id: 'AP-002'}), (r:CloudResource {resource_id: 'oci-prod-objectstorage-infa-logs'}) MERGE (p)-[:TARGET]->(r);
MATCH (p:AttackPath {path_id: 'AP-002'}), (c:CVE {cve_id: 'CVE-2021-44228'})                    MERGE (p)-[:LEVERAGES]->(c);
MATCH (p:AttackPath {path_id: 'AP-002'}), (m:Misconfiguration {finding_id: 'PC-OCI-001'})       MERGE (p)-[:AMPLIFIED_BY]->(m);

// Attack Path 3: AWS curl → IAM Admin Takeover
MERGE (p:AttackPath {path_id: 'AP-003'})
SET p.name = 'AWS curl RCE → Open SSH → Cloud Admin',
    p.entry_point = 'aws-prod-us-east1-web01.infacloudops.net',
    p.target = 'iam-role-infa-cicd-deploy',
    p.hop_count = 3,
    p.score = 8.8,
    p.scenario = 'Cloud admin takeover',
    p.status = 'ACTIVE — exploit confirmed on entry point';

MATCH (p:AttackPath {path_id: 'AP-003'}), (a:Asset {ip: '10.10.1.15'})           MERGE (p)-[:ENTRY_POINT]->(a);
MATCH (p:AttackPath {path_id: 'AP-003'}), (r:CloudResource {resource_id: 'iam-role-infa-cicd-deploy'}) MERGE (p)-[:TARGET]->(r);
MATCH (p:AttackPath {path_id: 'AP-003'}), (c:CVE {cve_id: 'CVE-2023-38545'})     MERGE (p)-[:LEVERAGES]->(c);
MATCH (p:AttackPath {path_id: 'AP-003'}), (m:Misconfiguration {finding_id: 'PC-AWS-002'}) MERGE (p)-[:AMPLIFIED_BY]->(m);


// ============================================================
// VERIFY: Check node and relationship counts after loading
// Run this last to confirm everything loaded correctly
// ============================================================

MATCH (n) RETURN labels(n)[0] AS NodeType, count(n) AS Count ORDER BY Count DESC;


// ============================================================
// DEMO QUERY 1 — "Show me all active exploits and what they hit"
// Paste this and click the GRAPH icon in results (not table)
// ============================================================

MATCH (t:ThreatAlert)-[:TARGETS]->(target)
MATCH (t)-[:EXPLOITS_CVE]->(c:CVE)
OPTIONAL MATCH (t)-[:ATTRIBUTED_TO]->(actor:ThreatActor)
RETURN t, target, c, actor;


// ============================================================
// DEMO QUERY 2 — "Blast radius: everything reachable from Azure web01"
// Shows the Storm-0978 attack path visually
// ============================================================

MATCH (entry:Asset {ip: '10.50.0.8'})
MATCH (entry)-[:HAS_VULNERABILITY]->(v)-[:MAPS_TO_CVE]->(c:CVE)
MATCH (t:ThreatAlert)-[:TARGETS]->(entry)
MATCH (other:Asset)-[:HAS_VULNERABILITY]->(v2)-[:MAPS_TO_CVE]->(c)
WHERE other <> entry
OPTIONAL MATCH (t)-[:ATTRIBUTED_TO]->(actor:ThreatActor)
RETURN entry, t, c, other, actor;


// ============================================================
// DEMO QUERY 3 — "Which assets share CVE-2022-3564 across all clouds?"
// Shows the 101-asset cross-cloud CVE breadth scenario
// ============================================================

MATCH (n)-[:HAS_VULNERABILITY]->(v)-[:MAPS_TO_CVE]->(c:CVE {cve_id: 'CVE-2022-3564'})
RETURN labels(n)[0] AS Type,
       n.hostname AS Asset,
       n.cloud_provider AS Cloud,
       n.environment AS Environment,
       c.cvss_base AS CVSS
ORDER BY n.cloud_provider, n.environment;


// ============================================================
// DEMO QUERY 4 — "Show all pre-computed attack paths"
// Visually shows AP-001, AP-002, AP-003 with their connections
// ============================================================

MATCH (p:AttackPath)-[r]->(target)
RETURN p, r, target;


// ============================================================
// DEMO QUERY 5 — "Which misconfigs are amplifying active threats?"
// The compounded risk query — three tools, one answer
// ============================================================

MATCH (t:ThreatAlert)-[:TARGETS]->(a:Asset)
MATCH (m:Misconfiguration)-[:AMPLIFIES_RISK_FOR]->(a)
RETURN t.detection_id AS Alert,
       t.severity AS AlertSeverity,
       a.hostname AS AffectedHost,
       m.finding_id AS Misconfig,
       m.policy AS MisconfigDetail,
       m.severity AS MisconfigSeverity
ORDER BY t.severity DESC;


// ============================================================
// SECTION 14: Black Duck — Application Nodes
// Each row = one application Black Duck scanned in non-prod
// ============================================================

UNWIND [
  {name: 'infa/channel',     version: '3.4.0', scan_date: '2023-10-10', environment: 'non-prod', team_owner: 'iics-platform', language: 'Java'},
  {name: 'infa/cdi-saas',    version: '4.1.2', scan_date: '2023-10-10', environment: 'non-prod', team_owner: 'cdi-platform',  language: 'Java'},
  {name: 'infa/dtt-service', version: '3.1.0', scan_date: '2023-10-10', environment: 'non-prod', team_owner: 'cdi-platform',  language: 'Java'},
  {name: 'infa/api-gw',      version: '2.1.0', scan_date: '2023-10-11', environment: 'non-prod', team_owner: 'platform-eng',  language: 'C'},
  {name: 'infa/webapp',      version: '5.2.1', scan_date: '2023-10-12', environment: 'non-prod', team_owner: 'azure-web',     language: 'C#'}
] AS row
MERGE (a:Application {name: row.name})
SET a.version = row.version,
    a.scan_date = row.scan_date,
    a.environment = row.environment,
    a.team_owner = row.team_owner,
    a.language = row.language,
    a.source = 'BlackDuck';


// ============================================================
// SECTION 15: Black Duck — Component Nodes
// Each row = one third-party library found inside an application
// ============================================================

UNWIND [
  {id: 'log4j-core:2.14.1',         name: 'log4j-core',        version: '2.14.1',       fix_version: '2.17.1',        license: 'Apache-2.0', language: 'Java'},
  {id: 'log4j-api:2.14.1',          name: 'log4j-api',         version: '2.14.1',       fix_version: '2.17.1',        license: 'Apache-2.0', language: 'Java'},
  {id: 'netty-codec-http:4.1.77',   name: 'netty-codec-http',  version: '4.1.77',       fix_version: '4.1.100',       license: 'Apache-2.0', language: 'Java'},
  {id: 'commons-text:1.9',          name: 'commons-text',      version: '1.9',          fix_version: '1.10.0',        license: 'Apache-2.0', language: 'Java'},
  {id: 'curl:7.88.1',               name: 'curl',              version: '7.88.1',       fix_version: '8.4.0',         license: 'curl',       language: 'C'},
  {id: 'mshtml:11.0.19041',         name: 'mshtml',            version: '11.0.19041',   fix_version: '11.0.19041.3570', license: 'Proprietary', language: 'C#'}
] AS row
MERGE (c:Component {id: row.id})
SET c.name = row.name,
    c.version = row.version,
    c.fix_version = row.fix_version,
    c.license = row.license,
    c.language = row.language,
    c.source = 'BlackDuck';


// ============================================================
// SECTION 16: Black Duck — CONTAINS_COMPONENT relationships
// Application → Component (which app uses which library)
// ============================================================

// infa/channel uses log4j-core, log4j-api, netty-codec-http
MATCH (a:Application {name: 'infa/channel'}),     (c:Component {id: 'log4j-core:2.14.1'})       MERGE (a)-[:CONTAINS_COMPONENT]->(c);
MATCH (a:Application {name: 'infa/channel'}),     (c:Component {id: 'log4j-api:2.14.1'})        MERGE (a)-[:CONTAINS_COMPONENT]->(c);
MATCH (a:Application {name: 'infa/channel'}),     (c:Component {id: 'netty-codec-http:4.1.77'}) MERGE (a)-[:CONTAINS_COMPONENT]->(c);

// infa/cdi-saas uses log4j-core and commons-text
MATCH (a:Application {name: 'infa/cdi-saas'}),    (c:Component {id: 'log4j-core:2.14.1'})       MERGE (a)-[:CONTAINS_COMPONENT]->(c);
MATCH (a:Application {name: 'infa/cdi-saas'}),    (c:Component {id: 'commons-text:1.9'})        MERGE (a)-[:CONTAINS_COMPONENT]->(c);

// infa/dtt-service uses log4j-core
MATCH (a:Application {name: 'infa/dtt-service'}), (c:Component {id: 'log4j-core:2.14.1'})       MERGE (a)-[:CONTAINS_COMPONENT]->(c);

// infa/api-gw uses curl
MATCH (a:Application {name: 'infa/api-gw'}),      (c:Component {id: 'curl:7.88.1'})             MERGE (a)-[:CONTAINS_COMPONENT]->(c);

// infa/webapp uses mshtml
MATCH (a:Application {name: 'infa/webapp'}),      (c:Component {id: 'mshtml:11.0.19041'})       MERGE (a)-[:CONTAINS_COMPONENT]->(c);


// ============================================================
// SECTION 17: Black Duck — Component HAS_CVE relationships
// Component → CVE bridge node (joins Black Duck to all other tools)
// ============================================================

MATCH (c:Component {id: 'log4j-core:2.14.1'}),       (cve:CVE {cve_id: 'CVE-2021-44228'}) MERGE (c)-[:HAS_CVE]->(cve);
MATCH (c:Component {id: 'log4j-api:2.14.1'}),        (cve:CVE {cve_id: 'CVE-2021-44228'}) MERGE (c)-[:HAS_CVE]->(cve);
MATCH (c:Component {id: 'netty-codec-http:4.1.77'}), (cve:CVE {cve_id: 'CVE-2023-44487'}) MERGE (c)-[:HAS_CVE]->(cve);
MATCH (c:Component {id: 'commons-text:1.9'}),        (cve:CVE {cve_id: 'CVE-2022-42889'}) MERGE (c)-[:HAS_CVE]->(cve);
MATCH (c:Component {id: 'curl:7.88.1'}),             (cve:CVE {cve_id: 'CVE-2023-38545'}) MERGE (c)-[:HAS_CVE]->(cve);
MATCH (c:Component {id: 'mshtml:11.0.19041'}),       (cve:CVE {cve_id: 'CVE-2023-36884'}) MERGE (c)-[:HAS_CVE]->(cve);


// ============================================================
// SECTION 18: Black Duck — DEPLOYED_AS relationships
// Application (non-prod) → Container (production)
// This is the image name mapping join — the critical correlation
// ============================================================

MATCH (a:Application {name: 'infa/channel'}),     (c:Container {container_id: 'iics-channel-8f3d2'}) MERGE (a)-[:DEPLOYED_AS]->(c);
MATCH (a:Application {name: 'infa/channel'}),     (c:Container {container_id: 'cdi-saas-a1b2c'})     MERGE (a)-[:DEPLOYED_AS]->(c);
MATCH (a:Application {name: 'infa/cdi-saas'}),    (c:Container {container_id: 'cdi-saas-a1b2c'})     MERGE (a)-[:DEPLOYED_AS]->(c);
MATCH (a:Application {name: 'infa/dtt-service'}), (c:Container {container_id: 'cdi-dtt-m1n2p'})      MERGE (a)-[:DEPLOYED_AS]->(c);
MATCH (a:Application {name: 'infa/api-gw'}),      (c:Container {container_id: 'aws-api-gw-f7g8h'})   MERGE (a)-[:DEPLOYED_AS]->(c);
MATCH (a:Application {name: 'infa/webapp'}),      (c:Container {container_id: 'az-webapp-j9k0l'})    MERGE (a)-[:DEPLOYED_AS]->(c);


// ============================================================
// UPDATED VERIFY: Run after all sections to check final counts
// ============================================================

MATCH (n) RETURN labels(n)[0] AS NodeType, count(n) AS Count ORDER BY Count DESC;


// ============================================================
// DEMO QUERY 6 — "Show Black Duck shift-left: library → CVE → production container → alert"
// This is the money shot — dev warning → production exploit in one visual path
// ============================================================

MATCH (app:Application)-[:CONTAINS_COMPONENT]->(comp:Component)-[:HAS_CVE]->(cve:CVE)
MATCH (app)-[:DEPLOYED_AS]->(con:Container)
OPTIONAL MATCH (t:ThreatAlert)-[:EXPLOITS_CVE]->(cve)
OPTIONAL MATCH (t)-[:TARGETS]->(con)
RETURN app, comp, cve, con, t;


// ============================================================
// DEMO QUERY 7 — "Which dev-flagged CVEs are in production containers but NOT yet detected by CrowdStrike?"
// Pre-emptive warnings — the next likely targets
// ============================================================

MATCH (app:Application)-[:CONTAINS_COMPONENT]->(comp:Component)-[:HAS_CVE]->(cve:CVE)
MATCH (app)-[:DEPLOYED_AS]->(con:Container)
WHERE NOT EXISTS {
  MATCH (t:ThreatAlert)-[:EXPLOITS_CVE]->(cve)
  MATCH (t)-[:TARGETS]->(con)
}
RETURN app.name AS Application,
       comp.name AS Library,
       comp.version AS VulnerableVersion,
       comp.fix_version AS FixAvailable,
       cve.cve_id AS CVE,
       cve.cvss_base AS CVSS,
       con.container_id AS ProductionContainer,
       con.cluster AS Cluster,
       'No CrowdStrike alert yet — pre-emptive warning' AS Status
ORDER BY cve.cvss_base DESC;
