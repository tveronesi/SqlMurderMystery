select * from crime_scene_report where date = '20180115' and city  = 'SQL City' and type = 'murder';

-- Security footage shows that there were 2 witnesses. The first witness
-- lives at the last house on "Northwestern Dr". The second witness, named Annabel,
-- lives somewhere on "Franklin Ave".

select max(address_number) from person where address_street_name = 'Northwestern Dr';
-- 4919

select * from person where address_street_name  = 'Northwestern Dr' and address_number=4919;
--     "id": 14887,
--     "name": "Morty Schapiro",
--     "license_id": 118009,
--     "address_number": 4919,
--     "address_street_name": "Northwestern Dr",
--     "ssn": 111564949

select * from person where address_street_name = 'Franklin Ave' and name like '%Annabel%';
--     "id": 16371,
--     "name": "Annabel Miller",
--     "license_id": 490173,
--     "address_number": 103,
--     "address_street_name": "Franklin Ave",
--     "ssn": 318771143

select * from interview where person_id in (16371,14887);
-- 14887 Morty
-- I heard a gunshot and then saw a man run out.
-- He had a "Get Fit Now Gym" bag. The membership number on the bag started with "48Z". Only gold members have those bags.
-- The man got into a car with a plate that included "H42W".

-- 16371 Annabel
-- I saw the murder happen, and I recognized the killer from my gym when I was working out last week on January the 9th.

-- membership card for suspects
select * from get_fit_now_member where membership_status = 'gold' and id like '48Z%';
-- +-----+---------+-------------+---------------------+-----------------+
-- |id   |person_id|name         |membership_start_date|membership_status|
-- +-----+---------+-------------+---------------------+-----------------+
-- |48Z7A|28819    |Joe Germuska |20160305             |gold             |
-- |48Z55|67318    |Jeremy Bowers|20160101             |gold             |
-- +-----+---------+-------------+---------------------+-----------------+

-- driver licence and plates
select * from drivers_license where plate_number like '%H42W%' and gender = 'male'
-- +------+---+------+---------+----------+------+------------+---------+---------+
-- |id    |age|height|eye_color|hair_color|gender|plate_number|car_make |car_model|
-- +------+---+------+---------+----------+------+------------+---------+---------+
-- |423327|30 |70    |brown    |brown     |male  |0H42W2      |Chevrolet|Spark LS |
-- |664760|21 |71    |black    |black     |male  |4H42WR      |Nissan   |Altima   |
-- +------+---+------+---------+----------+------+------------+---------+---------+

-- 2 suspects at the gym
select * from get_fit_now_check_in where check_in_date = '20180109' and membership_id like '48Z%' order by check_in_time;
-- +-------------+-------------+-------------+--------------+
-- |membership_id|check_in_date|check_in_time|check_out_time|
-- +-------------+-------------+-------------+--------------+
-- |48Z55        |20180109     |1530         |1700          |
-- |48Z7A        |20180109     |1600         |1730          |
-- +-------------+-------------+-------------+--------------+

-- Annabel at the gym 16:00 - 17:00
select *
from get_fit_now_check_in
where check_in_date = '20180109'
  and membership_id like (select id from get_fit_now_member where person_id = 16371);
-- +-------------+-------------+-------------+--------------+
-- |membership_id|check_in_date|check_in_time|check_out_time|
-- +-------------+-------------+-------------+--------------+
-- |90081        |20180109     |1600         |1700          |
-- +-------------+-------------+-------------+--------------+

-- the killer
select p.id,p.name,p.license_id,i.annual_income from person p join  income i on p.ssn = i.ssn where p.id in (67318, 28819);
-- +-----+-------------+----------+-------------+
-- |id   |name         |license_id|annual_income|
-- +-----+-------------+----------+-------------+
-- |67318|Jeremy Bowers|423327    |10500        |
-- +-----+-------------+----------+-------------+

select * from interview where person_id = 67318;
-- I was hired by a woman with a lot of money. I don't know her name but I know she's around 5'5" (65") or 5'7" (67").
-- She has red hair and she drives a Tesla Model S.
-- I know that she attended the SQL Symphony Concert 3 times in December 2017.

select p.name,fec.event_name,count(*) as concert_times
from drivers_license d
         join person p on d.id = p.license_id
         join income i on p.ssn = i.ssn
         join facebook_event_checkin fec on p.id = fec.person_id
where d.car_model = 'Model S'
  and d.car_make = 'Tesla'
  and d.gender = 'female'
  and d.hair_color = 'red'
group by  p.name,fec.event_name
having concert_times=3;

-- +----------------+--------------------+--------+
-- |name            |event_name          |count(*)|
-- +----------------+--------------------+--------+
-- |Miranda Priestly|SQL Symphony Concert|3       |
-- +----------------+--------------------+--------+

select p.name,i.annual_income
from drivers_license d
         join person p on d.id = p.license_id
         join income i on p.ssn = i.ssn
where d.car_model = 'Model S'
  and d.car_make = 'Tesla'
  and d.gender = 'female'
  and d.hair_color = 'red'
order by i.annual_income DESC limit 1
