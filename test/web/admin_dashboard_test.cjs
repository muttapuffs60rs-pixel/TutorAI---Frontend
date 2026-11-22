const {test}=require('node:test');
const assert=require('node:assert/strict');
const vm=require('node:vm');
const fs=require('node:fs');
const path=require('node:path');
function setup(responses) {
 const nodes={},calls=[];
 function node(){return {value:'',hidden:false,textContent:'',children:[],handlers:{},append(x){this.children.push(x)},replaceChildren(){this.children=[]},addEventListener(k,fn){this.handlers[k]=fn}}}
 const document={getElementById(id){return nodes[id]??=node()},createElement:node};
 const fetch=async(url,options)=>{calls.push({url,options});return responses.shift()};
 vm.runInNewContext(fs.readFileSync(path.join(__dirname,'../../web/admin.js'),'utf8'),{document,fetch,Date,Error,TypeError});
 document.getElementById('days').value='30';document.getElementById('email').value=' owner@example.com ';document.getElementById('password').value=' secret ';
 return {nodes,calls,async login(){nodes.login.handlers.submit({preventDefault(){}});await new Promise(setImmediate);}};
}
const ok=data=>({ok:true,status:200,json:async()=>data});
test('authenticated report uses memory token, preserves password, renders safe text',async()=>{
 const s=setup([ok({access_token:'synthetic'}),ok([{day:'<img onerror=alert(1)>',views:4,visitors:3,new_visitors:2,returning_visitors:1,registrations:1,paid_subscribers:0,subscription_payments:0}])]);
 await s.login();assert.equal(JSON.parse(s.calls[0].options.body).password,' secret ');
 assert.equal(s.calls[1].options.headers.Authorization,'Bearer synthetic');
 assert.equal(s.nodes.rows.children[0].children[0].textContent,'<img onerror=alert(1)>');
 assert.equal(s.nodes.dashboard.hidden,false);assert.equal(s.nodes.password.value,'');
});
test('non-admin denial reveals no dashboard or retained password',async()=>{
 const s=setup([ok({access_token:'synthetic'}),{ok:false,status:403}]);await s.login();
 assert.equal(s.nodes.dashboard.hidden,true);assert.equal(s.nodes.rows.children.length,0);
 assert.match(s.nodes.status.textContent,/does not have dashboard access/);assert.equal(s.nodes.password.value,'');
});
test('expired session clears visible data and requires sign in',async()=>{
 const s=setup([ok({access_token:'synthetic'}),{ok:false,status:401}]);await s.login();
 assert.equal(s.nodes.dashboard.hidden,true);assert.equal(s.nodes.login.hidden,false);assert.match(s.nodes.status.textContent,/sign in again/);
});

