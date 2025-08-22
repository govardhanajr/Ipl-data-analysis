use ipl;

SELECT
 m.Venue_Id,
 v.Venue_Name,
 t.Toss_Name,
 COUNT(*) AS total_match,
 SUM(CASE WHEN Toss_Winner = Match_Winner THEN 1 ELSE 0 END) AS total_win,
ROUND(100*  SUM(CASE WHEN Toss_Winner = Match_Winner THEN 1 ELSE 0 END) / COUNT(*), 2)  AS win_percentage
FROM matches m
JOIN toss_decision t ON t.Toss_Id = m.Toss_Decide
JOIN venue v ON v.venue_Id = m.Venue_Id 
GROUP BY t.Toss_Name, m.Venue_Id, v.Venue_Name
ORDER BY m.Venue_Id, win_percentage DESC;

SELECT 
     p.Player_Id, 
     p.Player_Name,
     COUNT(DISTINCT m.Match_Id) AS total_Match,
     SUM(b.Runs_Scored) AS total_run,
    ROUND( 100 * SUM(b.Runs_Scored) / COUNT(b.Runs_Scored), 2) AS strike_rate
FROM ball_by_ball b
JOIN player p ON p.Player_Id = b.Striker
JOIN matches m ON m.Match_Id = b.Match_Id
GROUP BY p.Player_Name, p.Player_Id
ORDER BY total_run DESC, strike_rate DESC
LIMIT 10;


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
     SUM(total_wicket) AS total_wicket,
     ROUND(SUM(total_ball) / SUM(total_wicket), 2) AS bowling_strike_rate
FROM bolwer_season_wicket
GROUP BY Bowler, Player_Name
HAVING COUNT(DISTINCT Season_Id) >= 3
ORDER BY total_wicket DESC ,total_match DESC, bowling_strike_rate
LIMIT 10;

WITH run_group_data AS (
SELECT
    b.Striker,
    p.Player_Name,
    m.Season_Id,
    m.Match_Id,
    SUM(b.Runs_Scored) AS total_runs,
    SUM(CASE WHEN b.Over_Id BETWEEN 15 AND 20 THEN b.Runs_Scored ELSE 0 END) AS death_overs_runs,
    COUNT(CASE WHEN b.Over_Id BETWEEN 15 AND 20 THEN 1 END) AS total_ball,
    ROUND(100 * SUM(CASE WHEN b.Over_Id BETWEEN 15 AND 20 THEN b.Runs_Scored ELSE 0 END)  / COUNT(CASE WHEN b.Over_Id BETWEEN 15 AND 20 THEN 1 END), 2) AS strike_rate
FROM ball_by_ball b
JOIN matches m ON m.Match_Id = b.Match_Id
JOIN player p ON p.Player_Id = b.Striker
WHERE NOT EXISTS (
    SELECT 1
    FROM extra_runs e
    WHERE b.Match_Id = e.Match_Id
      AND b.Over_Id = e.Over_Id
      AND b.Ball_Id = e.Ball_Id
      AND e.Extra_Type_Id NOT IN(1,3)
      AND b.Innings_No = e.Innings_No
) 
GROUP BY m.Match_Id, m.Season_Id, b.Striker,p.Player_Name
)

SELECT
    Striker AS Player_Id,
    Player_Name,
    SUM(total_runs) AS total_runs,
    ROUND(SUM(death_overs_runs), 2) AS avg_death_overs_runs, 
    ROUND(AVG(strike_rate), 2) AS strike_rate
FROM run_group_data
GROUP BY Player_Id,  Player_Name
HAVING SUM(total_runs) > 100 AND sum(total_ball) > 50
ORDER BY strike_rate DESC;



WITH player_wickets AS (
 SELECT 
        b.Bowler AS Player_Id,
        COUNT(w.Match_Id) AS total_wicket,
        ROUND(COUNT(b.Match_Id) / COUNT(w.Match_Id), 2) AS Bowling_Strike_Rate
FROM ball_by_ball b 
LEFT JOIN wicket_taken w 
        ON w.Match_Id = b.Match_Id 
        AND w.Over_Id = b.Over_Id
        AND w.Ball_Id = b.Ball_Id 
        AND w.Innings_No = b.Innings_No
        AND w.Kind_Out != 3 
   GROUP BY b.Bowler
   ),
   
player_runs AS (
	 SELECT  
		  p.Player_Name,
		  p.Player_Id,
		  SUM(b.Runs_Scored) AS total_run,
         ROUND(100 * SUM(b.Runs_Scored) / COUNT(b.Runs_Scored),2) AS batting_strike_rate
     FROM player p
	 JOIN ball_by_ball b ON b.Striker = p.Player_Id
     WHERE NOT EXISTS (
    SELECT 1
    FROM extra_runs e
    WHERE b.Match_Id = e.Match_Id
      AND b.Over_Id = e.Over_Id
      AND b.Ball_Id = e.Ball_Id
      AND e.Extra_Type_Id NOT IN(1,3)
      AND b.Innings_No = e.Innings_No
) 
	GROUP BY p.Player_Id, p.Player_Name
) 
SELECT  
     r.Player_Id,
     r.Player_Name,
     r.total_run,
     w.total_wicket,
     r.batting_strike_rate,
     w.Bowling_Strike_Rate
FROM player_runs r
JOIN player_wickets w ON w.Player_Id = r.Player_Id
     WHERE r.total_run >= (SELECT AVG(total_run) FROM player_runs )
     AND w.total_wicket >= (SELECT AVG(total_wicket) FROM player_wickets )
     ORDER BY r.total_run DESC, w.total_wicket DESC
     LIMIT 10;
     
     
WITH player_win_percentage AS (
SELECT 
	p.Player_Id,p.Player_Name, pm.Team_Id,t.Team_Name,
	COUNT(m.Match_Id) AS Total_Matches, 
	SUM(CASE WHEN m.Match_Winner = pm.Team_Id THEN 1 ELSE 0 END) AS Matches_Won,
	ROUND( 100 * SUM(CASE WHEN m.Match_Winner = pm.Team_Id THEN 1 ELSE 0 END) /  COUNT(m.Match_Id), 2) AS win_percentage
FROM player p
JOIN player_match pm ON p.Player_Id = pm.Player_Id
JOIN matches m ON pm.Match_Id = m.Match_Id
JOIN team t ON t.Team_Id = pm.Team_Id
    WHERE m.Outcome_type = 1
    GROUP BY p.Player_Id, p.Player_Name, pm.Team_Id, t.Team_Name
    HAVING count(m.Match_Id) > 10 -- ORDER BY win_percentage DESC
)
SELECT 
     Player_Id,
     Player_Name,
     SUM(Total_Matches) AS Total_Matches,
     SUM(Matches_Won) AS Matches_Won,
     ROUND(AVG(win_percentage), 2) AS win_percentage
FROM  player_win_percentage
     GROUP BY  Player_Id, Player_Name 
     ORDER BY win_percentage DESC;


with Home_Ground as(
SELECT 
    pm.Team_Id,c.City_Name,t.Team_Name,
    SUM(bb.Runs_Scored) / COUNT(bb.Ball_Id) AS Avg_Runs,
    COUNT(bb.Ball_Id) AS Total_Balls,
    COUNT(*) AS Total_Wickets,  
    COUNT(DISTINCT m.Match_Id) AS Total_Matches
FROM Player_Match pm
JOIN Ball_by_Ball bb ON bb.Match_Id = pm.Match_Id
JOIN Matches m ON m.Match_Id = pm.Match_Id
LEFT JOIN Wicket_Taken wt ON wt.Match_Id = pm.Match_Id
JOIN Venue v ON v.Venue_Id = m.Venue_Id
JOIN City c ON c.City_Id = v.City_Id
JOIN Team t ON t.Team_Id = pm.Team_Id
where t.Team_Id=2
GROUP BY pm.Team_Id,c.City_Name  
ORDER BY Avg_Runs DESC)
select 
	City_Name,
    Team_Name,
    Avg_Runs,
    Total_Balls,
    Total_Wickets,
    Total_Matches
from Home_Ground;


WITH batting_group_data AS (
  SELECT 
    m.Season_Id,
    m.Match_Id,
    SUM(b.Runs_Scored) AS total_runs,
    SUM(CASE WHEN b.Over_Id BETWEEN 1 AND 6 THEN b.Runs_Scored ELSE 0 END) AS first_powerplay_runs,
    SUM(CASE WHEN b.Over_Id BETWEEN 7 AND 14 THEN b.Runs_Scored ELSE 0 END) AS middle_overs_runs,
    SUM(CASE WHEN b.Over_Id BETWEEN 15 AND 20 THEN b.Runs_Scored ELSE 0 END) AS death_overs_runs
  FROM ball_by_ball b
  JOIN matches m ON m.Match_Id = b.Match_Id
  WHERE (m.Team_1 = 2 OR m.Team_2 = 2) AND b.Team_Batting = 2
  GROUP BY m.Season_Id, m.Match_Id
)
SELECT 
  Season_Id,
  ROUND(AVG(total_runs), 2) AS avg_total_runs,
  ROUND(AVG(first_powerplay_runs), 2) AS avg_first_powerplay_runs,
  ROUND(AVG(first_powerplay_runs) / 6, 2) AS avg_first_powerplay_economy,
  ROUND(AVG(middle_overs_runs), 2) AS avg_middle_overs_runs,
  ROUND(AVG(middle_overs_runs) / 8, 2) AS avg_middle_overs_economy,
  ROUND(AVG(death_overs_runs), 2) AS avg_death_overs_runs,
  ROUND(AVG(death_overs_runs) / 6, 2) AS avg_death_overs_economy
FROM batting_group_data
GROUP BY Season_Id;



WITH economy_grouped_data AS (
  SELECT 
    m.Season_Id,
    m.Match_Id,
    SUM(b.Runs_Scored) AS total_runs_conceded,
    SUM(CASE WHEN b.Over_Id BETWEEN 1 AND 6 THEN b.Runs_Scored ELSE 0 END) AS runs_conceded_first_powerplay,
    SUM(CASE WHEN b.Over_Id BETWEEN 7 AND 14 THEN b.Runs_Scored ELSE 0 END) AS runs_conceded_middle_overs,
    SUM(CASE WHEN b.Over_Id BETWEEN 15 AND 20 THEN b.Runs_Scored ELSE 0 END) AS runs_conceded_death_overs
  FROM ball_by_ball b
  JOIN matches m ON m.Match_Id = b.Match_Id
  WHERE (m.Team_1 = 2 OR m.Team_2 = 2) AND b.Team_Bowling = 2
  GROUP BY m.Season_Id, m.Match_Id
)
SELECT 
  Season_Id,
  ROUND(AVG(total_runs_conceded), 2) AS avg_total_runs_conceded,
  ROUND(AVG(runs_conceded_first_powerplay), 2) AS avg_runs_conceded_first_powerplay,
  ROUND(AVG(runs_conceded_first_powerplay) / 6, 2) AS first_powerplay_economy,
  ROUND(AVG(runs_conceded_middle_overs), 2) AS avg_runs_conceded_middle_overs,
  ROUND(AVG(runs_conceded_middle_overs) / 8, 2) AS middle_overs_economy,
  ROUND(AVG(runs_conceded_death_overs), 2) AS avg_runs_conceded_death_overs,
  ROUND(AVG(runs_conceded_death_overs) / 6, 2) AS death_overs_economy
FROM economy_grouped_data
GROUP BY Season_Id;


	SELECT 
    r.Role_Desc,
    p.Player_Name AS Captain_Name,
    pm.Team_Id,
    COUNT(CASE WHEN wb.Win_Type IN ('Runs', 'Wickets') THEN 1 END) AS Total_Wins,
    COUNT(CASE WHEN wb.Win_Type = 'Tie' THEN 1 END) AS Total_Ties,
    COUNT(CASE WHEN wb.Win_Type = 'No Result' THEN 1 END) AS Total_No_Results
FROM Rolee r
JOIN Player_Match pm
    ON r.Role_Id = pm.Role_Id
JOIN Player p 
    ON p.Player_Id = pm.Player_Id
JOIN Matches m 
    ON m.Match_Id = pm.Match_Id
JOIN Win_By wb
    ON wb.Win_Id = m.Win_Type
WHERE r.Role_Desc IN ('Captain', 'CaptainKeeper')
GROUP BY r.Role_Desc, p.Player_Name, pm.Team_Id
ORDER BY Total_Wins DESC, Total_Ties ASC, Total_No_Results ASC;


UPDATE Team
SET Team_Name = "Delhi Daredevils"
WHERE Team_Id = 6;

select * from Team where Team_Id=6;

-- 6 -- 
WITH Batting_Stats AS (
    SELECT 
        p.Player_Name, 
        SUM(bb.Runs_Scored) AS Total_Runs, 
        COUNT(bb.Ball_Id) AS Total_Balls,
        (SUM(bb.Runs_Scored) / COUNT(bb.Ball_Id)) AS Batting_Avg
    FROM Player p
    JOIN Player_Match pm ON p.Player_Id = pm.Player_Id
    JOIN Ball_by_Ball bb ON bb.Match_Id = pm.Match_Id
    WHERE bb.Striker = p.Player_Id
    GROUP BY p.Player_Name
),
Bowling_Stats AS (
    SELECT 
        p.Player_Name, 
        COUNT(*) AS Wickets, 
        (SUM(bb.Runs_Scored) / COUNT(bb.Ball_Id)) AS Economy_Rate
    FROM Player p
    JOIN Player_Match pm ON p.Player_Id = pm.Player_Id
    JOIN Wicket_Taken wt ON wt.Match_Id = pm.Match_Id
    JOIN Ball_by_Ball bb ON bb.Match_Id = pm.Match_Id
    WHERE bb.Bowler = p.Player_Id
    GROUP BY p.Player_Name
),
BestFielders AS (
    SELECT 
        p.Player_Name,
        (SELECT Player_Name FROM Player WHERE Player_Id = wt.Fielders) AS Fielder_Name
    FROM Player_Match pm
    JOIN Player p ON p.Player_Id = pm.Player_Id
    JOIN Wicket_Taken wt ON wt.Match_Id = pm.Match_Id
    WHERE wt.Fielders IS NOT NULL
)
SELECT 
    b.Player_Name, 
    b.Batting_Avg, 
    bo.Wickets, 
    bo.Economy_Rate,
    bf.Fielder_Name
FROM Batting_Stats b
JOIN Bowling_Stats bo ON b.Player_Name = bo.Player_Name
LEFT JOIN BestFielders bf ON bf.Player_Name = b.Player_Name
WHERE b.Batting_Avg > 1.5  
ORDER BY b.Batting_Avg DESC, bo.Wickets DESC;
