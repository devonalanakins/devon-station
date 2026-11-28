const {chromium}=require('playwright');
const {mkdtempSync,rmSync,writeFileSync,readFileSync}=require('node:fs');
const {tmpdir}=require('node:os');
const {join}=require('node:path');
(async()=>{
 const {start,token}=await import('./runtime-harness.mjs');const temp=mkdtempSync(join(tmpdir(),'ds-browser-')),path=join(temp,'synthetic.sqlite');let server=await start(path);
 let browser;
 try{browser=await chromium.launch({executablePath:process.env.DS_CHROME,args:['--no-sandbox','--disable-dev-shm-usage'],headless:true});const results=[];

  for(const width of [1440,390,320]){
   const context=await browser.newContext({viewport:{width,height:900},isMobile:width<500,hasTouch:width<500,acceptDownloads:true,extraHTTPHeaders:{'Cf-Access-Jwt-Assertion':token()},reducedMotion:'reduce'});const page=await context.newPage(),errors=[];page.on('pageerror',e=>errors.push(e.message));
   await page.goto(server.url+'/');await page.locator('.home-hero').waitFor();
   if(await page.locator('.home-signal-grid .home-signal').count()!==3)throw Error('owner command center missing genuine local signals '+width);
   await page.addScriptTag({content:require('axe-core').source});
   const homeA11y=await page.evaluate(async()=>(
    await axe.run(document.querySelector('#view'),{runOnly:{type:'tag',values:['wcag2a','wcag2aa']}})
   ).violations.map(v=>({id:v.id,targets:v.nodes.map(n=>n.target)})));
   if(homeA11y.length)throw Error('Home accessibility at '+width+': '+JSON.stringify(homeA11y));
   await page.screenshot({path:join(__dirname,'home-'+width+'.png'),fullPage:true});
   await page.goto(server.url+'/#workspace');await page.getByText('Workspace loaded. Saved decisions are up to date.').waitFor();
   await page.getByLabel('Action to review').fill('Synthetic browser action '+width);await page.getByRole('button',{name:'Create proposal',exact:true}).click();await page.getByText('Proposal saved. Review it before deciding.').waitFor();
   const article=page.locator('.ws-action').filter({hasText:'Synthetic browser action '+width});await article.getByRole('button',{name:'Review proposal'}).click();
   if(await page.locator('#ws-review-title').evaluate(e=>e!==document.activeElement))throw Error('review focus missing');
   await page.getByRole('button',{name:width===320?'Reject record':'Approve record',exact:true}).click();await page.getByText('Decision saved:',{exact:false}).waitFor();
   await article.locator('summary').click();if(await article.locator('li').count()!==2)throw Error('receipt count');
   const overflow=await page.evaluate(()=>document.documentElement.scrollWidth-innerWidth);if(overflow>1)throw Error('horizontal overflow '+width+': '+overflow);
   const targets=await page.locator('#station-workspace button:visible, #station-workspace select:visible').evaluateAll(els=>els.map(e=>({text:e.textContent.trim(),height:e.getBoundingClientRect().height})).filter(x=>x.height<43));if(targets.length)throw Error('touch targets '+JSON.stringify(targets));
   await page.screenshot({path:join(__dirname,'workspace-'+width+'.png'),fullPage:true});
   await page.getByRole('button',{name:'Portable workspace',exact:false}).click();if(await page.locator('.ws-action').count()!==0)throw Error('project filtering failed');
   await page.getByRole('button',{name:'Recovery acceptance',exact:false}).click();
   // The app's original navigation and capture workflow still coexist.
   await page.getByRole('button',{name:'Quick capture',exact:true}).click();await page.getByLabel('Thought or next action').fill('Retain original capture '+width);await page.getByLabel('Optional planning date').fill('2026-12-31');await page.locator('#capture-form button[type=submit]').click();await page.getByText('Retain original capture '+width,{exact:true}).waitFor();
   await page.locator('#nav [data-go=home]').click();await page.locator('.home-hero').waitFor();
   const firstHomeScroll=await page.locator('#view').evaluate(e=>e.scrollTop);
   if(firstHomeScroll!==0)throw Error('Home opened at stale scroll position '+width+': '+firstHomeScroll);
   await page.locator('#toast').waitFor({state:'hidden'});
   await page.screenshot({path:join(__dirname,'home-'+width+'.png'),fullPage:true});
   await page.locator('#nav [data-go=today]').click();await page.getByRole('heading',{name:'Today',exact:true}).waitFor();
   const chosen=page.locator('.today-item').filter({hasText:'Retain original capture '+width});
   const prepared=page.waitForEvent('download');
   await chosen.getByRole('button',{name:'Calendar file'}).click();
   const file=await prepared;
   if(file.suggestedFilename()!=='dadog-plan-2026-12-31.ics')throw Error('Incorrect explicit calendar filename');
   const content=readFileSync(await file.path(),'utf8');
   if(!content.includes('DTSTART;VALUE=DATE:20261231')||!content.includes('TRANSP:TRANSPARENT')||!content.includes('STATUS:TENTATIVE'))throw Error('Calendar file is not a safe all-day plan');
   if(!content.includes('Retain original capture '+width))throw Error('Export does not match the selected capture');
   await chosen.getByRole('button',{name:'Focus today'}).click();
   await page.getByText('1 of 3 selected').waitFor();
   await page.locator('.today-item-actions [aria-pressed=true]').focus();
   if(!(await page.locator('.today-item-actions [aria-pressed=true]').evaluate(e=>document.activeElement===e)))throw Error('Today focus keyboard focus not retained');
   await page.addScriptTag({content:require('axe-core').source});
   const todayA11y=await page.evaluate(async()=>(
    await axe.run(document.querySelector('#view'),{runOnly:{type:'tag',values:['wcag2a','wcag2aa']}})
   ).violations.map(v=>({id:v.id,targets:v.nodes.map(n=>n.target)})));
   if(todayA11y.length)throw Error('Today accessibility at '+width+': '+JSON.stringify(todayA11y));
   await page.locator('#toast').waitFor({state:'hidden'});
   await page.screenshot({path:join(__dirname,'today-'+width+'.png'),fullPage:true});
   await page.locator('#nav [data-go=home]').click();
   await page.locator('.home-focus').getByText('Retain original capture '+width).waitFor();
   const focusSignal=(await page.locator('.home-signal-grid .home-signal').first().locator('strong').textContent()).replaceAll(' ','').trim();
   if(focusSignal!=='1/3')throw Error('focus signal is not derived from owner-selected local state '+width+': '+focusSignal);

   // Exercise the actual built Home controls, not just the source strings.
   const lanes=['Now','Inbox','Next','Parked','Discarded','Archived'];
   for(const lane of lanes){
    const tile=page.locator('.home-capture-lane[data-inbox-filter="'+lane+'"]');
    const expected=Number(await tile.locator('strong').textContent());
    if(!Number.isSafeInteger(expected)||expected<0)throw Error('Invalid lane count '+lane);
    if((await tile.boundingBox()).height<44)throw Error('Capture lane touch target '+width);
    await tile.click();
    const tab=page.locator('.noise-filter-tabs [data-inbox-filter="'+lane+'"]');
    if(await tab.getAttribute('aria-pressed')!=='true')throw Error('Wrong lane opened '+lane+' '+width);
    if(await page.locator('.noise-filter-item').count()!==expected)throw Error('Home count differs from opened lane '+lane+' '+width);
    if(!await tab.evaluate(e=>document.activeElement===e))throw Error('Lane entry lost keyboard focus '+lane+' '+width);
    await page.locator('#nav [data-go=home]').click();
   }
   const nowTile=page.locator('.home-capture-lane[data-inbox-filter="Now"]');
   await nowTile.click();
   const captureName='Retain original capture '+width;
   const nowItem=page.locator('.noise-filter-item').filter({has:page.getByRole('heading',{name:captureName,exact:true})});
   await nowItem.getByRole('combobox').selectOption('Parked');
   if(await nowItem.count())throw Error('Parked item remains in Now');
   const nowTab=page.locator('.noise-filter-tabs [data-inbox-filter="Now"]');
   if(!await nowTab.evaluate(e=>document.activeElement===e))throw Error('Reclassification lost keyboard focus');
   const parkedTab=page.locator('.noise-filter-tabs [data-inbox-filter="Parked"]');
   await parkedTab.focus();
   await page.keyboard.press('Enter');
   if(!await parkedTab.evaluate(e=>document.activeElement===e))throw Error('Filter redraw lost keyboard focus');
   const parked=page.locator('.noise-filter-item').filter({has:page.getByRole('heading',{name:captureName,exact:true})});
   if(await parked.count()!==1)throw Error('Parked capture not visible');
   if(await parked.getByRole('button',{name:'Focus today'}).count())throw Error('Parked capture can enter focus');
   // A new capture must not be hidden by the previously selected Parked filter.
   await page.getByRole('button',{name:'Quick capture',exact:true}).click();
   await page.getByLabel('Thought or next action').fill('New from filtered view '+width);
   await page.locator('#capture-form button[type=submit]').click();
   await page.getByRole('heading',{name:'New from filtered view '+width,exact:true}).waitFor();
   if(await page.locator('.noise-filter-tabs [data-inbox-filter="All"]').getAttribute('aria-pressed')!=='true')throw Error('New capture hidden behind stale filter');
   // Preserve the same original record and its planning date when restoring it.
   const original=page.locator('.noise-filter-item').filter({has:page.getByRole('heading',{name:captureName,exact:true})});
   await original.getByRole('combobox').selectOption('Inbox');
   await original.getByRole('button',{name:'Focus today'}).click();
   await page.locator('#nav [data-go=home]').click();
   const updated=await page.locator('.home-capture-lane[data-inbox-filter="Now"] strong').textContent();
   if(updated!=='1')throw Error('Home focus count stale after reclassification '+width);
   const captureFlowOverflow=await page.locator('.home-capture-flow').evaluate(e=>e.scrollWidth-e.clientWidth);
   if(captureFlowOverflow>1)throw Error('Capture flow horizontal overflow '+width);
   await page.locator('#toast').waitFor({state:'hidden'});
   await page.screenshot({path:join(__dirname,'home-'+width+'.png'),fullPage:true});
   if(width<=390){
    await page.getByRole('button',{name:'More sections'}).click();
    await page.locator('#palette[open]').waitFor();
    await page.locator('#palette [data-palette-result=workspace]').click();
   }else await page.locator('#nav [data-go=workspace]').click();
   await page.locator('#ws-summary').waitFor();
   if(errors.length)throw Error('page errors '+JSON.stringify(errors));results.push({width,overflow,touchTargets:true,captureFlow:true,decision:width===320?'rejected':'approved',pageErrors:errors.length});await context.close();
  }
  const oldURL=server.url;await server.close();server=await start(path);const ctx=await browser.newContext({extraHTTPHeaders:{'Cf-Access-Jwt-Assertion':token()}});const page=await ctx.newPage();await page.goto(server.url+'/#workspace');await page.getByText('Workspace loaded. Saved decisions are up to date.').waitFor();if(await page.locator('.ws-action').count()!==3)throw Error('restart recovery failed');
  server.env.WORKSPACE_GRANTS=[];await page.getByRole('button',{name:'Reload workspace'}).click();await page.getByText('No workspace authorized',{exact:true}).waitFor();if(await page.locator('.ws-action').count()!==0)throw Error('revoked scope retained');await ctx.close();
  const denied=await browser.newContext({extraHTTPHeaders:{'Cf-Access-Jwt-Assertion':token('not-granted')}});const deniedPage=await denied.newPage();await deniedPage.goto(server.url+'/#workspace');await deniedPage.getByText('No workspace authorized',{exact:true}).waitFor();if(await deniedPage.locator('.ws-action').count())throw Error('other subject leak');await denied.close();
  if(server.externalCalls()!==0)throw Error('external call');writeFileSync(join(__dirname,'browser-results.json'),JSON.stringify({results,restart:true,revocation:true,nonownerIsolation:true,externalCalls:0},null,2));console.log(JSON.stringify({results,restart:true,revocation:true,nonownerIsolation:true,externalCalls:0}));
 }finally{await browser?.close();await server.close();rmSync(temp,{recursive:true,force:true});}
})().catch(e=>{console.error(e);process.exitCode=1});
