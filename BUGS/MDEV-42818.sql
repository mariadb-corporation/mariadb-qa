SET @s= REPEAT('a,', 100000);
SET @t= UNIX_TIMESTAMP(NOW(6));
SELECT LENGTH(REPLACE(@s, ',', ';')) INTO @n1;
SET @same= UNIX_TIMESTAMP(NOW(6)) - @t;
SET @t= UNIX_TIMESTAMP(NOW(6));
SELECT LENGTH(REPLACE(@s, ',', '')) INTO @n2;
SET @empty= UNIX_TIMESTAMP(NOW(6)) - @t;
SELECT ROUND(@empty / GREATEST(@same, 0.001)) AS r;
#CLI: r 2908; expected 20 or less (MySQL 8.0.42 gives 1)
#ERR: - (no error)
