## Naive approach querying based on byte size

```sql
 SELECT * FROM flow_with_tiers ORDER BY bytes DESC LIMIT 5;
```

**Why This is bad**:The first two rows are legitimate targets for outbound traffic.

---

## Better approach

```sql
SELECT
    f.dst_ip,
    f.dst_port,
    f.protocol,
    f.src_tier,
    f.src_name,
    SUM(f.bytes)   AS total_bytes,
    COUNT(*)       AS flow_count
FROM flow_with_tiers f
LEFT JOIN approved_egress_destinations a
       ON a.dest_ip   = f.dst_ip
      AND a.dest_port = f.dst_port
      AND a.protocol  = f.protocol
WHERE f.action   = 'ACCEPT'
  AND f.src_tier <> 'internet'
  AND f.dst_tier  = 'internet'
  AND a.dest_id IS NULL          -- <-- keeps only unsanctioned destinations
GROUP BY f.dst_ip, f.dst_port, f.protocol
ORDER BY total_bytes DESC; -- query A

SELECT captured_at, bytes, packets FROM flow_with_tiers WHERE dst_ip='203.0.113.77' AND src_tier='isolated'; -- query B
```

**Finding**: There is two forms of outbound traffic to the same unknown host according to `Query A`. `src_name=web_app2` is one time exfiltration. The more severe one is regularly timed exfiltration from `src_name=app-db-primary` according to `Query B`. It is performed on the same day every 5 minutes with roughly the same packet_count and size and the source is from a strict `isolated` tier from where there should not exist any egress traffic. 
**Fix**: Ideally, there should not be any internet route from either isolated or private tier to begin with. Security groups at every instance level need to precisely designate targets needed for outbound connection and implicitly deny everything else. For traffic exiting the VPC, use `private endpoints` if possible to minimize internet exposure. Another control worth considering about is `volume baselining` which just spots traffic whose size differs from normal flow size even if the destination is legitimate.


