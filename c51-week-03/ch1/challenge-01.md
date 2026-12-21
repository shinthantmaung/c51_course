# Topology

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

