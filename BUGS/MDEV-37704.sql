create temporary table t1 (b int not null);
insert t1 values (63), (4), (56), (30), (95), (11), (35), (78), (27), (70);
select distinct avg(b), (avg(b) * count(b)) from t1 group by b;
#CLI: ten rows, each with avg(b) 70.0000; expected avg(b) equal to the second column, 4.0000 to 95.0000
#ERR: - (no error)
