const {lua,lauxlib,lualib,to_luastring,to_jsstring}=require('fengari');
const fs=require('fs');const L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
const code=fs.readFileSync('main.lua','utf8');
lua.lua_pushjsfunction(L,L=>{const s=(lua.lua_tostring(L,1)?to_jsstring(lua.lua_tostring(L,1)):'').toLowerCase().replace(/ё/g,'е').replace(/[^\p{L}\p{N}]+/gu,' ').trim();lua.lua_pushstring(L,to_luastring(s));return 1});lua.lua_setglobal(L,to_luastring('__norm'));
const fixture=String.raw`jarvis={settings={location_mode='Координаты',label='Дом',latitude='55.75',longitude='37.62',fast=true},normalize=__norm,status=function()end,urlencode=function(s)return s end,now=function()return 1798293600000 end}
local dataCache={}
jarvis.store={get=function(k)return dataCache[k] end,set=function(k,v)dataCache[k]=v end}
DATA={current={temperature_2m=1,apparent_temperature=-1,weather_code=3,wind_speed_10m=2},hourly={time={},temperature_2m={},weather_code={},precipitation_probability={}}}
for d=0,3 do for h=0,23 do local i=d*24+h+1; DATA.hourly.time[i]=string.format('2026-12-%02dT%02d:00',26+d,h); DATA.hourly.temperature_2m[i]=d*10+h; DATA.hourly.weather_code[i]=3; DATA.hourly.precipitation_probability[i]=10 end end
local function g(id,name,lat,lon,reg,dist,cc,fc,tz) return {id=id,name=name,latitude=lat,longitude=lon,admin1=reg,admin2=dist,country_code=cc,feature_code=fc or 'PPL',timezone=tz or 'Europe/Moscow'} end
local places={
 g(1,'Москва',55.7,37.6,'Москва','','RU','PPLC'),
 g(2,'Москва',56.7,35.6,'Тверская область','','RU'),
 g(3,'Мурманск',69.0,33.1,'Мурманская область','','RU','PPLA'),
 g(4,'Териберка',69.1,35.1,'Мурманская область','','RU'),
 g(5,'Териберская',68.9,35.2,'Мурманская область','','RU'),
 g(6,'Ивановка',50.0,128.0,'Амурская область','Ивановский район','RU','PPL','Asia/Yakutsk'),
 g(7,'Ивановка',51.0,129.0,'Амурская область','Зейский район','RU','PPL','Asia/Yakutsk'),
 g(8,'Ивановка',55.0,32.1,'Смоленская область','','RU'),
 g(9,'Ключи',56.3,160.8,'Камчатский край','','RU','PPL','Asia/Kamchatka'),
 g(10,'Ключи',54.0,79.0,'Алтайский край','','RU','PPL','Asia/Barnaul'),
 g(11,'Санкт-Петербург',59.9,30.3,'Санкт-Петербург','','RU','PPLA'),
 g(12,'Нижний Новгород',56.3,44.0,'Нижегородская область','','RU','PPLA'),
 g(13,'Париж',48.8,2.3,'Иль-де-Франс','','FR','PPLC','Europe/Paris'),
 g(14,'Парижское',54.0,22.0,'Калининградская область','','RU'),
 g(15,'Кижи',62.0,35.2,'Карелия','','RU'),
 g(16,'Кижинга',51.0,109.0,'Бурятия','','RU'),
 g(17,'Оймякон',63.4,142.8,'Саха (Якутия)','','RU','PPL','Asia/Magadan'),
 g(18,'Оймяконское Нагорье',63.5,143.0,'Саха (Якутия)','','RU','UPLD'),
 g(19,'Красная Поляна',43.7,40.2,'Краснодарский край','','RU'),
}
local calls={geo=0,forecast=0,met=0}
local lastGeo,lastForecast=nil,nil
local met={properties={timeseries={}}}
-- 2026-12-26 21 UTC is next day midnight in Moscow.
for d=26,30 do for h=0,23 do local i=#met.properties.timeseries+1; met.properties.timeseries[i]={time=string.format('2026-12-%02dT%02d:00:00Z',d,h),data={instant={details={air_temperature=h,wind_speed=2}},next_1_hours={summary={symbol_code='partlycloudy_day'}}}} end end
local function request(url,opt)
  if url:find('geocoding-api',1,true) then
    calls.geo=calls.geo+1;lastGeo=url
    local name=url:match('name=([^&]+)') or '';local probe,region=name:match('^(.-), (.+)$');probe=probe or name
    local cc=url:match('countryCode=([A-Z][A-Z])')
    local rows={}
    for _,x in ipairs(places) do if __norm(x.name):find(__norm(probe),1,true)==1 and (not cc or x.country_code==cc) and (not region or __norm(x.admin1)==__norm(region) or __norm(x.country)==__norm(region)) then rows[#rows+1]=x end end
    return {ok=true,body=rows}
  elseif url:find('api.met.no',1,true) then
    calls.met=calls.met+1;assert(opt.headers['User-Agent']:find('https://example.org',1,true));assert(opt.timeout_ms<=7000)
    return {ok=true,body=met}
  else calls.forecast=calls.forecast+1;lastForecast=url;assert(url:find('hourly=',1,true));return {ok=true,body=DATA} end
end
jarvis.fetch=request;jarvis.json={decode=function(x)return type(x)=='table' and (x[1] and {results=x} or x) or DATA end}
local plugin=(function()`+"\n"+code+"\n"+String.raw`end)()
local function contains(s,v) assert(type(s)=='string' and s:find(v,1,true),v..' <= '..tostring(s)) end
local function q(s,v) local result=plugin.command(s);contains(result,v) end
q('какая погода сейчас','сейчас +1°')
q('погода сегодня','утром от +6° до +11°')
q('погода завтра','днём от +22° до +27°')
q('погода на вечер','вечером от +18° до +23°')
q('погода завтра утром','утром от +16° до +21°')
q('погода на ночь','ночью от +10° до +15°')
q('погода послезавтра ночью','ночью от +30° до +35°')
assert(plugin.command('почему погода меняется')==nil)
assert(plugin.command('погода в Москве и расскажи анекдот')==nil)
jarvis.settings.fast=false;assert(plugin.command('погода сегодня')==nil);jarvis.settings.fast=true
jarvis.settings.say_place=false;assert(plugin.command('погода сегодня'):find('Сегодня:',1,true)==1)
for _,pair in ipairs({{'Автоматически','best_match'},{'ECMWF IFS','ecmwf_ifs'},{'DWD ICON','icon_seamless'},{'NOAA GFS','gfs_seamless'}}) do
 jarvis.settings.source=pair[1];q('погода сейчас','Сейчас +1°');contains(lastForecast,'models='..pair[2])
end
jarvis.settings.source='Автоматически'
q('Джарвис, какая погода в Мурманске завтра утром','Мурманск, завтра утром')
q('погода в деревне Териберке вечером','Териберка, сегодня вечером')
q('погода в Москве','Москва: сейчас')
q('погода в Санкт-Петербурге','Санкт-Петербург: сейчас')
q('погода в Нижнем Новгороде','Нижний Новгород: сейчас')
q('погода в Красной Поляне Краснодарского края','Красная Поляна')
q('погода в Ключах Камчатского края завтра','Ключи, Камчатский край, завтра')
q('погода в Оймяконе','Оймякон: сейчас')
q('погода в Кижах в Карелии','Кижи, Карелия: сейчас')
q('погода в Париже во Франции','Париж: сейчас')
local before=calls.forecast
q('погода в Ивановке','Неоднозначное место')
q('погода в Ивановке Амурской области','Неоднозначное место')
assert(calls.forecast==before,'ambiguous search must not call forecast')
q('погода в Ивановке Зейского района','Ивановка, Амурская область')
before=calls.forecast;q('погода в Париже','Место не найдено');assert(calls.forecast==before,'no fuzzy substitution')
local ng=calls.geo;q('погода в Мурманске сегодня','Мурманск');assert(calls.geo==ng,'cache hit')
contains(plugin.tools[1].handler({city='Ключи, Камчатский край',country='RU',day='tomorrow',period='evening'}),'Ключи')
assert(jarvis.settings.location_mode=='Координаты' and jarvis.settings.latitude=='55.75')
q('погода сейчас','Сейчас +1°')
jarvis.fetch=function() return {ok=false} end;q('погода сейчас','Не удалось');jarvis.fetch=request
jarvis.settings.source='MET Norway (Yr)'
before=calls.met;q('погода сейчас','MET: задайте');assert(calls.met==before)
jarvis.settings.met_contact='https://example.org';jarvis.settings.met_utc_offset='3'
q('погода сейчас','Прогноз MET Norway');assert(calls.met==before+1)
q('погода завтра утром','Завтра утром');assert(calls.met==before+1,'MET cache')
q('погода в Оймяконе завтра вечером','Оймякон');assert(calls.met==before+2)
q('погода в Париже во Франции','MET: часовой пояс')
return 'PASS: 39 grouped scenarios (7 home periods, 4 model choices, named places, morphology/ambiguity, cache and MET)'
`;
let res=lauxlib.luaL_dostring(L,to_luastring(fixture));if(res!==lua.LUA_OK){console.error(to_jsstring(lua.lua_tostring(L,-1)));process.exit(1)}console.log(to_jsstring(lua.lua_tostring(L,-1)));
