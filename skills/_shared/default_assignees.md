# Shared reference: default assignees

Default assignee per subsystem for MDEV and MENT bug reports, and for the ColumnStore (MCOL), MaxScale (MXS) and connector (CONC, CONJ, CONPY) projects, used by the `jira-ticket` skill to suggest an assignee in the approval overview. Map the bug's primary component/subsystem to the name and surface it for signoff. Display names are in the table; their Jira usernames are pre-resolved below. Set with `--assignee <username>`. Resolve any new name via `/rest/api/2/user/search?username=<prefix>` (the param is `username`, NOT `query`).

User names, which `~/jira` maps to Jira account IDs through `~/.config/mariadb-qa/jira_users.tsv`: Sanja/Oleksandr Byelkin=`sanja`, Aleksey Midenkov=`midenok`, Monty Widenius=`monty`, Rucha Deodhar=`rucha174`, Sergei Golubchik=`serg`, Vladislav Vaintroub=`wlad`, Brandon Nesterenko=`bnestere`, Raghunandan Bhat=`raghunandan.bhat`, Thiru Balathandayuthapani=`thiru`, Seppo Jaakola=`seppo`, Georg Richter=`georg`, Sergei Petrunia=`psergei`, Daniel Black=`danblack`, Alexey Botchkov=`holyfoot`, Alexander Barkov=`bar`, Dmitry Shulga=`shulga`, Kristian Nielsen=`knielsen`, Yuchen Pei=`ycp`, Roman Nozdrin=`drrtuy`, Georgi Kodinov, known as Joro=`gkodinov` (the `joro` account is someone else), Kouhei Sutou=`kou`, Stanislav Usov=`stasusov`, Alan Mologorsky=`alan.mologorsky`, Sergey Zefirov=`sergey.zefirov`, Vasily Kozhukhovskiy=`vasily.kozhukhovskiy`, Aleksei Antipovskii=`alexey.antipovsky`, Johan Wikman=`johan.wikman`, Markus Mäkelä=`markus makela` (with a space), Diego Dupin=`diego dupin` (with a space), Jan Lindström=`janlindstrom`, Srikanth Bondalapati=`bsrikanth`, Oleg Smirnov=`oleg.smirnov`, Andrei Elkin=`Elkin`, Marko Mäkelä=`marko`, Nikita Malyavin=`nikitamalyavin`.

Managers, for the closing line of a `bug-fix-post` fix comment: Brandon Nesterenko=`bnestere`, Thiru Balathandayuthapani=`thiru`, Sanja/Oleksandr Byelkin=`sanja`.

Never assign: Leonid Fedorov (`leonid.fedorov`) no longer works on ColumnStore. Do not assign him any ticket, in any project, also when he wrote the code at fault.

| Subsystem | Default assignee |
|---|---|
| Aggregate stored functions | Sanja Byelkin |
| Application periods | Aleksey Midenkov |
| Aria storage engine | Monty Widenius |
| Audit plugin | Rucha Deodhar |
| Authentication & Privilege | Sergei Golubchik |
| AWS key management | Vladislav Vaintroub |
| Backup locks | Monty Widenius |
| Binary logging (generic and XA) | Brandon Nesterenko |
| Character sets, collations | Raghunandan Bhat |
| Client programs | Sanja Byelkin |
| ColumnStore (MCOL) | Stanislav Usov |
| Compressed columns | Sanja Byelkin |
| Connect storage engine | Sanja Byelkin |
| Connector/C (CONC) | Georg Richter |
| Connector/J (CONJ) | Diego Dupin |
| Connector/Python (CONPY) | Georg Richter |
| Data types | Raghunandan Bhat |
| Diagnostics area | Rucha Deodhar |
| DDL (generic) | Sanja Byelkin |
| DML (generic) | Sanja Byelkin |
| Documentation | Do NOT create in MDEV -> Atlassian JIRA DOCS project |
| DuckDB | Roman Nozdrin |
| Dynamic columns | Sanja Byelkin |
| Encryption in Aria | Monty Widenius |
| Encryption in binlog | Brandon Nesterenko |
| Encryption in InnoDB | Thiru Balathandayuthapani |
| Events | Sanja Byelkin |
| Feedback plugin | (none) |
| Full-text search in InnoDB | Thiru Balathandayuthapani |
| Full-text search non-InnoDB | Sanja Byelkin |
| Galera | Seppo Jaakola / Jan Lindström |
| GIS | Rucha Deodhar / Sanja Byelkin |
| Handler (generic) | Sanja Byelkin |
| Innochecksum | Thiru Balathandayuthapani |
| InnoDB storage engine | Thiru Balathandayuthapani |
| Invisible columns | Aleksey Midenkov |
| JSON functions | Rucha Deodhar |
| Libmariadb | Georg Richter |
| Locking (generic) | Aleksey Midenkov |
| MariaBackup | Thiru Balathandayuthapani |
| MaxScale query classifier (MXS: `qc_sqlite`, QueryClassifier) | Johan Wikman |
| MaxScale readwritesplit, transaction replay (MXS) | Markus Mäkelä |
| Memroot | Raghunandan Bhat |
| MyISAM storage engine | Sanja Byelkin |
| Optimizer (generic) | Sergei Petrunia |
| Optimizer CTE | Sergei Petrunia |
| Packaging bintar | Sergei Golubchik |
| Packaging DEB | Daniel Black |
| Packaging RPM | Sergei Golubchik |
| Packaging Windows | Vladislav Vaintroub |
| PAM plugin | Sergei Golubchik |
| Parser | Raghunandan Bhat |
| Partitioning (generic) | Yuchen Pei |
| Performance schema | Sergei Golubchik |
| PL/SQL | Alexander Barkov |
| Plugins (generic / not listed) | Sanja Byelkin |
| Plugin - Hashicorp Key Management | Rucha Deodhar |
| Prepared statements | Dmitry Shulga |
| Protocol (generic) | Vladislav Vaintroub |
| Query cache | Sanja Byelkin |
| Replication | Brandon Nesterenko |
| Replication - new binary log | Kristian Nielsen |
| RocksDB storage engine | Sergei Petrunia |
| Sequences | Sanja Byelkin |
| Smart_engine | Sergei Golubchik |
| Spider storage engine | Yuchen Pei |
| SSL | Sergei Golubchik |
| Storage engines (generic / not listed) | Sanja Byelkin |
| Storage Engine - S3 | Monty Widenius |
| Stored functions/procedures (generic) | Dmitry Shulga |
| System-versioned tables | Aleksey Midenkov |
| Systemd | (none) |
| Temporary tables (generic) | Sanja Byelkin |
| Thread pool | Vladislav Vaintroub |
| Time zones, temporal types | Raghunandan Bhat |
| Triggers (generic) | Dmitry Shulga |
| Unique blob indexes | Aleksey Midenkov |
| Vector search | Sergei Golubchik |
| Videx | Sergei Golubchik |
| Views | Sanja Byelkin |
| Virtual columns | Aleksey Midenkov |
| Window functions | Sergei Petrunia |
| WSREP | Seppo Jaakola |

Replication / binlog: generic replication AND binary logging (incl. binlog group-commit, the checkpoint machinery `do_checkpoint_request`/`ha_commit_checkpoint_request`, `RESET MASTER`, XA) default to Brandon Nesterenko (`bnestere`). The `Replication - new binary log` -> Kristian Nielsen (`knielsen`) row is ONLY the 13.0+ new binary-log implementation rewrite (fsp_binlog / archive log); a group-commit / checkpoint / RESET MASTER bug (e.g. MDEV-40038) is `bnestere`'s, not `knielsen`'s.

DuckDB: Roman Nozdrin (`drrtuy`) is the assignee for DuckDB issues. A bug that loses or corrupts DuckDB data goes to him even when the code at fault sits in another subsystem, as with a `mariadb-backup` gap.

ColumnStore: Stanislav Usov (`stasusov`) is the assignee for ColumnStore (MCOL) issues, also when Leonid Fedorov (`leonid.fedorov`) wrote the code at fault. Leonid no longer works on ColumnStore, and gets no tickets.

Galera: Seppo Jaakola (`seppo`) and Jan Lindström (`janlindstrom`) both take Galera bugs, and pass them on inside the Galera team as needed. Julius Goryavsky (`sysprg`) is not active.

Community: Daniel Black (`danblack`) and Georgi Kodinov (`gkodinov`), the Community Contributions Officer, often work with the community. When an outside contributor does or helps with the work, such as Kouhei Sutou (`kou`) for upstream Mroonga, or the author of a community pull request, one of them is a good assignee or contact.

Assignable: an active account is not always one that Jira can assign. Before you show a name, check `/rest/api/2/user/assignable/search?project=MDEV&query=<display name>` (the ticket's own project for MENT, MCOL, MXS and the connectors). The search matches the start of a display name and lists only active accounts that Jira can assign; when the exact display name is not listed, Jira refuses that assignee. Vicentiu Ciorbaru (`cvicentiu`) is active but cannot be assigned MDEV issues: for a bug in his code, such as the filesort cost code, use the owner of the area.

When a bug spans multiple subsystems, assign by the subsystem owning the ROOT cause (the feature fundamentally involved), NOT the surface symptom. A virtual-column read-set bug that asserts during the optimizer's filesort/range path is still a Virtual columns bug -> Aleksey Midenkov (`midenok`), even though it surfaces via the Optimizer (e.g. MDEV-40024). A sibling's assignee is only a hint, and only when it is TRULY the same bug - do not over-correct the map from a loosely-related sibling. Resolve display name -> Jira username via `/rest/api/2/user/search?username=<prefix>` (the param is `username`, NOT `query`). Surface it in the approval overview as `Assignee: Display Name / username`; on the user's approval, file WITH `--assignee <username>` so the filed ticket matches the signoff. The signoff includes the assignee - do NOT file unassigned when an assignee was shown and approved.
