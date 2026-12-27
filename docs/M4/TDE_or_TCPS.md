# SR09 decision: TDE or TCPS

Status: **DECISION PENDING**. Nothing is configured or tested.

| Option | What it protects | What it does not protect | Work needed |
|--------|------------------|--------------------------|-------------|
| TDE (tablespace or column) | Data files on disk and backups | Data in memory, data seen by allowed users | Keystore, encryption on a tablespace, check the edition supports it |
| TCPS | Traffic between Spring Boot and Oracle | Data at rest, misuse by an allowed account | Certificates, wallet, listener and client settings |

Decide one before M4 testing, and write the chosen option and its limits in the final report.
