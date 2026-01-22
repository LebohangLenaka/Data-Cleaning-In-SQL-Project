use world_layoffs;

select *
from layoffs;

-- Steps
-- 1.  Remove duplicates
-- 2. standardise data
-- 3. null values or blank values
-- 4. remove columns or rows from staging dataset not raw

create table layoffs_staging
like layoffs;

select *
from layoffs_staging;

insert layoffs_staging
select *
from layoffs;

select *
from layoffs_staging;

-- step 1: identify duplicates using/by creating row number column since we dont have uniqie identifier column

select *,
row_number() over(
partition by company, location, industry, total_laid_off, percentage_laid_off, `date`, stage, country,funds_raised_millions
) as row_num
from layoffs_staging;

-- turn the above row_num into cte or sub query so that we'll be able to filter on the new row_num row and see where its more than 1 and is therefore a duplicate
with duplicate_cte as
(
select *,
row_number() over(
partition by company, location, industry, total_laid_off, percentage_laid_off, `date`, stage, country,funds_raised_millions
) as row_num
from layoffs_staging
)
select *
from duplicate_cte
where row_num > 1;

-- test one of the results to see if its a duplicate and then delete 1 of the duplicates,not both or all

select *
from layoffs_staging
where company = 'Casper';

-- create stage 2 table by right clicking on tsagining 1 table and then delete duplicates column
-- add 2 to the table name
CREATE TABLE `layoffs_staging2` (
  `company` text,
  `location` text,
  `industry` text,
  `total_laid_off` int DEFAULT NULL,
  `percentage_laid_off` text,
  `date` text,
  `stage` text,
  `country` text,
  `funds_raised_millions` int DEFAULT NULL,
  -- add 1 more column
  `row_num` int
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

select *
from layoffs_staging2;

-- add copy of staging 1 data but with new row num column so we will filter on it
insert into layoffs_staging2
select *,
row_number() over(
partition by company, location, industry, total_laid_off, percentage_laid_off, `date`, stage, country,funds_raised_millions
) as row_num
from layoffs_staging;

select *
from layoffs_staging2;

select *
from layoffs_staging2
where row_num > 1;

set sql_safe_updates = 0;

delete
from layoffs_staging2
where row_num > 1;

set sql_safe_updates = 1;

-- check to see if duplicates are gone
select *
from layoffs_staging2
where row_num > 1;

select *
from layoffs_staging2;

-- remove row_num column later coz not needed anymore
-- if we had unique column it was gonna be easier to remove column, but for now we had to use cte

-- step 2: standardize data : finding issues in data and fixing them

select company
from layoffs_staging2;

select company, trim(company)
from layoffs_staging2;

-- update by removing space before company names
set sql_safe_updates = 0;
-- uncheck safe mode under edit preferences too

update layoffs_staging2
set company = trim(company);

select company, trim(company)
from layoffs_staging2;

select distinct industry
from layoffs_staging2
order by 1;  -- first column

select *
from layoffs_staging2
where industry like 'Crypto%'; -- 90% of them are crypto only, so updtate other ones to that

update layoffs_staging2
set industry = 'Crypto'
where industry like 'Crypto%';

select distinct industry
from layoffs_staging2
order by 1;  

-- look at next column
select *
from layoffs_staging2;

select distinct location
from layoffs_staging2
order by 1; -- everything looks good

-- lets look at country
select distinct country
from layoffs_staging2
order by 1;

select *
from layoffs_staging2
where country like 'United St%';

select distinct country, trim(trailing '.' from country)
from layoffs_staging2
order by 1;

-- remove full stop after country name
update layoffs_staging2
set country = trim(trailing '.' from country)
where country like 'United States%';

-- move to next column: date
select `date`
from layoffs_staging2;

-- format date so that we can then change its date type from text to date
select `date`,
str_to_date(`date`, '%m/%d/%Y') -- use capital letter on year only when formatting date
from layoffs_staging2;

update layoffs_staging2
set `date`= str_to_date(`date`, '%m/%d/%Y');

-- change date column's date type from text to date
-- dont do this on raw original data, only staged tables

alter table layoffs_staging2
modify column `date` date;

select *
from layoffs_staging2;

-- step 3: deal with null and blank values

-- lets start with industry column

select *
from layoffs_staging2
where industry is null
or industry = ''; -- blank

-- lets see if some of the companies have data for industry
select *
from layoffs_staging2
where company = 'Airbnb'; -- so airbnb is 'travel' industry

-- change missing values into null values

update layoffs_staging2
set industry = null
where industry = ''; 

-- join columns with themsleves so that those that rows that have industry names, will be used to populate rows with null  values
select *
from layoffs_staging2 t1 -- name this table 1
join layoffs_staging2 t2
	on t1.company = t2.company -- company and location has to be the same
where (t1.industry is null or t1.industry = '')
and t2.industry is not null; -- result of this query is having companies where some rows have null or blanks for industry column, abd some rows do have industry values if you scroll to table 2 to right of result pane

-- translate the above query to an update

update layoffs_staging2 t1
join layoffs_staging2 t2
	on t1.company = t2.company
set t1.industry = t2.industry
where t1.industry is null 
and t2.industry is not null;

select *
from layoffs_staging2
where company = 'Airbnb';
    
select *
from layoffs_staging2
where industry is null
or industry = '';

select *
from layoffs_staging2
where company like 'Bally%'; -- only row for this company and industry, so cant populate...we dont have another populated row that is not null that we can use to populate the null one

select *
from layoffs_staging2; -- cant populate nulls from other columns like total laid off and percentage laid off because we dont have company total column or data
-- for fund raised and staged columns we might be able to by scraping some data from the internet which is not part of this project for now


-- step 4: remove columns and rows that we dont need
-- lets start with laid_off column
select *
from layoffs_staging2
where total_laid_off is null;

select *
from layoffs_staging2
where total_laid_off is null
and percentage_laid_off is null; -- if rows are null for  both these columns , then they are useless for this specific lay offs dataset and the what we are trying to do or use this datset for in future,and need to be removed and not populated

-- delete unnecesary rows
delete
from layoffs_staging2
where total_laid_off is null
and percentage_laid_off is null;

-- look at our clean data
select *
from layoffs_staging2;

-- delete unnecessary column

alter table layoffs_staging2
drop column row_num;


