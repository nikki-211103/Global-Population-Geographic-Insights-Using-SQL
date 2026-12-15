create database if not exists world;
use world;

#Objective 1
#Display the list of all countries available in the database
select * from city;
select * from country;
select * from countrylanguage;
select count(*) from city;
select count(*) from country;
select count(*) from countrylanguage;

#Find the first 10 countries along with their population.
select Name, Population from country limit 10;

#Identify countries located in Asia, Europe and Africa.
select Name,Continent from country where Continent in ('Asia','Europe','Africa') order by Continent,Name;

#Find cities having a population greater than 5 million and display them in descending order of population.
select Name, CountryCode, Population from city where Population > 5000000 order by Population Desc;

#Objective 2
#Display each city along with its corresponding country name.
select c.Name as City, co.Name as Country from Country co 
inner join 
city c
on co.code=c.countrycode;

#Display each country's name along with its capital city.
select co.Name as Country,c.Name as Capital from 
country co 
inner join 
city c
on co.Capital = c.ID;

#Prepare a report containing country name, city name and language spoken.
Select co.Name as Country,c.Name as City,cl.Language from
country co
inner join
city c
on co.Code = c.CountryCode
inner join
countrylanguage cl
on co.Code = cl.CountryCode
order by co.Name,c.Name,cl.Language;

#Identify countries for which no city information is available in the city table.
Select co.Name as Country from country co
left join
city c
on co.Code = c.CountryCode
where c.ID is null;

#Objective 3
#Calculate the total number of countries in each continent.
select Continent,count(*) as Total_Countries from country group by Continent order by Total_Countries desc;

#Calculate the total population of each continent.
select Continent,Sum(Population) as Total_Population from country group by Continent order by Total_Population desc;

#Calculate the average country population for each continent.
Select Continent, Round(Avg(Population),2) as Avg_Country_Population from country group by Continent order by Avg_Country_Population desc;

#Identify continents having a total population greater than 500 million.
Select Continent, Sum(Population) as Total_Population from country group by Continent having Sum(Population) >500000000 order by Total_Population desc;

#Objective 4
#Identify countries having a population greater than 100 million.
Select Name, Continent, Population from country where Population > 100000000 order by Population Desc;

#Find the top 5 most populated countries within each continent.
select Continent, Name, Population, Rank_In_Continent from(
select Continent, Name,Population,row_number() OVER (Partition by Continent Order by Population desc) as Rank_In_Continent from country) 
ranked where Rank_In_Continent <= 5 order by continent,Rank_In_Continent;
#Calculate the percentage contribution of each country's population to its continent's total population.
select Name,Continent,Population,round(Population * 100.0 / Sum(Population) OVER (Partition by Continent),2) As Percentage_Contribution from Country 
order by Continent, Percentage_Contribution desc;

#Identify countries whose population is greater than the average population of their respective continent.
select c.Name,c.Continent,c.Population from country c where c.Population > (
select avg(Population) from country where Continent = c.Continent)
order by  c.Continent,c.Population desc;

#Objective 5
#Create a stored procedure that displays countries based on a continent selected by the user.
DROP PROCEDURE IF EXISTS GetCountriesByContinent;
DELIMITER //
CREATE PROCEDURE GetCountriesByContinent(IN p_continent varchar(50))
BEGIN
SELECT Code, Name, Region, Population from country where Continent = p_continent order by Name;
END //
DELIMITER ;

CALL GetCountriesByContinent('Antarctica');
#Create a stored procedure that displays the top 5 most populated cities for a selected country.
DROP PROCEDURE IF EXISTS GetTop5CitiesByCountry;

DELIMITER //
CREATE PROCEDURE GetTop5CitiesByCountry(IN p_country varchar(100))
BEGIN
Select c.Name as City, c.District, c.Population from city c 
inner join
country co
on c.CountryCode = co.Code 
where co.Name = p_country
order by c.Population desc limit 5;
END //
DELIMITER ;

CALL GetTop5CitiesByCountry('India');

#Create a stored procedure that calculates the number of official languages recorded for each country.
DROP PROCEDURE IF EXISTS GetOfficialLanguageCount;

DELIMITER //
CREATE PROCEDURE GetOfficialLanguageCount()
BEGIN
SELECT co.Name As Country, Count(cl.Language) As Official_Languages from country co 
left join countrylanguage cl
on co.Code = cl.CountryCode and cl.IsOfficial = 'T'
group by co.Code, co.Name order by co.Name;
END //
DELIMITER ;

CALL GetOfficialLanguageCount();

#Create a stored procedure that generates a population summary for a selected continent, including total countries, total population, average population,highest population and lowest population.
DROP PROCEDURE IF EXISTS GetContinentSummary;

DELIMITER //
CREATE PROCEDURE GetContinentSummary(In p_continent varchar(50))
BEGIN
Select Continent, Count(*) AS Total_Countries,
SUM(Population) AS Total_Population,
AVG(Population) AS Average_Population,
MAX(Population) AS Highest_Population,
MIN(Population) AS Lowest_Population from country
where Continent = p_continent
group by Continent;
END //
DELIMITER ;

CALL GetContinentSummary('Asia');

#Objective 6
#Create a separate audit table to store city population changes.
create table IF NOT EXISTS city_population_audit(
Audit_ID INT AUTO_INCREMENT PRIMARY KEY,
City_ID INT NOT NULL,
City_Name VARCHAR(100),
Old_Population INT,
New_Population INT,
Changed_On Timestamp Default Current_Timestamp);

#Create a trigger that automatically records the old and new population whenever a city's population is updated.
DROP TRIGGER IF EXISTS trg_city_population_update;
DELIMITER //
CREATE TRIGGER trg_city_population_update
AFTER UPDATE ON city
FOR EACH ROW
BEGIN
    IF OLD.Population <> NEW.Population THEN
        INSERT INTO city_population_audit (City_ID, City_Name, Old_Population, New_Population)
        VALUES (OLD.ID, OLD.Name, OLD.Population, NEW.Population);
    END IF;
END //
DELIMITER ;

#Update the population of a city and verify whether the trigger has stored the changes in the audit table.
UPDATE city SET Population = 1850000 WHERE ID = 1;  
UPDATE city SET Population = 745000  WHERE ID = 5; 
SELECT * FROM city_population_audit;

# Generate a report displaying the complete history of city population changes.
SELECT Audit_ID, City_ID, City_Name, Old_Population, New_Population,
       (New_Population - Old_Population) AS Population_Change,
       Changed_On
FROM city_population_audit
ORDER BY Changed_On DESC, Audit_ID DESC;