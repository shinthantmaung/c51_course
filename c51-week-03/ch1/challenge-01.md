# Topology

![crunchnotes_vpc](../../images/crunchnotes_vpc.png)

## VPC and Subnets

| Tier | CIDR | Internet route? | Purpose |
|---|---|---|---|
| Public | `10.0.1.0/24` | Yes — inbound `443` to ALB | Edge entry, NAT egress, bastion |
| Private | `10.0.2.0/24` | No direct internet route; outbound patching via NAT Gateway only | Application compute |
| Isolated | `10.0.3.0/24` | **None** — no internet route attached | Database + storage |

All three subnets live inside **VPC `10.0.0.0/16`**.

---

## Components by Tier

### Public tier — `10.0.1.0/24`

- **ALB** — Application Load Balancer; the only internet-facing entry point.
- **NAT Gateway** — outbound-only egress for patching.
- **Bastion** — administrative jump host from fixed admin IP

### Private tier — `10.0.2.0/24`

- **web-app-1** — application server.
- **web-app-2** — application server.
- **thumbnail-fn** — function/compute workload.

### Isolated tier — `10.0.3.0/24`

- **app-db-primary** — primary database.
- **app-db-replica** — read replica (present in subnet, no explicit flow arrow drawn).
- **storage endpoint** — object storage endpoint (reached from `thumbnail-fn`).

---

## Route Tables

### Public tier (`10.0.1.0/24`) — has internet route

| Destination | Target |
|---|---|
| `10.0.0.0/16` | local |
| `0.0.0.0/0` | Internet Gateway |

- ALB is exposed on **443 only**.
- Outbound patching from the public tier (and from the private tier via NAT) is **NAT-only**, restricted to patching use.
- for external admin IP to directly access bastion, bastion needs to have public IP so IGW can translate and relay. 
- all internet traffic inbound or outbound(except private endpoints) have to go through IGW. 

### Private tier (`10.0.2.0/24`) — no direct internet route

| Destination | Target |
|---|---|
| `10.0.0.0/16` | local |
| `0.0.0.0/0` | NAT Gateway (outbound patching only; no inbound from internet) |

- No Internet Gateway route.
- `web-app-1` can reach the NAT Gateway **only** for patching (dotted line). There is no path for inbound internet traffic.

### Isolated tier (`10.0.3.0/24`) — **no internet route at all**

| Destination | Target |
|---|---|
| `10.0.0.0/16` | local |
| *(no default `0.0.0.0/0` route)* | — |

- **No Internet Gateway route.**
- **No NAT Gateway route.**
- **Why:** The isolated tier holds `app-db-primary`, `app-db-replica`, and the `storage endpoint`. By omitting any default route (and any NAT path), even a compromised or misconfigured workload in this tier cannot initiate outbound connections or be reached from the internet. All access must come from within the VPC (e.g., `thumbnail-fn` in the private tier).

---

# Security Groups

All rules reference security groups rather than CIDRs, with three documented exceptions:
the ALB's public `443` ingress, the admin's `/32`, and the two patch-repo `/32`s
(narrow egress allow-list).

### sg-alb
**Attached to:** ALB

- **Inbound:** TCP `443` from `0.0.0.0/0` — the one place the internet is allowed
- **Outbound:** TCP `8080` to `sg-app` — only to the app tier, only on the app port

### sg-app
**Attached to:** `web-app-1`, `web-app-2`

- **Inbound:** TCP `8080` from `sg-alb` — only from the load balancer's SG, not from any IP
- **Outbound:** TCP `5432` to `sg-db`
- **Outbound:** TCP `443` to `sg-storage-endpoint`
- **Outbound:** TCP `443` to `192.0.2.5/32`, `192.0.2.9/32` — narrow egress allow-list (patching)

### sg-fn
**Attached to:** `thumbnail-fn`

- **Inbound:** TCP `8080` from `sg-app` — only from the app tier's SG
- **Outbound:** TCP `5432` to `sg-db` — database access
- **Outbound:** TCP `443` to `sg-storage-endpoint` — storage access
- **Outbound:** TCP `443` to `192.0.2.5/32`, `192.0.2.9/32` — narrow egress allow-list (patching)

### sg-db
**Attached to:** `app-db-primary`, `app-db-replica`

- **Inbound:** TCP `5432` from `sg-app`  — app tier (web-app-1, web-app-2)
- **Inbound:** TCP `5432` from `sg-fn`   — thumbnail-fn
- **Inbound:** TCP `5432` from `sg-db`   — replica → primary replication
- **Outbound:** TCP `5432` to `sg-db`    — replica-initiated replication

### sg-bastion
**Attached to:** Bastion

- **Inbound:** TCP `22` from `192.0.2.44/32` — the admin's actual `/32`, not a `/24`
- **Outbound:** TCP `22` to `sg-app` — only to hop into app instances for maintenance

---

# Private-Connectivity Decisions

| Asset | NAT route? | Private/gateway endpoint? | Why |
|---|---|---|---|
| **ALB** | No | No | Internet-facing via IGW; only talks to `sg-app` internally |
| **NAT Gateway** | No (it *is* the NAT) | No | Sits in public tier, uses IGW EIP directly |
| **Bastion** | No | No (admin access via public IP + admin `/32`) | Inbound from admin IP via IGW; hops internally to `sg-app` |
| **web-app-1** | Yes | No | Patching to `/32`s; no AWS service calls |
| **web-app-2** | Yes | No | Same as web-app-1 |
| **thumbnail-fn** | Yes | Gateway endpoint (S3) **or** storage endpoint | Patching via NAT; storage access stays off-internet |
| **app-db-primary** | No | No | Isolated tier has no default route; accepts only internal 5432 |
| **app-db-replica** | No | No | Same; replication is internal `sg-db → sg-db` |
| **storage endpoint** | No | It *is* the endpoint | Gateway/interface endpoint; reached via `sg-fn` on 443 |

---

# Egress Allow-List

### Public tier
| Source | Destination | Port | Justification |
|---|---|---|---|
| `sg-alb` | `sg-app` | 8080 | Forward requests to the app tier only |
| `sg-bastion` | `sg-app` | 22 | Admin jump to app instances |
| NAT Gateway | `0.0.0.0/0` via IGW | — | Its whole purpose: SNAT private-tier egress |

### Private tier
| Source | Destination | Port | Justification |
|---|---|---|---|
| `sg-app` | `sg-db` | 5432 | Application database access |
| `sg-app` | `sg-storage-endpoint` | 443 | Object storage, off-internet |
| `sg-app` | `192.0.2.5/32`, `192.0.2.9/32` | 443 | Patching — the only internet destinations |
| `sg-fn` | `sg-db` | 5432 | Thumbnail metadata/DB access |
| `sg-fn` | `sg-storage-endpoint` | 443 | Write thumbnails to storage |
| `sg-fn` | `192.0.2.5/32`, `192.0.2.9/32` | 443 | Patching — same narrow allow-list |

### Isolated tier
| Source | Destination | Port | Justification |
|---|---|---|---|
| `sg-db` | `sg-db` | 5432 | Replica-initiated replication only |
| `sg-storage-endpoint` | *(none)* | — | Storage endpoint initiates nothing |

**Internet destinations across the whole VPC: exactly two `/32`s (`192.0.2.5`, `192.0.2.9`) on 443, reachable only via NAT from the private tier. Everything else is SG-to-SG internal.**

---


