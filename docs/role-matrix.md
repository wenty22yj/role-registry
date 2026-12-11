# Role matrix

| id | name | typical holder |
|----|------|----------------|
| 0 | viewer | dashboards, read-only tokens |
| 1 | shipper | nginx log forwarders |
| 2 | rotator | rotation jobs that close files |
| 3 | auditor | compliance reviewers |
| 4 | operator | on-call humans |
| 5 | publisher | archive uploaders |
| 6 | guardian | break-glass accounts |
| 7 | admin | the registry admin key |

Bit 7 is also the slot `roleName` labels admin, but holding it does not grant
admin rights on the contract. Only the `admin` address can flip flags.
