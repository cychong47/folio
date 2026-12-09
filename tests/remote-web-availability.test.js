const fs = require('fs'), vm = require('vm'), assert = require('assert');
const swift = fs.readFileSync('folio/Services/RemoteWebPage.swift', 'utf8');
const js = swift.split('<script>')[1].split('</script>')[0];
const items = {};
const document = {getElementById(id) { return items[id] ||= {textContent:'',hidden:false,value:'',onclick:null}; }};
let online = false, requested = [];
const context = {crypto:require('crypto').webcrypto,location:{pathname:'/photostory/'}, document, sessionStorage:{getItem(){return ''},setItem(){}}, fetch:async url=>{requested.push(url);if(!online)throw new Error('offline');return {ok:true,json:async()=>({status:'ok'})}}, AbortController, setTimeout, clearTimeout, setInterval(){}, console, Date};
vm.createContext(context);vm.runInContext(js, context);
(async()=>{assert.equal(await vm.runInContext('health()',context), false);assert.match(items.connection.textContent,/unavailable/);online=true;assert.equal(await vm.runInContext('health()',context), true);assert.equal(items.connection.textContent,'Service available');assert.deepEqual(requested,['/photostory/api/health','/photostory/api/health']);console.log('Availability recovery passed');})().catch(e=>{console.error(e);process.exitCode=1});
