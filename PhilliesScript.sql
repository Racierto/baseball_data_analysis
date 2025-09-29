SELECT *
FROM PhilliesPitching.last_pitch_phillies;

SELECT *
FROM PhilliesPitching.phillies_pitching_stats;

ALTER TABLE PhilliesPitching.last_pitch_phillies
CHANGE COLUMN `﻿pitch_name` pitch_name VARCHAR(255);

ALTER TABLE PhilliesPitching.phillies_pitching_stats
CHANGE COLUMN `﻿pitcher_id` pitcher_id VARCHAR(255);

-- Question 1 AVG Pitches Per at Bat Analysis

-- 1a AVG Pitches Per At Bat (last_pitch_phillies)
SELECT AVG(pitch_number) AvgNumofPitchesPerAtBat
FROM PhilliesPitching.last_pitch_phillies;

-- 1b AVG Pitches Per At Bat Home vs Away (last_pitch_phillies) -> Union
SELECT
	AVG(pitch_number) AvgNumofPitchesPerAtBat,
    'Home' TypeofGame
FROM PhilliesPitching.last_pitch_phillies
Where home_team = 'PHI'
UNION
SELECT
	AVG(pitch_number) AvgNumofPitchesPerAtBat,
    'Away' TypeofGame
FROM PhilliesPitching.last_pitch_phillies
Where away_team = 'PHI';

-- 1c AVG Pitches Per At Bat Lefty vs Righty -> Case Statement
SELECT
	AVG(Case when bats = 'L' Then pitch_number end) LeftyatBats,
    AVG(Case when bats = 'R' Then pitch_number end) RightyatBats
FROM PhilliesPitching.last_pitch_phillies;


-- 1d AVG Pitches Per At Bat Lefty vs Righty | Each Away Game -> Partition By
SELECT DISTINCT
	home_team,
    p_throws,
    AVG(pitch_number) OVER (Partition by home_team, p_throws)
FROM PhilliesPitching.last_pitch_phillies
Where away_team = 'PHI';

-- 1e Top 3 Most Common Pitch for at bat 1 through 10, and total amounts (last_pitch_phillies)
with totalpitchsequence as (
	SELECT DISTINCT
		pitch_name,
		pitch_number,
		count(pitch_name) OVER (Partition by pitch_name, pitch_number) PitchFrequency
	FROM PhilliesPitching.last_pitch_phillies
	where pitch_number < 11
),
pitchfrequencyrankquery as (
	SELECT 
	pitch_name,
	pitch_number,
	PitchFrequency,
	rank() OVER (Partition by pitch_number order by PitchFrequency desc) PitchFrequencyRanking
FROM totalpitchsequence
)
SELECT *
FROM pitchfrequencyrankquery
WHERE PitchFrequencyRanking < 4;

-- 1f AVG Pitches Per At Bat Per Pitcher with 20+ Innings | Order in descending (last_pitch_phillies + phillies_pitching_stats)
SELECT 
	PPS.Player, 
	AVG(pitch_number) AVGPitches
FROM PhilliesPitching.last_pitch_phillies LPP
JOIN PhilliesPitching.phillies_pitching_stats PPS ON PPS.pitcher_id = LPP.pitcher
WHERE IP >= 20
group by PPS.Player
order by AVG(pitch_number) DESC;

-- Question 2 Last Pitch Analysis

-- 2a Count of the Last Pitches Thrown in Desc Order (last_pitch_phillies)
SELECT pitch_name, count(*) timesthrown
FROM PhilliesPitching.last_pitch_phillies
group by pitch_name
order by count(*) desc;

-- 2b Count of the different last pitches Fastball or Offspeed (last_pitch_phillies)
SELECT
	sum(case when pitch_name in ('4-Seam Fastball', 'Cutter') then 1 else 0 end) Fastball,
	sum(case when pitch_name NOT in ('4-Seam Fastball', 'Cutter') then 1 else 0 end) Offspeed
FROM PhilliesPitching.last_pitch_phillies;

-- 2c Percentage of the different last pitches Fastball or Offspeed (last_pitch_phillies)
SELECT
	100 * sum(case when pitch_name in ('4-Seam Fastball', 'Cutter') then 1 else 0 end) / count(*) FastballPercent,
	100 * sum(case when pitch_name NOT in ('4-Seam Fastball', 'Cutter') then 1 else 0 end) / count(*) OffspeedPercent
FROM PhilliesPitching.last_pitch_phillies;

-- 2d Top 5 Most common last pitch for a Relief Pitcher vs Starting Pitcher (last_pitch_phillies)
SELECT *
FROM (
	SELECT 
		a.POS, 
		a.pitch_name,
		a.timesthrown,
		RANK() OVER (Partition by a.POS Order by a.timesthrown desc) PitchRank
	FROM (
		SELECT PPS.POS, LPP.pitch_name, count(*) timesthrown
		FROM PhilliesPitching.last_pitch_phillies LPP
		JOIN PhilliesPitching.phillies_pitching_stats PPS ON PPS.pitcher_id = LPP.pitcher
		group by PPS.POS, LPP.pitch_name
	) a
)b
WHERE b.PitchRank < 6;

-- Question 3 Homerun analysis

-- 3a What pitches have given up the most HRs (last_pitch_phillies)
SELECT pitch_name, count(*) HRs
FROM PhilliesPitching.last_pitch_phillies
where events = 'home_run'
group by pitch_name
order by count(*) desc;

-- 3b Show HRs given up by zone and pitch, show top 5 most common
SELECT
    zone,
    pitch_name,
    COUNT(*) AS HRs
FROM PhilliesPitching.last_pitch_phillies
WHERE events = 'home_run'
GROUP BY zone, pitch_name
ORDER BY HRs DESC
LIMIT 5;

-- 3c Show HRs for each count type -> Balls/Strikes + Type of Pitcher
SELECT PPS.POS, LPP.balls,lpp.strikes, count(*) HRs
FROM PhilliesPitching.last_pitch_phillies LPP
JOIN PhilliesPitching.phillies_pitching_stats PPS ON PPS.pitcher_id = LPP.pitcher
where events = 'home_run'
group by PPS.POS, LPP.balls,lpp.strikes
order by count(*) desc;

-- 3d Show Each Pitchers Most Common count to give up a HR (Min 30 IP)
with hrcountpitchers as (
SELECT PPS.Player, LPP.balls,lpp.strikes, count(*) HRs
FROM PhilliesPitching.last_pitch_phillies LPP
JOIN PhilliesPitching.phillies_pitching_stats PPS ON PPS.pitcher_id = LPP.pitcher
where events = 'home_run' and IP >= 30
group by PPS.Player, LPP.balls,lpp.strikes
),
hrcountranks as (
	SELECT 
	hcp.Player, 
	hcp.balls,
	hcp.strikes, 
	hcp.HRs,
	rank() OVER (Partition by Player order by HRs desc) hrrank
	FROM hrcountpitchers hcp
)
SELECT ht.Player, ht.balls, ht.strikes, ht.HRs
FROM hrcountranks ht
where hrrank = 1;

-- Question 4 Christopher Sanchez
SELECT *
FROM PhilliesPitching.last_pitch_phillies LPP
JOIN PhilliesPitching.phillies_pitching_stats PPS ON PPS.pitcher_id = LPP.pitcher;

-- 4a AVG Release speed, spin rate, strikeouts, most popular zone ONLY USING last_pitch_phillies
SELECT 
    AVG(release_speed) AS AvgReleaseSpeed,
    AVG(release_spin_rate) AS AvgSpinRate,
    SUM(CASE WHEN events = 'strikeout' THEN 1 ELSE 0 END) AS strikeouts,
    MAX(zones.zone) AS Zone
FROM PhilliesPitching.last_pitch_phillies LPP
JOIN (
    SELECT pitcher, zone, COUNT(*) AS zonenum
    FROM PhilliesPitching.last_pitch_phillies
    WHERE player_name = 'Sánchez, Cristopher'
    GROUP BY pitcher, zone
    ORDER BY COUNT(*) DESC
    LIMIT 1
) AS zones ON zones.pitcher = LPP.pitcher
WHERE player_name = 'Sánchez, Cristopher';

-- 4b Top pitches for each position where total pitches are over 5, rank them
SELECT *
FROM (
	SELECT pitch_name, count(*) timeshit, 'Third' Position
	FROM PhilliesPitching.last_pitch_phillies
	WHERE hit_location = 5 and player_name = 'Sánchez, Cristopher'
	group by pitch_name
	UNION
	SELECT pitch_name, count(*) timeshit, 'Short' Position
	FROM PhilliesPitching.last_pitch_phillies
	WHERE hit_location = 6 and player_name = 'Sánchez, Cristopher'
	group by pitch_name
	UNION
	SELECT pitch_name, count(*) timeshit, 'Second' Position
	FROM PhilliesPitching.last_pitch_phillies
	WHERE hit_location = 4 and player_name = 'Sánchez, Cristopher'
	group by pitch_name
	UNION
	SELECT pitch_name, count(*) timeshit, 'First' Position
	FROM PhilliesPitching.last_pitch_phillies
	WHERE hit_location = 3 and player_name = 'Sánchez, Cristopher'
	group by pitch_name
) a
where timeshit > 4
order by timeshit desc;

-- 4c Show different balls/strikes as well as frequency when someone is on base
SELECT balls, strikes, count(*) frequency
FROM PhilliesPitching.last_pitch_phillies
WHERE (on_3b is NOT NULL or on_2b is NOT NULL or on_1b is NOT NULL)
and player_name = 'Sánchez, Cristopher'
group by balls, strikes
order by count(*) desc;

-- 4d What pitch causes the lowest launch speed
SELECT pitch_name, AVG(launch_speed * 1.00) AS LaunchSpeed
FROM PhilliesPitching.last_pitch_phillies
WHERE player_name = 'Sánchez, Cristopher'
GROUP BY pitch_name
ORDER BY AVG(launch_speed)
LIMIT 1;