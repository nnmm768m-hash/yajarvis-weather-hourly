-- nnmm768m-hash: lightweight Open-Meteo weather for YaJarvis. GPL-3.0-or-later.
local LABEL='Москва'
local BASE='https://api.open-meteo.com/v1/forecast?'
local code={[0]='ясно',[1]='преимущественно ясно',[2]='переменная облачность',[3]='пасмурно',[45]='туман',[48]='изморозь и туман',[51]='морось',[53]='морось',[55]='сильная морось',[56]='ледяная морось',[57]='ледяная морось',[61]='дождь',[63]='дождь',[65]='сильный дождь',[66]='ледяной дождь',[67]='ледяной дождь',[68]='дождь со снегом',[69]='сильный дождь со снегом',[71]='небольшой снег',[73]='снег',[75]='сильный снег',[77]='снежная крупа',[80]='ливень',[81]='ливень',[82]='сильный ливень',[85]='снегопад',[86]='сильный снегопад',[95]='гроза',[96]='гроза с градом',[99]='гроза с градом'}
local rank={[0]=0,[1]=1,[2]=2,[3]=3,[45]=4,[48]=4,[51]=5,[53]=5,[55]=6,[56]=7,[57]=7,[61]=5,[63]=6,[65]=7,[66]=7,[67]=8,[68]=6,[69]=7,[71]=5,[73]=6,[75]=7,[77]=6,[80]=6,[81]=7,[82]=8,[85]=7,[86]=8,[95]=9,[96]=10,[99]=10}
local periods={morning={6,11,'утром'},afternoon={12,17,'днём'},evening={18,23,'вечером'},night={0,5,'ночью'}}
local dayLabels={today='сегодня',tomorrow='завтра',after_tomorrow='послезавтра'}
local function fmt(x) local n=math.floor(x+0.5);return (n>0 and '+' or '')..n end
local function range(a,b) if math.floor(a+0.5)==math.floor(b+0.5) then return fmt(a)..'°' end;return 'от '..fmt(a)..'° до '..fmt(b)..'°' end
local modelIds={['Автоматически']='best_match',['ECMWF IFS']='ecmwf_ifs',['DWD ICON']='icon_seamless',['NOAA GFS']='gfs_seamless'}
local function valid(lat,lon) return lat and lon and lat>=-90 and lat<=90 and lon>=-180 and lon<=180 end
local function trim(t) return (t or ''):match('^%s*(.-)%s*$') end
-- Alias restoration is for language, not an embedded location database.
local aliases={
 ['москве']='москва',['питере']='санкт-петербург',['питер']='санкт-петербург',['санкт петербурге']='санкт-петербург',['санкт петербург']='санкт-петербург',
 ['нижнем новгороде']='нижний новгород',['великом новгороде']='великий новгород',['старом осколе']='старый оскол',
 ['ростове на дону']='ростов-на-дону',['ростов на дону']='ростов-на-дону',['комсомольске на амуре']='комсомольск-на-амуре',
 ['комсомольск на амуре']='комсомольск-на-амуре',['йошкар оле']='йошкар-ола',['йошкар ола']='йошкар-ола',
 ['улан удэ']='улан-удэ',['южно сахалинске']='южно-сахалинск',['южно сахалинск']='южно-сахалинск',
 ['петропавловске камчатском']='петропавловск-камчатский',['петропавловск камчатский']='петропавловск-камчатский',
 ['нижнем тагиле']='нижний тагил',['набережных челнах']='набережные челны',['минеральных водах']='минеральные воды',
 ['казани']='казань',['твери']='тверь',['перми']='пермь',['рязани']='рязань',['астрахани']='астрахань',
 ['тюмени']='тюмень',['воркуте']='воркута',['вологде']='вологда',['чите']='чита',['уфе']='уфа',['самаре']='самара',
 ['пензе']='пенза',['воронеже']='воронеж',['сочи']='сочи',['анапе']='анапа',['балашихе']='балашиха',
 ['иванове']='иваново',['мурманске']='мурманск',['кемерове']='кемерово',['кирове']='киров',['красноярске']='красноярск',
 ['архангельске']='архангельск',['салехарде']='салехард',['владивостоке']='владивосток'
}
local function norm(x) return trim(jarvis.normalize(x or '')) end
local function ends(t,e) return #t>=#e and t:sub(-#e)==e end
local function stripkind(t)
  for _,prefix in ipairs({'городе ','город ','города ','деревне ','деревня ','деревни ','селе ','село ','села ','поселке ','посёлке ','поселок ','посёлок ','поселка ','станице ','станица ','хуторе ','хутор ','аула ','ауле ','аул ','пгт '}) do
    if t:sub(1,#prefix)==prefix then return trim(t:sub(#prefix+1)),prefix end
  end
  return t,nil
end
local regionAliases={['карелии']='карелия',['башкортостане']='башкортостан',['татарстане']='татарстан',['мордовии']='мордовия',['бурятии']='бурятия',['удмуртии']='удмуртия',['тюменская область']='тюмень',['республика татарстан']='татарстан',['республика карелия']='карелия',['республика башкортостан']='башкортостан',['якутия']='саха якутия',['республика саха']='саха якутия',['республика саха якутия']='саха якутия',['республика мордовия']='мордовия',['удмуртская республика']='удмуртия',['республика удмуртия']='удмуртия',['республика тыва']='тыва',['республика бурятия']='бурятия'}
local function region_normal(t)
  t=norm(t):gsub('^в%s+',''):gsub('^во%s+','')
  t=t:gsub('ской области$','ская область'):gsub('кой области$','кая область'):gsub('ной области$','ная область')
  t=t:gsub('ской область$','ская область'):gsub('ском крае$','ский край'):gsub('ского края$','ский край'):gsub('ном крае$','ный край'):gsub('ного края$','ный край')
  t=t:gsub('ском районе$','ский район'):gsub('ского района$','ский район'):gsub('ном районе$','ный район'):gsub('ного района$','ный район')
  t=t:gsub('республике ','республика '):gsub('республики ','республика ')
  return regionAliases[t] or t
end
local function region_match(row, originally)
  if not originally or originally=='' then return true end
  local wanted=region_normal(originally)
  for _,k in ipairs({'admin1','admin2','admin3','admin4','country'}) do
    if row[k] and region_normal(row[k])==wanted then return true end
  end
  return false
end
local function split_location(city)
  -- Tool input may contain commas; the local voice path receives normalized text.
  local n,q=city:match('^%s*([^,]+)%s*,%s*(.+)%s*$')
  if n then return trim(n),trim(q) end
  local t=norm(city); local words={};for w in t:gmatch('%S+') do words[#words+1]=w end
  local split=nil
  -- Explicit "в ... области" or a district/region after the settlement.
  for i=2,#words do
    if (words[i]=='в' or words[i]=='во' or words[i]=='республика' or words[i]=='республике') then
      split=i
      if words[i]=='в' or words[i]=='во' then
        local rest=trim(table.concat(words,' ',i+1))
        if rest~='' then return table.concat(words,' ',1,i-1),rest end
      else return table.concat(words,' ',1,i-1),table.concat(words,' ',i) end
    end
  end
  if #words>=3 and (words[#words]=='области' or words[#words]=='область' or words[#words]=='крае' or words[#words]=='край' or words[#words]=='края' or words[#words]=='районе' or words[#words]=='район' or words[#words]=='района' or words[#words]=='округе' or words[#words]=='округ') then
    return table.concat(words,' ',1,#words-2),table.concat(words,' ',#words-1)
  end
  return trim(city),nil
end
local function forms(name,inflected)
  local n=norm(name)
  if aliases[n] then local canonical=aliases[n];return canonical,{[norm(canonical)]=true} end
  local accepted={[n]=true}
  if inflected then
    -- Productive adjective patterns for many villages; names with irregular
    -- morphology remain supported by asking the user for the nominative.
    local first,rest=n:match('^(%S+)%s+(.+)$')
    if first then
      local after
      if ends(first,'ой') and (ends(rest,'е') or ends(rest,'и')) then after=first:sub(1,#first-#'ой')..'ая'
      elseif ends(first,'ей') and (ends(rest,'е') or ends(rest,'и')) then after=first:sub(1,#first-#'ей')..'яя'
      elseif ends(first,'ом') then after=first:sub(1,#first-#'ом')..'ый'
      elseif ends(first,'ем') then after=first:sub(1,#first-#'ем')..'ий' end
      if after then n=after..' '..rest;accepted[n]=true end
    end
  end
  if not inflected then return name,accepted end
  -- In "в селе/городе X" spoken prepositional forms usually change only the last name ending.
  -- Query short prefix once, require exact equality to one plausible restored name.
  local stem
  for _,ending in ipairs({'ах','ях','е','и','у','ю'}) do
    if ends(n,ending) and #n>#ending+3 then stem=n:sub(1,#n-#ending);break end
  end
  if not stem and (ends(n,'ом') or ends(n,'ем')) then stem=n:sub(1,#n-#'ом') end
  if not stem then return name,accepted end
  for _,suffix in ipairs({'','а','я','ь','й','о','е','и','ы','у','ю'}) do accepted[stem..suffix]=true end
  -- e.g. «в Зелёном» -> Зеленый (different names can share a stem; ambiguity is never guessed)
  if ends(n,'ом') or ends(n,'ем') then
    stem=n:sub(1,#n-#'ом')
    for _,suffix in ipairs({'ый','ой','ий','ое','ее'}) do accepted[stem..suffix]=true end
  end
  return stem,accepted
end
local translitMap={['а']='a',['б']='b',['в']='v',['г']='g',['д']='d',['е']='e',['ж']='zh',['з']='z',['и']='i',['й']='y',['к']='k',['л']='l',['м']='m',['н']='n',['о']='o',['п']='p',['р']='r',['с']='s',['т']='t',['у']='u',['ф']='f',['х']='kh',['ц']='ts',['ч']='ch',['ш']='sh',['щ']='shch',['ъ']='',['ы']='y',['ь']='',['э']='e',['ю']='yu',['я']='ya'}
local function translit(t)
  local out={};for _,n in utf8.codes(norm(t)) do local c=utf8.char(n);out[#out+1]=translitMap[c] or c end
  return table.concat(out)
end
-- Verified GeoNames record for a public city missing from Open-Meteo's current
-- Cyrillic search index. CC BY 4.0: https://www.geonames.org/524305/murmansk.html
local knownPlaces={['мурманск']={id=524305,name='Мурманск',latitude=68.96778,longitude=33.09922,feature_code='PPLA',country_code='RU',admin1='Мурманская область',timezone='Europe/Moscow'}}
local function rural(kind) return kind and (kind:find('деревн',1,true) or kind:find('сел',1,true) or kind:find('хутор',1,true) or kind:find('станиц',1,true) or kind:find('посел',1,true)) end
local function cache_get(key)
  if not jarvis.store then return nil end
  local ok,cache=pcall(jarvis.store.get,'geo-v2')
  if not ok or type(cache)~='table' then return nil end
  local v=cache[key];if type(v)~='table' then return nil end
  local now=jarvis.now and jarvis.now() or nil
  if now and v.saved and (now-v.saved>30.0*24*3600*1000 or now<v.saved) then return nil end
  return v.place
end
local function cache_put(key,place)
  if not jarvis.store then return end
  pcall(function()
    local cache=jarvis.store.get('geo-v2');if type(cache)~='table' then cache={} end
    local now=jarvis.now and jarvis.now() or 0
    local keys={}
    for k,v in pairs(cache) do if k~=key and type(v)=='table' then keys[#keys+1]={k=k,at=v.saved or 0} end end
    table.sort(keys,function(a,b)return a.at>b.at end)
    for i=64,#keys do cache[keys[i].k]=nil end
    cache[key]={place=place,saved=now};jarvis.store.set('geo-v2',cache)
  end)
end
local function query_places(name,country,qualifier)
  local u='https://geocoding-api.open-meteo.com/v1/search?count=100&language=ru&name='..jarvis.urlencode(name..(qualifier and qualifier~='' and ', '..qualifier or ''))
  if country and country~='' then u=u..'&countryCode='..country end
  local ok,r=pcall(jarvis.fetch,u,{timeout_ms=4000});assert(ok and r and r.ok,'Геокодер недоступен')
  local g=jarvis.json.decode(r.body);return g and g.results or {}
end
local function choose(rows,accepted,qual,country,kind)
  local exact,seen={},{}
  for _,x in ipairs(rows) do
    -- GeoNames P codes are populated places; exclude mountains, rivers, regions, abandoned settlements.
    local fc=tostring(x.feature_code or '')
    if (fc=='' or (fc:sub(1,1)=='P' and fc~='PPLQ' and fc~='PPLH')) and accepted[norm(x.name)] and region_match(x,qual) and (country=='' or not x.country_code or x.country_code==country) and valid(x.latitude,x.longitude) then
      local id=x.id or (tostring(x.latitude)..':'..tostring(x.longitude))
      if not seen[id] then exact[#exact+1]=x;seen[id]=true end
    end
  end
  if #exact==1 and #rows<100 then return exact[1],exact end
  -- Explicitly documented exception: an unqualified national capital name means the
  -- capital when no rural descriptor is spoken. All other duplicates are clarified.
  if #exact>1 and not qual and #rows<100 and not rural(kind) then
    local capital
    for _,x in ipairs(exact) do if x.feature_code=='PPLC' then if capital then capital=false;break end;capital=x end end
    if capital then return capital,exact end
  end
  return nil,exact
end
local function ambiguity(rows)
  local places,seen={},{}
  for _,x in ipairs(rows) do
    local region=x.admin1 or x.country or ''
    local district=x.admin2 or x.admin3 or ''
    local lab=(x.name or '')..(region~='' and ', '..region or '')..(district~='' and ', '..district or '')
    if not seen[lab] then seen[lab]=true;places[#places+1]=lab end
    if #places>=3 then break end
  end
  return 'Неоднозначное место. Уточните область, район или страну.'..(#places>0 and ' Например: '..table.concat(places,'; ')..'.' or '')
end
local function locate(city,country,inflected,kind)
  local s=jarvis.settings or {}
  local explicit=type(city)=='string' and trim(city)~=''
  if not explicit and (s.location_mode=='Координаты' or (not s.location_mode and s.latitude and s.longitude)) then
    local lat,lon=tonumber(s.latitude),tonumber(s.longitude);assert(valid(lat,lon),'Координаты неверны')
    return {lat=lat,lon=lon,label=(s.label and s.label~='') and s.label or LABEL,home=true},false
  end
  city=trim(explicit and city or s.city or LABEL);assert(city~='' and #city<=180,'Укажите название населённого пункта')
  local name,qual=split_location(city)
  name,kind=stripkind(name)
  if #name<2 then error('Место не найдено. Уточните название.') end
  country=(country or (not explicit and s.country) or ''):upper()
  -- Voice queries in Russian default to Russia, a spoken country/region may change it.
  -- Tool and saved city retain their explicit countryCode; no credentials stored.
  if country~='' and not country:match('^[A-Z][A-Z]$') then error('Укажите двухбуквенный код страны, например RU.') end
  local probe,accepted=forms(name,inflected)
  local key=norm(city)..'|'..country..'|'..(inflected and 'i' or 'n')
  local hit=cache_get(key)
  if not hit then
    local rows={}
    local q=qual and region_normal(qual) or nil
    local known=knownPlaces[norm(probe)]
    local candidate,exact
    if known and not rural(kind) and (country=='' or country=='RU') and region_match(known,qual) then candidate,exact=known,{known}
    else
      -- Open-Meteo supports exact admin1/country after a comma; a district
      -- requires local filtering among returned results, not an unfiltered guess.
      if q and not q:find('район',1,true) and not q:find('округ',1,true) then rows=query_places(probe,country,q) end
      candidate,exact=choose(rows,accepted,qual,country,kind)
      if #exact==0 then
        rows=query_places(probe,country,nil)
        candidate,exact=choose(rows,accepted,qual,country,kind)
      end
      -- Some GeoNames records are searchable only by their Latin primary name.
      -- Never resolve a fuzzy match; exact transliteration or no answer.
      if #exact==0 then
        local latin=translit(probe)
        if latin~=norm(probe) then
          local combined={}
          for form,_ in pairs(accepted) do combined[form]=true;combined[translit(form)]=true end
          rows=query_places(latin,country,q)
          candidate,exact=choose(rows,combined,qual,country,kind)
        end
      end
    end
    if not candidate then
      if #exact>1 or (#rows>=100 and #exact>0) then error(ambiguity(exact),0) end
      error('Место не найдено. Уточните название, область или район.',0)
    end
    hit={lat=candidate.latitude,lon=candidate.longitude,label=candidate.name or name,admin1=candidate.admin1,timezone=candidate.timezone,country=candidate.country_code}
    if #exact>1 or qual then
      if candidate.admin1 and norm(candidate.admin1)~=norm(hit.label) then hit.label=hit.label..', '..candidate.admin1 end
    end
    cache_put(key,hit)
  end
  if not explicit then hit={lat=hit.lat,lon=hit.lon,label=(s.label and s.label~='') and s.label or hit.label,timezone=hit.timezone,country=hit.country,home=true} end
  return hit,explicit
end
local ruOffsets={['Europe/Kaliningrad']=2,['Europe/Moscow']=3,['Europe/Kirov']=3,['Europe/Volgograd']=3,['Europe/Astrakhan']=4,['Europe/Saratov']=4,['Europe/Samara']=4,['Europe/Ulyanovsk']=4,['Asia/Yekaterinburg']=5,['Asia/Omsk']=6,['Asia/Novosibirsk']=7,['Asia/Barnaul']=7,['Asia/Tomsk']=7,['Asia/Novokuznetsk']=7,['Asia/Krasnoyarsk']=7,['Asia/Irkutsk']=8,['Asia/Chita']=9,['Asia/Yakutsk']=9,['Asia/Khandyga']=9,['Asia/Vladivostok']=10,['Asia/Ust-Nera']=10,['Asia/Magadan']=11,['Asia/Sakhalin']=11,['Asia/Srednekolymsk']=11,['Asia/Kamchatka']=12,['Asia/Anadyr']=12}
local function met_offset(place,s)
  if place.timezone and ruOffsets[place.timezone] then return ruOffsets[place.timezone] end
  if not place.home then error('MET: часовой пояс населённого пункта неизвестен. Выберите Open-Meteo.',0) end
  local v=tonumber(s.met_utc_offset);assert(v and v>=-12 and v<=14 and v*4==math.floor(v*4),'MET: укажите UTC-смещение домашней точки от -12 до +14 часов.')
  return v
end
local function leap(y) return y%4==0 and (y%100~=0 or y%400==0) end
local function mdays(y,m) return ({31,leap(y) and 29 or 28,31,30,31,30,31,31,30,31,30,31})[m] end
local function iso_shift(t,offset)
  local y,m,d,h,min=t:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)T(%d%d):(%d%d)')
  if not y then return nil end
  y,m,d,h,min=tonumber(y),tonumber(m),tonumber(d),tonumber(h),tonumber(min)
  min=h*60+min+math.floor(offset*60);local delta=math.floor(min/1440);min=min-delta*1440
  d=d+delta
  while d<1 do m=m-1;if m<1 then m=12;y=y-1 end;d=d+mdays(y,m) end
  while d>mdays(y,m) do d=d-mdays(y,m);m=m+1;if m>12 then m=1;y=y+1 end end
  return string.format('%04d-%02d-%02dT%02d:%02d',y,m,d,math.floor(min/60),min%60)
end
local function utc_from_millis(ms)
  if type(ms)~='number' then return nil end
  local min=math.floor(ms/60000);local d=math.floor(min/1440);min=min-d*1440
  local y=1970
  while d<0 do y=y-1;d=d+(leap(y) and 366 or 365) end
  while d>=(leap(y) and 366 or 365) do d=d-(leap(y) and 366 or 365);y=y+1 end
  local m=1
  while d>=mdays(y,m) do d=d-mdays(y,m);m=m+1 end
  return string.format('%04d-%02d-%02dT%02d:%02d',y,m,d+1,math.floor(min/60),min%60)
end
local function met_code(symbol)
  local s=(symbol or ''):gsub('_day$',''):gsub('_night$',''):gsub('_polartwilight$','')
  if s=='' then return nil elseif s:find('thunder',1,true) then return 95 elseif s:find('sleet',1,true) then return s:find('heavy',1,true) and 69 or 68 elseif s:find('snow',1,true) then return s:find('heavy',1,true) and 75 or 73 elseif s:find('rain',1,true) then return s:find('heavy',1,true) and 65 or 61 elseif s=='fog' then return 45 elseif s=='cloudy' then return 3 elseif s=='partlycloudy' then return 2 elseif s=='fair' then return 1 elseif s=='clearsky' then return 0 end
end
local metCache
local function met_retrieve(place,s)
  local c=trim(s.met_contact or '')
  -- API requires an identifying public contact. Never invent an email; no key is sent.
  if c=='' or #c>180 or c:find('[\r\n]') or not (c:match('^https://[%w%-%.]+') or c:match('^[%w%._%+%-]+@[%w%.%-]+%.[%w]+$')) then
    error('MET: задайте действительный контакт проекта HTTPS или email в настройках. Это требование сервиса.',0)
  end
  local offset=met_offset(place,s)
  local key=string.format('%.4f:%.4f',place.lat,place.lon)
  local now=jarvis.now and jarvis.now() or nil
  local raw
  if metCache and now and metCache.key==key and now>=metCache.at and now-metCache.at<60*60*1000 then raw=metCache.data
  else
    local u='https://api.met.no/weatherapi/locationforecast/2.0/compact?lat='..string.format('%.4f',place.lat)..'&lon='..string.format('%.4f',place.lon)
    local r=jarvis.fetch(u,{timeout_ms=6500,headers={['User-Agent']='nnmm768m-hash/weather-hourly-0.1.2 ('..c..')',['Accept']='application/json'}});assert(r and r.ok,'MET Norway недоступен')
    raw=jarvis.json.decode(r.body)
    assert(raw and raw.properties and raw.properties.timeseries and raw.properties.timeseries[1],'MET Norway: нет данных')
    if now then metCache={key=key,at=now,data=raw} end
  end
  local h={time={},temperature_2m={},weather_code={},precipitation_probability={}}
  local first,chosen
  local localNow=now and iso_shift(utc_from_millis(now),offset) or nil
  for _,entry in ipairs(raw.properties.timeseries) do
    local time=iso_shift(entry.time or '',offset);local x=entry.data or {};local details=x.instant and x.instant.details or {}
    local sym=(x.next_1_hours and x.next_1_hours.summary and x.next_1_hours.summary.symbol_code) or (x.next_6_hours and x.next_6_hours.summary and x.next_6_hours.summary.symbol_code)
    if time and type(details.air_temperature)=='number' then
      local i=#h.time+1
      h.time[i]=time;h.temperature_2m[i]=details.air_temperature;h.weather_code[i]=met_code(sym)
      local point={time=time,temperature_2m=details.air_temperature,wind_speed_10m=details.wind_speed,weather_code=met_code(sym)}
      if not first then first=point end
      if localNow and time:sub(1,13)>=localNow:sub(1,13) and not chosen then chosen=point end
    end
  end
  assert(first,'MET Norway: нет температуры')
  return {hourly=h,current=chosen or first,met=true,today=(localNow or first.time):sub(1,10)}
end
local function retrieve(place)
  local s=jarvis.settings or {}
  local src=s.source or 'Автоматически'
  if src=='MET Norway (Yr)' then return met_retrieve(place,s) end
  local model=modelIds[src] or 'best_match'
  local url=BASE..'latitude='..place.lat..'&longitude='..place.lon..'&models='..model..'&timezone=auto&forecast_days=4&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m&hourly=temperature_2m,weather_code,precipitation_probability&wind_speed_unit=ms'
  local r=jarvis.fetch(url,{timeout_ms=6500});assert(r and r.ok,'Open-Meteo не ответил')
  local d=jarvis.json.decode(r.body);assert(d and d.current and d.hourly and type(d.hourly.time)=='table','нет данных о погоде');return d
end
local function part(d,day,period)
  local p=periods[period];local offset=({today=0,tomorrow=1,after_tomorrow=2})[day]
  assert(p and offset,'неверный период')
  -- «ночь» — следующая за вечером ночь; даты из ответа в местном часовом поясе.
  if period=='night' then offset=offset+1 end
  local h=d.hourly;local dates,prev={},nil;if d.today then dates[1]=d.today;prev=d.today end;for _,t in ipairs(h.time) do local date=t:sub(1,10);if date~=prev and (not d.today or date>=d.today) then dates[#dates+1]=date;prev=date end end;local date=dates[offset+1];if not date then return p[3]..' нет данных' end
  local low,high,worst,prob=nil,nil,nil,0
  for i,t in ipairs(h.time) do
    local hr=tonumber(t:sub(12,13));local temp=h.temperature_2m[i]
    if t:sub(1,10)==date and hr and hr>=p[1] and hr<=p[2] and type(temp)=='number' then
      low=low and math.min(low,temp) or temp; high=high and math.max(high,temp) or temp
      local w=h.weather_code[i];if w~=nil and (worst==nil or (rank[w] or 0)>(rank[worst] or 0)) then worst=w end
      prob=math.max(prob,tonumber((h.precipitation_probability or {})[i]) or 0)
    end
  end
  if not low then return p[3]..' нет данных' end;return p[3]..' '..range(low,high)..', '..(code[worst] or 'нет данных об облачности')..(prob>=40 and ', осадки '..math.floor(prob+0.5)..'%' or '')
end
local function answer(day,period,city,country,inflected,kind)
  if not dayLabels[day] then day='today' end
  local ok, result=pcall(function()
    local place,explicit=locate(city,country,inflected,kind)
    local s=jarvis.settings or {}
    local label=(s.say_place~=false or explicit) and place.label or ''
    local prefix=label~='' and label..', ' or ''
    local dayWord=dayLabels[day]
    if prefix=='' then dayWord=({today='Сегодня',tomorrow='Завтра',after_tomorrow='Послезавтра'})[day] end
    local d=retrieve(place)
    if period=='now' then
      local c=d.current;assert(type(c.temperature_2m)=='number','нет текущих данных')
      if d.met then return (label~='' and label..': ' or '')..'Прогноз MET Norway на '..c.time:sub(12,16)..': '..fmt(c.temperature_2m)..'°, '..(code[c.weather_code] or 'состояние не определено')..(type(c.wind_speed_10m)=='number' and ', ветер '..math.floor(c.wind_speed_10m+0.5)..' м/с' or '')..'.' end
      return (label~='' and label..': сейчас ' or 'Сейчас ')..fmt(c.temperature_2m)..'°, '..(code[c.weather_code] or 'состояние не определено')..', ощущается как '..fmt(c.apparent_temperature or c.temperature_2m)..'°, ветер '..math.floor((c.wind_speed_10m or 0)+0.5)..' м/с.'
    elseif periods[period] then return prefix..dayWord..' '..part(d,day,period)..'.'
    else
      local out={};for _,p in ipairs({'morning','afternoon','evening','night'}) do out[#out+1]=part(d,day,p) end
      return prefix..dayWord..': '..table.concat(out,'; ')..'.'
    end
  end)
  if not ok then
    local msg=tostring(result)
    if msg:find('Неоднозначное место',1,true) or msg:find('Место не найдено',1,true) or msg:find('MET:',1,true) then return (msg:gsub('^.-:%d+: ','')) end
    if msg:find('Геокодер недоступен',1,true) then return 'Поиск населённого пункта сейчас недоступен. Попробуйте позже.' end
    if (jarvis.settings or {}).source=='MET Norway (Yr)' then return 'Не удалось получить прогноз MET Norway. Попробуйте позже.' end
    return 'Не удалось получить прогноз Open-Meteo. Попробуйте позже.'
  end
  return result
end
local countryNames={['россия']='RU',['россии']='RU',['германия']='DE',['германии']='DE',['франция']='FR',['франции']='FR',['беларусь']='BY',['беларуси']='BY',['белоруссия']='BY',['казахстан']='KZ',['казахстане']='KZ',['китай']='CN',['китае']='CN',['япония']='JP',['японии']='JP',['сша']='US',['англия']='GB',['англии']='GB',['великобритания']='GB',['великобритании']='GB',['турция']='TR',['турции']='TR'}
local temporal={['сегодня']='today',['завтра']='tomorrow',['послезавтра']='after_tomorrow'}
local periodsWords={['утром']='morning',['утро']='morning',['вечером']='evening',['вечер']='evening',['ночью']='night',['ночь']='night',['днем']='afternoon',['днём']='afternoon',['день']='afternoon',['сутки']='summary',['сейчас']='now',['текущая']='now'}
local filler={['пожалуйста']=true,['будет']=true,['ожидается']=true,['какая']=true,['какую']=true,['какие']=true,['сколько']=true,['градусов']=true,['градуса']=true,['градус']=true,['температура']=true,['температуру']=true,['погода']=true,['погоду']=true,['погодой']=true,['погоды']=true,['прогноз']=true,['покажи']=true,['скажи']=true,['расскажи']=true,['узнай']=true,['что']=true,['с']=true,['на улице']=true}
local function parse(input)
  local t=norm(input):gsub('^джарвис%s+',''):gsub('^jarvis%s+','')
  local weather=t:find('погод',1,true) or t:find('температур',1,true) or t:find('градусов',1,true) or t:find('градуса',1,true)
  if not weather then return end
  if t:find('почему',1,true) or t:find('источник',1,true) or t:find('откуда',1,true) or t:find('точност',1,true) or t:find('как устроен',1,true) or t:find('сравни',1,true) or t:find('объясни',1,true) then return end
  if not (t:match('^какая ') or t:match('^какую ') or t:match('^погод') or t:match('^что ') or t:match('^сколько ') or t:match('^температур') or t:match('^скажи ') or t:match('^расскажи ') or t:match('^покажи ') or t:match('^какие ') or t:match('^прогноз ') or t:match('^узнай ')) then return end
  t=t:gsub('на улице','')
  local words={};for w in t:gmatch('%S+') do words[#words+1]=w end
  local cityParts,day,p,spokenDay={},'today',nil,false
  local inflected=false;local started=false;local country
  for i,w in ipairs(words) do
    if temporal[w] then day=temporal[w];spokenDay=true
    elseif periodsWords[w] then p=periodsWords[w]
    elseif (w=='на' or w=='к' or w=='в') and (temporal[words[i+1]] or periodsWords[words[i+1]]) then
    elseif not started and (w=='в' or w=='во' or w=='по' or w=='на') then
      started=true;inflected=true
    elseif not started and filler[w] then
    elseif filler[w] and #cityParts==0 then
    elseif (w=='пожалуйста' or w=='будет' or w=='ожидается') then
    elseif w=='и' then return -- compound actions are left to conversation
    else
      started=true;cityParts[#cityParts+1]=w
    end
  end
  local city=trim(table.concat(cityParts,' '))
  if city~='' then
    local last=cityParts[#cityParts]
    -- A suffix country name can constrain a place; never update the home country.
    if #cityParts>1 and countryNames[last] then
      country=countryNames[last];cityParts[#cityParts]=nil
      if cityParts[#cityParts]=='в' or cityParts[#cityParts]=='во' then cityParts[#cityParts]=nil end
      city=trim(table.concat(cityParts,' '))
    else country='RU' end
  end
  if not p then p=(spokenDay and 'summary' or 'now') end
  return day,p,city~='' and city or nil,country,inflected
end
return {
  init=function() jarvis.status('Open-Meteo: почасовой прогноз') end,
  configure=function() jarvis.status('Open-Meteo: почасовой прогноз') end,
  command=function(t) if jarvis.settings and jarvis.settings.fast==false then return end;local d,p,city,country,inflected=parse(t);if d then return answer(d,p,city,country,inflected) end end,
  tools={{name='nnmm_get_weather',description='Настоящий прогноз выбранного погодного сервиса. По умолчанию домашняя точка; для другого населённого пункта передай city в именительном падеже, можно через запятую область или район; country — двухбуквенный код страны. Не меняет домашнюю точку. Для погоды сегодня или завтра используй summary; для утра morning, дня afternoon, вечера evening, ночи night; для текущей now. Не выдумывай градусы.',parameters={type='object',properties={day={type='string',enum={'today','tomorrow','after_tomorrow'}},period={type='string',enum={'now','summary','morning','afternoon','evening','night'}},city={type='string'},country={type='string'}}},handler=function(a) return answer(a.day or 'today',a.period or 'now',a.city,a.country) end}}
}
