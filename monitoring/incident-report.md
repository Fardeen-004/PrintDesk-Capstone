# PrintDesk incident exercise, 31 Dec 2026

**Type:** Planned outage (Nginx stopped on printdesk-vm)

| Time (VM clock) | Event |
|---|---|
| 12:01:38 | Nginx stopped |
| 12:02:39 | PrintDeskUnavailable first seen pending |
| 12:03:39 | Alert first seen firing |
| 12:03:46 | FIRING notification received |
| 12:04:39 | Nginx started; health check returned 200 OK |
| 12:05:46 | RESOLVED notification received |

- **Detection time:** 2 min 8 s (stop to notification)
- **Mitigation:** Nginx started 53 s after the notification
- **Outage duration:** about 3 min 1 s
- **Recovery confirmation:** 1 min 7 s after restart
- **Diagnosis:** the probe alert showed the site was unavailable;
  the Nginx journal showed the service stopped at 12:01:38.
- **Limitation:** probes run on the same VM, so they cannot
  detect internet-wide or whole-VM outages.
