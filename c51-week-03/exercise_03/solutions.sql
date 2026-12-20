SELECT COUNT(*) AS n FROM flow_with_tiers WHERE action = 'ACCEPT' AND src_tier = 'internet' AND dst_tier = 'isolated'; -- must print 5

SELECT * FROM flow_with_tiers WHERE action = 'ACCEPT' AND src_tier = 'internet' AND dst_tier = 'isolated'; -- must print 5; internet to isolated traffic — really bad. 

SELECT * FROM flow_with_tiers WHERE action = 'ACCEPT' AND src_tier = 'internet' AND dst_tier = 'private' ORDER BY flow_id; -- must print 1; internet to private traffic

SELECT * FROM flow_with_tiers WHERE src_tier = 'isolated' AND dst_tier = 'internet' ORDER BY flow_id; -- must print 6; isolated to internet traffic — all to the same host by DNS

SELECT * FROM flow_with_tiers WHERE dst_ip = '10.0.1.30' AND dst_port = '22' ORDER BY flow_id; -- must print 2; inbound traffic into bastion host, one is admin and the other is unknown host

SELECT
    f.dst_ip,
    f.dst_port,
    f.protocol,
    SUM(f.bytes)   AS total_bytes,
    COUNT(*)       AS flow_count,
    CASE WHEN a.dest_id IS NOT NULL THEN 'yes' ELSE 'no' END AS sanctioned
FROM flow_with_tiers f
LEFT JOIN approved_egress_destinations a
       ON a.dest_ip   = f.dst_ip
      AND a.dest_port = f.dst_port
      AND a.protocol  = f.protocol
WHERE f.action   = 'ACCEPT'
  AND f.src_tier <> 'internet'
  AND f.dst_tier  = 'internet'
GROUP BY f.dst_ip, f.dst_port, f.protocol, a.dest_id
ORDER BY total_bytes DESC; -- all outbound traffic both sanctioned and approved, you will see that “big transfer ≠ exfiltration”
