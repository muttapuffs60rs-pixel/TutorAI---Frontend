'use strict';
(() => {
  const base = 'https://xhloiwzkoswtdmgwfoil.supabase.co';
  const key = 'sb_publishable_xGuRAr3G-0Z4UF4FfNHbgQ_CUIhdwTt';
  const el = id => document.getElementById(id);
  let token = null, busy = false;
  const fields = ['day','views','visitors','new_visitors','returning_visitors','registrations','paid_subscribers','subscription_payments'];
  function reset() {
    token = null; el('dashboard').hidden = true; el('logout').hidden = true;
    el('login').hidden = false; el('password').value = '';
    el('rows').replaceChildren(); el('cards').replaceChildren();
  }
  async function request(path, body, auth = token) {
    const response = await fetch(base + path, {
      method:'POST', cache:'no-store', headers:{apikey:key,'Content-Type':'application/json',...(auth ? {Authorization:'Bearer '+auth} : {})}, body:JSON.stringify(body)
    });
    if (!response.ok) {
      if (response.status === 401) { reset(); throw Error('Please sign in again.'); }
      if (response.status === 403) throw Error('This account does not have dashboard access.');
      throw Error('Unable to load the dashboard. Check your sign-in details or try again shortly.');
    }
    return response.status === 204 ? null : response.json();
  }
  function render(rows) {
    el('rows').replaceChildren(); el('cards').replaceChildren();
    for (const row of rows) {
      const tr = document.createElement('tr');
      for (const field of fields) { const td = document.createElement('td'); td.textContent = String(row[field]); tr.append(td); }
      el('rows').append(tr);
    }
    const today = rows[0] || {};
    for (const [label,field] of [['New visitors','new_visitors'],['Returning visitors','returning_visitors'],['Registrations','registrations'],['Paid subscribers','paid_subscribers']]) {
      const card = document.createElement('div'); card.className = 'card'; card.textContent = label;
      const value = document.createElement('strong'); value.textContent = String(today[field] ?? 0); card.append(value); el('cards').append(card);
    }
    el('updated').textContent = 'Updated '+new Date().toLocaleString('en-IN',{timeZone:'Asia/Kolkata'})+' IST';
    el('dashboard').hidden = false; el('login').hidden = true; el('logout').hidden = false;
  }
  async function guarded(action) {
    if (busy) return; busy = true; el('status').textContent = 'Loading…';
    for (const id of ['signin','refresh','days','logout']) el(id).disabled = true;
    try { await action(); el('status').textContent = ''; }
    catch (error) { el('status').textContent = error instanceof TypeError ? 'Connection failed. Please try again.' : error.message; }
    finally { busy = false; for (const id of ['signin','refresh','days','logout']) el(id).disabled = false; }
  }
  async function load() { render(await request('/rest/v1/rpc/admin_daily_metrics',{days:Number(el('days').value)})); }
  el('login').addEventListener('submit', event => {
    event.preventDefault(); guarded(async () => {
      const session = await request('/auth/v1/token?grant_type=password',{email:el('email').value.trim(),password:el('password').value},null);
      token = session.access_token; el('password').value = '';
      try { await load(); } catch(error) { reset(); throw error; }
    });
  });
  el('refresh').addEventListener('click',() => guarded(load));
  el('days').addEventListener('change',() => guarded(load));
  el('logout').addEventListener('click',() => { const old = token; reset(); guarded(() => request('/auth/v1/logout',{},old)); });
})();
