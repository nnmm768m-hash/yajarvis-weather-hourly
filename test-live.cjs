// Optional test against official APIs, public test locations only.
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=require('fengari');
const fs=require('fs'), cp=require('child_process');
const L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
const str=(L,i)=>lua.lua_tostring(L,i)?to_jsstring(lua.lua_tostring(L,i)):'';
const set=(n,f)=>{lua.lua_pushjsfunction(L,f);lua.lua_setglobal(L,to_luastring(n));};
function push(L,x){
 if(x===null||x===undefined){lua.lua_pushnil(L)}
 else if(typeof x==='number'){lua.lua_pushnumber(L,x)}
 else if(typeof x==='boolean'){lua.lua_pushboolean(L,x)}
 else if(typeof x==='string'){lua.lua_pushstring(L,to_luastring(x))}
 else if(Array.isArray(x)){lua.lua_createtable(L,x.length,0);x.forEach((v,i)=>{push(L,v);lua.lua_rawseti(L,-2,i+1)})}
 else{lua.lua_createtable(L,0,Object.keys(x).length);for(const [k,v] of Object.entries(x)){push(L,v);lua.lua_setfield(L,-2,to_luastring(k))}}
}
set('__norm',L=>{push(L,str(L,1).toLowerCase().replace(/ё/g,'е').replace(/[^\p{L}\p{N}]+/gu,' ').trim());return 1});
set('__enc',L=>{push(L,encodeURIComponent(str(L,1)));return 1});
set('__now',L=>{push(L,Date.now());return 1});
set('__decode',L=>{push(L,JSON.parse(str(L,1)));return 1});
set('__fetch',L=>{
 const url=str(L,1),host=new URL(url).hostname;
 if(!['api.open-meteo.com','geocoding-api.open-meteo.com','api.met.no'].includes(host)) throw Error('unexpected host');
 const args=['--fail','--silent','--show-error','--max-time','8'];
 if(host==='api.met.no'){const c=process.env.MET_CONTACT;if(!c)throw Error('MET_CONTACT required');args.push('-A','nnmm768m-hash/weather-hourly-0.1.2 ('+c+')','-H','Accept: application/json')}
 args.push(url);
 const start=Date.now();
 const body=cp.execFileSync('curl.exe',args,{encoding:'utf8',maxBuffer:1024*1024});
 console.log('API',host,Date.now()-start+' ms',Buffer.byteLength(body)+' bytes');
 push(L,{ok:true,body});return 1;
});
const code=fs.readFileSync('main.lua','utf8');
const metContact=process.env.MET_CONTACT||'';
const fixture="jarvis={settings={location_mode='Координаты',label='Тест',latitude='55.75',longitude='37.62',fast=true,source='Автоматически',met_contact="+JSON.stringify(metContact)+",met_utc_offset='3'},normalize=__norm,urlencode=__enc,now=__now,status=function()end,json={decode=__decode},fetch=__fetch};local cache={};jarvis.store={get=function(k)return cache[k]end,set=function(k,v)cache[k]=v end}\nlocal plugin=(function()\n"+code+"\nend)()\nlocal function q(input,expected) local result=plugin.command(input);print(input..' => '..tostring(result));assert(result and result:find(expected,1,true) and not result:find('Не удалось',1,true),expected) end\nq('погода в Териберке','Териберка'); q('погода в Ключах Камчатского края завтра','Ключи'); q('погода в Ивановке Амурской области','Неоднозначное место'); q('погода в Оймяконе','Оймякон'); q('погода в Мурманске завтра утром','Мурманск'); q('погода сейчас','сейчас');\n"+(metContact?"jarvis.settings.source='MET Norway (Yr)';q('погода сейчас','Прогноз MET Norway');q('погода в Оймяконе завтра вечером','Оймякон');\n":"")+"\nreturn 'LIVE PASS'";
const res=lauxlib.luaL_dostring(L,to_luastring(fixture));if(res!==lua.LUA_OK){console.error(to_jsstring(lua.lua_tostring(L,-1)));process.exit(1)}console.log(to_jsstring(lua.lua_tostring(L,-1)));
