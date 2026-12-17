# Requires a server restart with --skip-slave-start after the CHANGE MASTER
CHANGE MASTER TO master_host="Don't test with this config, or reloading will error", master_ssl_crl='ssl/crl\nssl/crlpath\0garbage';
SHOW SLAVE STATUS;
#CLI: Master_SSL_Crl 'ssl/crl' and Master_SSL_Crlpath 'ssl/crlpath' after the restart; expected the values as set
#ERR: - (no error)

# Requires m/s setup; restart the slave with --skip-slave-start after the CHANGE MASTER
STOP SLAVE;
CHANGE MASTER TO master_password= 'p\nq';
SHOW SLAVE STATUS;
START SLAVE;
#CLI: Master_Port 3306, not the port of the master; START SLAVE gives ERROR 1525 (HY000): Incorrect master_port value: 'q'
#ERR: [ERROR] mariadbd: Incorrect master_port value: 'q'
