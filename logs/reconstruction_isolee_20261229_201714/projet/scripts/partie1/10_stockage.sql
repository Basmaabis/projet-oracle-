@@00_garde_app.sql
SET LINESIZE 200 PAGESIZE 100
SELECT segment_name,segment_type,bytes,ROUND(bytes/1024/1024,3) mb FROM user_segments
 WHERE segment_type IN ('TABLE','INDEX') ORDER BY segment_type,segment_name;
