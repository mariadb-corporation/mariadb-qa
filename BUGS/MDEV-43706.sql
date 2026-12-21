# Requires mariadbd started with --max-connections=2000 under a hard limit of 1024 open files, as in MTR or with prlimit --nofile=1024:1024; ref bug report for MTR testcase
SELECT @@open_files_limit, @@max_connections, @@table_open_cache, @@table_open_cache_instances;
#CLI: 1024 2000 2000 8; expected max_connections and table_open_cache lowered to fit in the 1024 open files (CS 10.4.12: 594 and 200)
#ERR: [Warning] Could not increase number of max_open_files to more than 1024 (request: 34079)
