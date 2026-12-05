# MaxScale required: readwritesplit with a primary and a replica; run the client with --comments; a SELECT with NEXTVAL() in a version-specific executable comment goes to the replica
CREATE SEQUENCE s1;
SELECT /*!50000 NEXTVAL(s1) */;
SELECT NEXTVAL(s1);
#CLI: 1, then 1; expected 1, then 2
#ERR: - (no error)
