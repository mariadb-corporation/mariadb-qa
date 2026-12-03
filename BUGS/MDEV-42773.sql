# First load the time zone: mariadb-tzinfo-to-sql /usr/share/zoneinfo/Europe/Berlin Europe/Berlin | mariadb mysql
SELECT CONVERT_TZ('2040-07-01 12:00:00', '+00:00', 'Europe/Berlin');
#CLI: 2040-07-01 13:00:00; expected 2040-07-01 14:00:00
#ERR: - (no error)
