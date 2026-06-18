# Security Knowledge Graph + GraphRAG — Future Improvement Roadmap

## Horizon 1 — Complete the Foundation (Months 1-3 post-build)

| Improvement | What It Does | Why It Matters | Data Source Needed |
|---|---|---|---|
| Identity Layer | Adds users, roles, access paths to the graph | Modern attacks are identity-mediated — lateral movement is invisible without it | Okta / Entra ID |
| CI/CD Provenance | Maps code repo → pipeline → container → production service | Supply chain attacks (SolarWinds, XZ Utils) are undetectable without this lane | GitHub / GitLab / Jenkins |
| Network Flow | Shows what is *actually* talking to what, not just what *could* | Attack path scoring is based on assumed reachability today; this makes it real | VPC flow logs / equivalent |
| WIZ Integration | Adds WIZ cloud posture data as a second CSPM source | Multi-cloud coverage, complements Prisma CSPM — richer asset graph | WIZ API / MCP |

---

## Horizon 2 — Move from Reactive to Predictive (Months 4-12)

| Improvement | What It Does | Why It Matters | Builds On |
|---|---|---|---|
| Automated Detection Engineering | System proposes detection rules from generated hunts, flags for one-click deployment | Closes the loop from "generated hunt query" to "proposed detection rule" — human approves, not translates | UC5 Hunt Query Generation |
| Predictive Exposure Scoring | Uses sector-level TTP trends to predict gaps *before* a report about you drops | Early warning rather than reactive response | UC7 Trend & Sector Analysis |
| Automated IR Playbook Generation | Generates draft containment steps, evidence collection, comms templates per attack path | Grounds IR playbooks in your own postmortems and live intel, not generic templates | UC6 Retrospective Correlation + UC2 Attack Path |
| Fine-Tuned Extraction Model | Trains a custom NER model on your validated extraction data | Significantly better accuracy on your internal corpus language vs general-purpose LLM prompting | 6-12 months of analyst QA extractions |

---

## Horizon 3 — Long-Term Vision (12-24 months)

| Improvement | What It Does | Why It Matters | What Makes It Novel |
|---|---|---|---|
| Autonomous Purple Team Simulation | Continuously simulates attacker TTPs from intel corpus against your live environment, measures detection coverage | Replaces point-in-time red team engagements with continuous automated testing | Nobody has shipped this — only possible because you have both posture graph and intel corpus in the same system |
| Federated Multi-Entity Graph | Each acquired company has its own graph; a meta-layer queries across all simultaneously | M&A exposure assessments in seconds instead of separate engagements per entity | Scales the architecture to enterprise/holding company level |
| ISAC Trusted Intel Sharing | Share grounded, cited threat intelligence with sector peers with TLP enforced automatically | Your citation + TLP architecture makes sharing safe — most orgs can't do this because they have no provenance chain | Turns your internal system into a community contribution mechanism |
| Persistent Conversational Analyst | AI analyst that maintains context across full investigations, proactively surfaces new intel, drafts post-incident reports | Moves from query-response to ongoing investigation partner | Citation chain makes it defensible in IR review — generic AI assistants can't do this |

---

## Summary — What to Prioritise

| Priority | Improvement | Timeline | Effort | Impact |
|---|---|---|---|---|
| 1 | Identity Layer (Okta/Entra) | Month 1-2 | Low | Critical — closes lateral movement blind spot |
| 2 | CI/CD Provenance | Month 2-3 | Medium | High — supply chain visibility |
| 3 | Network Flow | Month 3 | Medium | High — real vs assumed reachability |
| 4 | Automated Detection Engineering | Month 4-6 | Medium | High — closes the detection loop |
| 5 | Predictive Exposure Scoring | Month 6-9 | High | High — shifts from reactive to proactive |
| 6 | Fine-Tuned Extraction Model | Month 9-12 | High | Medium — accuracy improvement over time |
| 7 | Automated IR Playbook | Month 6-12 | High | High — direct analyst time saving |
| 8 | Autonomous Purple Team | Month 12-18 | Very High | Very High — genuinely novel capability |
| 9 | Federated Multi-Entity Graph | Month 12-24 | Very High | High — M&A / enterprise scale |
| 10 | ISAC Trusted Sharing | Month 18-24 | Medium | Strategic — community differentiation |
