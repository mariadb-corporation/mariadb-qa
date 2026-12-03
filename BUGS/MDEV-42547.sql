# mysqld options required for replay: --max_allowed_packet=1073741824
SET @j= CONCAT(_latin1'"', REPEAT(_latin1'a',536870912), _latin1'"');
SET @v= JSON_UNQUOTE(@j);
#CLI: ERROR 1037 (HY001): Out of memory; restart server and try again (needed -2147483648 bytes); expected no error (optimized build; a debug build asserts)
#ERR: - (no error)
