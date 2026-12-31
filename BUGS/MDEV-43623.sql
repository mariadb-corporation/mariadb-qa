# mysqld options required for replay:  --plugin-load-add=ha_archive
CREATE GLOBAL TEMPORARY TABLE g (a INT) ENGINE=ARCHIVE ON COMMIT PRESERVE ROWS;
SELECT * FROM g;
