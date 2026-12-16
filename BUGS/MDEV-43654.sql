create sequence s;
create table t (a int default nextval(s));
create or replace table s (b int);
set optimizer_record_context=ON;
select * from s, t;
drop table s, t;
