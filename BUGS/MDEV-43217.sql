# A second connection as the long user is required; ref bug report for MTR testcase
INSTALL SONAME 'server_audit';
SET GLOBAL server_audit_file_path= 'server_audit.log';
SET GLOBAL server_audit_events= 'CONNECT,QUERY';
SET GLOBAL server_audit_logging= ON;
SET NAMES utf8mb4;
CREATE USER '€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€€'@localhost;
#CLI: - (no client output); in server_audit.log, the CONNECT line of the user has 132 bytes of the name and a stray byte, the QUERY line 128 bytes; expected the whole name, 150 bytes, in each line
#ERR: - (no error)
