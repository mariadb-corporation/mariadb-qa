# Connector/C required: the application reads an option file with [client] disable-local-infile=1, through MYSQL_READ_DEFAULT_FILE and MYSQL_READ_DEFAULT_GROUP "client"
SELECT 1;
#CLI: the application crashes with SIGSEGV in mysql_optionsv() during mysql_real_connect(), before it connects; expected a connection with local infile off, as with local-infile=0
#ERR: - (no error)
