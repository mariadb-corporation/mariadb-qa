# mysqld options required for replay: --max_allowed_packet=67108864
SET @l= LENGTH(JSON_QUOTE(REPEAT('a',44739243)));
SELECT @l;
#CLI: NULL; expected 44739245 (optimized build; a debug build asserts)
#ERR: - (no error)

# mysqld options required for replay: --max_allowed_packet=1073741824
SET NAMES utf8mb4;
SET @j= CONCAT('"', REPEAT('a',536870912), '"');
SET @v= JSON_VALUE(@j,'$');
#CLI: ERROR 1037 (HY001): Out of memory; restart server and try again (needed -2147483648 bytes); expected no error (optimized build; a debug build asserts)
#ERR: - (no error)
