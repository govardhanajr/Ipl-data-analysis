SELECT 
    COLUMN_NAME, 
    DATA_TYPE 
FROM 
    INFORMATION_SCHEMA.COLUMNS 
WHERE 
    TABLE_NAME = 'ball_by_ball' 
    AND TABLE_SCHEMA = 'ipl';
    
SELECT * FROM Team WHERE Team_Name='Royal Challengers Bangalore';
SELECT Season_Id FROM Season WHERE Season_Year = 2008;

SELECT 
  SUM(bb.Runs_Scored) AS Total_Normal_Runs, 
  SUM(er.Extra_Runs) AS Total_Extra_Runs, 
  SUM(bb.Runs_Scored) + SUM(er.Extra_Runs) AS Total_Runs_Including_Extras
FROM 
  Ball_by_Ball bb
  JOIN Matches m ON bb.Match_Id = m.Match_Id
  LEFT JOIN Extra_Runs er 
    ON bb.Match_Id = er.Match_Id 
   AND bb.Over_Id = er.Over_Id 
   AND bb.Ball_Id = er.Ball_Id
   AND bb.Innings_No = er.Innings_No
WHERE 
  m.Season_Id = 1
  AND bb.Team_Batting = 2;




-- Get total runs scored by RCB in 1st IPL season (2008), including extra runs
SELECT 
  SUM(bb.Runs_Scored) AS Total_Normal_Runs, 
  SUM(er.Extra_Runs) AS Total_Extra_Runs, 
  SUM(bb.Runs_Scored) + SUM(er.Extra_Runs) AS Total_Runs_Including_Extras
FROM 
  Ball_by_Ball bb
  JOIN Matches m ON bb.Match_Id = m.Match_Id
  LEFT JOIN Extra_Runs er ON bb.Match_Id = er.Match_Id AND bb.Innings_No = er.Innings_No AND bb.Over_Id = er.Over_Id AND bb.Ball_Id = er.Ball_Id
WHERE 
  m.Season_Id = (SELECT Season_Id FROM Season WHERE Season_Year = 2008 LIMIT 1)
  AND bb.Team_Batting = (SELECT Team_Id FROM Team WHERE Team_Name LIKE 'Royal Challengers Bangalore' OR Team_Name LIKE '%RCB%' LIMIT 1);

-- 2014

use ipl;
SELECT COUNT(DISTINCT p.Player_Id) AS Num_Players_Above_25
FROM Player p
JOIN Player_Match pm ON p.Player_Id = pm.Player_Id
JOIN Matches m ON pm.Match_Id = m.Match_Id
JOIN Season s ON m.Season_Id = s.Season_Id
WHERE s.Season_Year = 2014
AND (
    (2014 - YEAR(p.DOB) -
     CASE 
         WHEN MONTH(p.DOB) > 4 OR (MONTH(p.DOB) = 4 AND DAY(p.DOB) > 1) THEN 1 
         ELSE 0 
     END
    ) > 25
);

-- 2013 
SELECT COUNT(*) AS RCB_Wins_2013
FROM Matches m
JOIN Season s ON m.Season_Id = s.Season_Id
WHERE s.Season_Year = 2013
AND m.Match_Winner = 2;

-- 5 top 10 players 
SELECT 
  p.Player_Id,
  p.Player_Name,
  (SUM(bb.Runs_Scored) * 100.0 / COUNT(*)) AS Strike_Rate
FROM Ball_by_Ball bb
JOIN Matches m ON bb.Match_Id = m.Match_Id
JOIN Season s ON m.Season_Id = s.Season_Id
JOIN Player p ON bb.Striker = p.Player_Id
WHERE s.Season_Year BETWEEN 2022 AND 2025
GROUP BY p.Player_Id, p.Player_Name
ORDER BY Strike_Rate DESC
LIMIT 10;

-- 6 

SELECT 
  p.Player_Id,
  p.Player_Name,
  SUM(bb.Runs_Scored) AS Total_Runs,
  COUNT(DISTINCT CONCAT(bb.Match_Id, '_', bb.Innings_No)) AS Innings_Played,
  ROUND(SUM(bb.Runs_Scored) * 1.0 / COUNT(DISTINCT CONCAT(bb.Match_Id, '_', bb.Innings_No)), 2) AS Average_Runs
FROM Ball_by_Ball bb
JOIN Player p ON bb.Striker = p.Player_Id
GROUP BY p.Player_Id, p.Player_Name
ORDER BY Average_Runs DESC;

-- 7 
SELECT 
  p.Player_Id, 
  p.Player_Name,
  COUNT(wt.Ball_Id) AS Total_Wickets,
  COUNT(DISTINCT pm.Match_Id) AS Matches_Played,
  ROUND(COUNT(wt.Ball_Id) * 1.0 / COUNT(DISTINCT pm.Match_Id), 2) AS Average_Wickets
FROM Wicket_Taken wt
JOIN Ball_by_Ball bb ON wt.Match_Id = bb.Match_Id AND wt.Over_Id = bb.Over_Id AND wt.Ball_Id = bb.Ball_Id
JOIN Player p ON bb.Bowler = p.Player_Id
JOIN Player_Match pm ON p.Player_Id = pm.Player_Id AND wt.Match_Id = pm.Match_Id
GROUP BY p.Player_Id, p.Player_Name
ORDER BY Average_Wickets DESC;

-- 8
WITH Player_Runs AS (
    SELECT 
        p.Player_Id,
        p.Player_Name,
        SUM(bb.Runs_Scored) AS Total_Runs,
        COUNT(DISTINCT CONCAT(bb.Match_Id, '_', bb.Innings_No)) AS Innings_Played,
        (SUM(bb.Runs_Scored)*1.0 / COUNT(DISTINCT CONCAT(bb.Match_Id, '_', bb.Innings_No))) AS Avg_Runs
    FROM Ball_by_Ball bb
    JOIN Player p ON bb.Striker = p.Player_Id
    GROUP BY p.Player_Id, p.Player_Name
),
Player_Wickets AS (
    SELECT 
        p.Player_Id,
        p.Player_Name,
        COUNT(wt.Ball_Id) AS Total_Wickets,
        COUNT(DISTINCT pm.Match_Id) AS Matches_Played,
        (COUNT(wt.Ball_Id)*1.0 / COUNT(DISTINCT pm.Match_Id)) AS Avg_Wickets
    FROM Wicket_Taken wt
    JOIN Ball_by_Ball bb ON wt.Match_Id=bb.Match_Id AND wt.Over_Id=bb.Over_Id AND wt.Ball_Id=bb.Ball_Id
    JOIN Player p ON bb.Bowler = p.Player_Id
    JOIN Player_Match pm ON p.Player_Id = pm.Player_Id AND wt.Match_Id = pm.Match_Id
    GROUP BY p.Player_Id, p.Player_Name
),
Overall_Averages AS (
    SELECT 
        (SELECT SUM(Runs_Scored)*1.0/COUNT(DISTINCT CONCAT(Match_Id, '_', Innings_No)) FROM Ball_by_Ball) AS Overall_Avg_Runs,
        (SELECT COUNT(Ball_Id)*1.0/COUNT(DISTINCT Match_Id) FROM Wicket_Taken) AS Overall_Avg_Wickets
)
SELECT 
    pr.Player_Id,
    pr.Player_Name,
    pr.Avg_Runs,
    pw.Avg_Wickets
FROM Player_Runs pr
JOIN Player_Wickets pw ON pr.Player_Id = pw.Player_Id
JOIN Overall_Averages oa
WHERE pr.Avg_Runs > oa.Overall_Avg_Runs
AND pw.Avg_Wickets > oa.Overall_Avg_Wickets
ORDER BY pr.Avg_Runs DESC, pw.Avg_Wickets DESC;

-- 9
CREATE TABLE rcb_record AS
SELECT 
    v.Venue_Name,
    SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) AS Wins,
    SUM(CASE WHEN (m.Match_Winner != 2 OR m.Match_Winner IS NULL) 
             AND (m.Team_1 = 2 OR m.Team_2 = 2) 
             AND m.Outcome_type != (SELECT Outcome_Id FROM Outcome WHERE Outcome_Type LIKE '%no result%' LIMIT 1) 
        THEN 1 ELSE 0 END) AS Losses
FROM Matches m
JOIN Venue v ON m.Venue_Id = v.Venue_Id
WHERE m.Team_1 = 2 OR m.Team_2 = 2
GROUP BY v.Venue_Name;

select * from rcb_record;

-- 10

SELECT 
    bs.Bowling_skill AS Bowling_Style,
    COUNT(wt.Ball_Id) AS Total_Wickets
FROM Wicket_Taken wt
JOIN Ball_by_Ball bb ON wt.Match_Id = bb.Match_Id AND wt.Over_Id = bb.Over_Id AND wt.Ball_Id = bb.Ball_Id
JOIN Player p ON bb.Bowler = p.Player_Id
JOIN Bowling_Style bs ON p.Bowling_skill = bs.Bowling_Id
GROUP BY bs.Bowling_skill
ORDER BY Total_Wickets DESC;

-- 11

WITH Season_Performance AS (
    SELECT 
        s.Season_Year,
        SUM(bb.Runs_Scored) AS Total_Runs,
        COUNT(wt.Ball_Id) AS Total_Wickets
    FROM Matches m
    JOIN Season s ON m.Season_Id = s.Season_Id
    JOIN Ball_by_Ball bb ON m.Match_Id = bb.Match_Id
    LEFT JOIN Wicket_Taken wt ON m.Match_Id = wt.Match_Id 
                              AND bb.Over_Id = wt.Over_Id 
                              AND bb.Ball_Id = wt.Ball_Id
    WHERE bb.Team_Batting = 2 -- Replace 2 with desired Team_Id, here RCB
    GROUP BY s.Season_Year
), Season_Comparison AS (
    SELECT
        sp.Season_Year,
        sp.Total_Runs,
        sp.Total_Wickets,
        LAG(sp.Total_Runs) OVER (ORDER BY sp.Season_Year) AS Prev_Year_Runs,
        LAG(sp.Total_Wickets) OVER (ORDER BY sp.Season_Year) AS Prev_Year_Wickets
    FROM Season_Performance sp
)
SELECT 
    Season_Year,
    Total_Runs,
    Prev_Year_Runs,
    CASE
        WHEN Prev_Year_Runs IS NULL THEN 'No previous year data'
        WHEN Total_Runs > Prev_Year_Runs THEN 'Better'
        WHEN Total_Runs = Prev_Year_Runs THEN 'Same'
        ELSE 'Worse'
    END AS Runs_Performance_Status,
    Total_Wickets,
    Prev_Year_Wickets,
    CASE
        WHEN Prev_Year_Wickets IS NULL THEN 'No previous year data'
        WHEN Total_Wickets > Prev_Year_Wickets THEN 'Better'
        WHEN Total_Wickets = Prev_Year_Wickets THEN 'Same'
        ELSE 'Worse'
    END AS Wickets_Performance_Status
FROM Season_Comparison
ORDER BY Season_Year;
-- 12
SELECT 
  s.Season_Year,
  SUM(bb.Runs_Scored) * 1.0 / NULLIF(COUNT(wt.Player_Out), 0) AS Avg_Runs_Per_Wicket
FROM Ball_by_Ball bb
JOIN Matches m ON bb.Match_Id = m.Match_Id
JOIN Season s ON m.Season_Id = s.Season_Id
LEFT JOIN Wicket_Taken wt ON bb.Match_Id = wt.Match_Id AND bb.Over_Id = wt.Over_Id AND bb.Ball_Id = wt.Ball_Id
WHERE bb.Team_Batting = 2
GROUP BY s.Season_Year
ORDER BY s.Season_Year;

-- 13

SELECT 
  v.Venue_Name,
  SUM(CASE WHEN m.Match_Winner = 2 THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS Win_Ratio
FROM Matches m
JOIN Venue v ON m.Venue_Id = v.Venue_Id
WHERE m.Team_1 = 2 OR m.Team_2 = 2
GROUP BY v.Venue_Name
ORDER BY Win_Ratio DESC;


-- 14

SELECT 
  s.Season_Year,
  (SUM(bb.Runs_Scored) * 1.0 / COUNT(*)) * 100 AS Team_Strike_Rate
FROM Ball_by_Ball bb
JOIN Matches m ON bb.Match_Id = m.Match_Id
JOIN Season s ON m.Season_Id = s.Season_Id
WHERE bb.Team_Batting = 2
GROUP BY s.Season_Year
ORDER BY s.Season_Year;


-- 14

SELECT 
  s.Season_Year,
  COUNT(CASE WHEN m.Man_of_the_Match IN (SELECT Player_Id FROM Player_Match WHERE Team_Id = 2) THEN 1 ELSE NULL END) AS MotM_Count,
  COUNT(CASE WHEN s.Man_of_the_Series IN (SELECT Player_Id FROM Player_Match WHERE Team_Id = 2) THEN 1 ELSE NULL END) AS MotS_Count
FROM Matches m
JOIN Season s ON m.Season_Id = s.Season_Id
WHERE (m.Team_1 = 2 OR m.Team_2 = 2)
GROUP BY s.Season_Year
ORDER BY s.Season_Year;

-- 15

WITH Bowler_Wickets_Per_Venue AS (
    SELECT 
        p.Player_Id,
        p.Gender,
        v.Venue_Name,
        COUNT(wt.Ball_Id) AS Total_Wickets,
        COUNT(DISTINCT m.Match_Id) AS Matches_Played,
        COUNT(wt.Ball_Id) * 1.0 / COUNT(DISTINCT m.Match_Id) AS Avg_Wickets_Per_Match
    FROM Wicket_Taken wt
    JOIN Ball_by_Ball bb ON wt.Match_Id = bb.Match_Id AND wt.Over_Id = bb.Over_Id AND wt.Ball_Id = bb.Ball_Id
    JOIN Player p ON bb.Bowler = p.Player_Id
    JOIN Matches m ON wt.Match_Id = m.Match_Id
    JOIN Venue v ON m.Venue_Id = v.Venue_Id
    GROUP BY p.Player_Id, p.Gender, v.Venue_Name
),

Gender_Avg_Rank AS (
    SELECT
        Gender,
        AVG(Avg_Wickets_Per_Match) AS Gender_Avg_Wickets,
        RANK() OVER (ORDER BY AVG(Avg_Wickets_Per_Match) DESC) AS Gender_Rank
    FROM Bowler_Wickets_Per_Venue
    GROUP BY Gender
)

SELECT 
    b.Player_Id,
    b.Gender,
    b.Venue_Name,
    b.Avg_Wickets_Per_Match,
    g.Gender_Avg_Wickets,
    g.Gender_Rank
FROM Bowler_Wickets_Per_Venue b
JOIN Gender_Avg_Rank g ON b.Gender = g.Gender
ORDER BY b.Venue_Name, b.Avg_Wickets_Per_Match DESC;

-- 13 --

SELECT
    p.Player_Id,
    p.Player_Name,
    v.Venue_Name,
    COUNT(wt.Ball_Id) AS Total_Wickets,
    COUNT(DISTINCT m.Match_Id) AS Matches_Played,
    ROUND(COUNT(wt.Ball_Id) * 1.0 / COUNT(DISTINCT m.Match_Id), 2) AS Avg_Wickets_Per_Match
FROM Wicket_Taken wt
JOIN Ball_by_Ball bb ON wt.Match_Id = bb.Match_Id
    AND wt.Over_Id = bb.Over_Id
    AND wt.Ball_Id = bb.Ball_Id
JOIN Player p ON bb.Bowler = p.Player_Id
JOIN Matches m ON wt.Match_Id = m.Match_Id
JOIN Venue v ON m.Venue_Id = v.Venue_Id
GROUP BY p.Player_Id, p.Player_Name, v.Venue_Name
ORDER BY v.Venue_Name, Avg_Wickets_Per_Match DESC;

-- 14 --

-- Average runs per player per season
SELECT
    bb.Striker AS Player_Id,
    p.Player_Name,
    s.Season_Year,
    SUM(bb.Runs_Scored) AS Runs_Scored
FROM Ball_by_Ball bb
JOIN Matches m ON bb.Match_Id = m.Match_Id
JOIN Season s ON m.Season_Id = s.Season_Id
JOIN Player p ON bb.Striker = p.Player_Id
GROUP BY bb.Striker, p.Player_Name, s.Season_Year;

-- per season orange cap

SELECT 
    p.Player_Id,
    p.Player_Name,
    s.Season_Year,
    SUM(bb.Runs_Scored) AS Total_Runs_Scored
FROM Ball_by_Ball bb
JOIN Player p ON bb.Striker = p.Player_Id
JOIN Matches m ON bb.Match_Id = m.Match_Id
JOIN Season s ON m.Season_Id = s.Season_Id
GROUP BY p.Player_Id, p.Player_Name, s.Season_Year
ORDER BY s.Season_Year, Total_Runs_Scored DESC;

WITH Player_Innings AS (
    SELECT 
        bb.Match_Id,
        bb.Innings_No,
        bb.Striker AS Player_Id,
        p.Player_Name,
        m.Season_Id,
        s.Season_Year,
        SUM(bb.Runs_Scored) AS Runs_Scored
    FROM Ball_by_Ball bb
    JOIN Matches m ON bb.Match_Id = m.Match_Id
    JOIN Season s ON m.Season_Id = s.Season_Id
    JOIN Player p ON bb.Striker = p.Player_Id
    GROUP BY bb.Match_Id, bb.Innings_No, bb.Striker, p.Player_Name, m.Season_Id, s.Season_Year
),
Ranked_Innings AS (
    SELECT 
        Player_Id,
        Player_Name,
        Season_Year,
        Runs_Scored,
        ROW_NUMBER() OVER (PARTITION BY Season_Year ORDER BY Runs_Scored DESC) AS RankInSeason
    FROM Player_Innings
)
SELECT 
    Season_Year,
    Player_Name,
    Runs_Scored
FROM Ranked_Innings
WHERE RankInSeason = 1
ORDER BY Season_Year;


-- highest wicket takers per season --

WITH Player_Season_Wickets AS (
    SELECT
        p.Player_Id,
        p.Player_Name,
        s.Season_Year,
        COUNT(wt.Ball_Id) AS Wickets_Taken
    FROM Wicket_Taken wt
    JOIN Ball_by_Ball bb ON wt.Match_Id = bb.Match_Id
        AND wt.Over_Id = bb.Over_Id
        AND wt.Ball_Id = bb.Ball_Id
    JOIN Player p ON bb.Bowler = p.Player_Id
    JOIN Matches m ON wt.Match_Id = m.Match_Id
    JOIN Season s ON m.Season_Id = s.Season_Id
    GROUP BY p.Player_Id, p.Player_Name, s.Season_Year
),
Ranked_Wickets AS (
    SELECT
        Player_Id,
        Player_Name,
        Season_Year,
        Wickets_Taken,
        ROW_NUMBER() OVER (PARTITION BY Season_Year ORDER BY Wickets_Taken DESC) AS RankInSeason
    FROM Player_Season_Wickets
)
SELECT
    Season_Year,
    Player_Name,
    Wickets_Taken
FROM Ranked_Wickets
WHERE RankInSeason = 1
ORDER BY Season_Year;


SELECT 
v.Venue_Id,
v.Venue_Name,
b.Bowler AS Player_Id,
p.Player_Name,
COUNT( DISTINCT b.Match_Id) AS total_matches,
COUNT(w.Match_Id) as total_wicket
FROM ball_by_ball b
LEFT JOIN wicket_taken w 
	 ON w.Match_Id = b.Match_Id 
	 AND w.Over_Id = b.Over_Id
	 AND w.Ball_Id = b.Ball_Id 
	 AND w.Innings_No = b.Innings_No
     AND w.Kind_Out != 3
LEFT JOIN player p ON p.Player_Id = b.Bowler
LEFT JOIN Matches m ON m.Match_Id = b.Match_Id
LEFT JOIN venue v ON v.Venue_Id = m.Venue_Id
	 GROUP BY b.Bowler, v.Venue_Id, v.Venue_Name, p.Player_Name
ORDER BY total_wicket DESC, total_matches DESC;


-- 14 ob --

WITH batsman_season_runs AS (
SELECT 
     m.Season_Id, 
     p.Player_Id, 
     p.Player_Name,
     COUNT(DISTINCT m.Match_Id) AS total_Match,
     SUM(b.Runs_Scored) AS total_run,
     100 * SUM(b.Runs_Scored) / COUNT(b.Runs_Scored) AS strike_rate,
     COUNT(DISTINCT m.Match_Id) as match_count
FROM ball_by_ball b
JOIN player p ON p.Player_Id = b.Striker
JOIN matches m ON m.Match_Id = b.Match_Id
WHERE NOT EXISTS (
    SELECT 1
    FROM extra_runs e
    WHERE b.Match_Id = e.Match_Id
      AND b.Over_Id = e.Over_Id
      AND b.Ball_Id = e.Ball_Id
      AND e.Extra_Type_Id NOT IN(1,3)
      AND b.Innings_No = e.Innings_No
) 
GROUP BY p.Player_Name, p.Player_Id, m.Season_Id
)
SELECT 
     Player_Id,
     Player_Name,
     SUM(total_Match) AS total_match,
     COUNT(DISTINCT Season_Id) AS total_season,
     SUM(total_run) AS total_run,
     ROUND(AVG(strike_rate), 2) AS strike_rate
FROM batsman_season_runs
     GROUP BY Player_Id, Player_Name
     HAVING COUNT(DISTINCT Season_Id) > 3
     ORDER BY total_run DESC, strike_rate DESC, total_season DESC
     LIMIT 10;

-- top 10 bowlers from past seasons --

WITH bolwer_season_wicket AS (
SELECT 
m.Season_Id,
b.Bowler,
p.Player_Name,
COUNT( DISTINCT b.Match_Id) AS total_matches,
COUNT( b.Match_Id ) as total_ball,
COUNT(w.Match_Id) as total_wicket 
FROM ball_by_ball b
LEFT JOIN wicket_taken w 
	 ON w.Match_Id = b.Match_Id 
	 AND w.Over_Id = b.Over_Id
	 AND w.Ball_Id = b.Ball_Id 
	 AND w.Innings_No = b.Innings_No
     AND w.Kind_Out != 3
LEFT JOIN player p ON p.Player_Id = b.Bowler
LEFT JOIN Matches m ON m.Match_Id = b.Match_Id
	 GROUP BY b.Bowler, m.Season_Id, p.Player_Name
   )

SELECT 
     Bowler AS Player_Id,
     Player_Name,
     SUM(total_matches) AS total_match,
     COUNT(DISTINCT Season_Id) AS total_season,
     SUM(total_wicket) AS total_wicket,
     ROUND(SUM(total_ball) / SUM(total_wicket), 2) AS bowling_strike_rate
FROM bolwer_season_wicket
GROUP BY Bowler, Player_Name
HAVING COUNT(DISTINCT Season_Id) >= 3
ORDER BY total_wicket DESC ,total_match DESC, bowling_strike_rate 
LIMIT 10;


WITH player_wickets AS (
 SELECT 
        b.Bowler AS Player_Id,
        b.Match_Id,
        COUNT(*) AS total_wicket
   FROM wicket_taken w 
   JOIN ball_by_ball b 
        ON w.Match_Id = b.Match_Id 
        AND w.Over_Id = b.Over_Id
        AND w.Ball_Id = b.Ball_Id 
        AND w.Innings_No = b.Innings_No
   WHERE w.Kind_Out != 3 
   GROUP BY b.Bowler, b.Match_Id
   ),

player_avg_wicket AS (
SELECT 
     Player_Id,
     ROUND(AVG(total_wicket), 2) AS avg_wicket
FROM player_wickets 
GROUP BY Player_Id
),
player_runs AS (
	 SELECT  
            b.Match_Id,
            p.Player_Name,
            p.Player_Id,
            SUM(b.Runs_Scored) AS batsman_total_score
     FROM player p
	 JOIN ball_by_ball b ON b.Striker = p.Player_Id
     AND NOT EXISTS (
    SELECT 1
    FROM extra_runs e
    WHERE b.Match_Id = e.Match_Id
      AND b.Over_Id = e.Over_Id
      AND b.Ball_Id = e.Ball_Id
      AND e.Extra_Type_Id NOT IN(1,3)
      AND b.Innings_No = e.Innings_No
) 
      GROUP BY p.Player_Id, p.Player_Name, b.Match_Id
) ,

player_avg_run AS (
SELECT 
  Player_Id,
  Player_Name, 
  ROUND(AVG(batsman_total_score), 2) as avg_run
FROM player_runs pr
GROUP BY Player_Id, Player_Name
)

SELECT 
    r.Player_Id,
    Player_Name,
	r.avg_run,
    w.avg_wicket
FROM player_avg_run r
JOIN player_avg_wicket w  ON w.Player_Id = r.Player_Id
WHERE avg_run > (SELECT ROUND(AVG(avg_run),2) FROM player_avg_run )
AND avg_wicket > (SELECT ROUND(AVG(avg_wicket),2) FROM player_avg_wicket)
ORDER BY avg_run DESC,  avg_wicket DESC;

-- 15 -- 

SELECT
    m.Venue_Id, v.Venue_Name, b.Striker AS player_Id,
    p.Player_Name,
    SUM(b.Runs_Scored) AS total_run,
    COUNT( DISTINCT m.Match_Id) AS total_match,
    ROUND(SUM(b.Runs_Scored) / COUNT( DISTINCT m.Match_Id), 2) AS avg_venue_run,
    ROUND(100 * SUM(b.Runs_Scored) / COUNT(b.Runs_Scored), 2) AS strike_rate
FROM ball_by_ball b
JOIN matches m ON b.Match_Id = m.Match_Id
JOIN player p ON p.Player_Id = b.Striker
JOIN venue v ON v.Venue_Id = m.Venue_Id
WHERE NOT EXISTS (
    SELECT 1
    FROM extra_runs e
    WHERE b.Match_Id = e.Match_Id
      AND b.Over_Id = e.Over_Id
      AND b.Ball_Id = e.Ball_Id
      AND e.Extra_Type_Id NOT IN(1,3)
      AND b.Innings_No = e.Innings_No
) 
GROUP BY b.Striker, m.Venue_Id, p.Player_Name
HAVING SUM(b.Runs_Scored) > 200
ORDER BY total_run DESC, avg_venue_run DESC, total_match DESC;