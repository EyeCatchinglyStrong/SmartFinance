import { test, expect } from '@playwright/test';
import { createHmac } from 'node:crypto';

function otp(secret: string) {
 const counter = Buffer.alloc(8);
 counter.writeBigUInt64BE(BigInt(Math.floor(Date.now()/30000)));
 const digest = createHmac('sha1', Buffer.from(secret,'hex')).update(counter).digest();
 return String((digest.readUInt32BE(digest[19]&15)&0x7fffffff)%1000000).padStart(6,'0');
}

test('operator logs in, validates a synthetic draft, publishes and opens quality',async({page})=>{
 const live=process.env.ADMIN_COMPOSE==='1';
 const {ADMIN_TEST_EMAIL,ADMIN_TEST_PASSWORD,ADMIN_TEST_TOTP_HEX}=process.env;
 if(live&&(!ADMIN_TEST_EMAIL||!ADMIN_TEST_PASSWORD||!ADMIN_TEST_TOTP_HEX))throw Error('Missing local test operator');
 let version=42;
 if(!live)await page.route('**/api/admin/v1/**',async route=>{
 const req=route.request();
 const name=new URL(req.url()).pathname.split('/').pop();
 const draft={id:'demo',bank_id:'fixture',yaml:'id: fixture',version:1};
 if(name==='template-drafts' && req.method()==='POST'){
   expect(req.postDataJSON()).toMatchObject({source:'template',bank_id:'fixture',template_id:'fixture'});
 }
 const data={
 login:{access_token:'fixture',must_change_password:false},
 templates:{bundle_version:version,key_id:'demo',bundle_sha256:'demo',templates:[{template_id:'fixture',bank_id:'fixture',version:'1',fixtures_passing:1,open_proposals:0,needs_review:false}]},
 proposals:{proposals:[]},
 'template-drafts':req.method()==='POST'?draft:{drafts:[]},
 'demo:test':{passed:true,re2_safe:true,fixtures:[{fixture_id:'fixture',passed:true}],samples_total:1,samples_matched:1},
 'bundles:publish':{version:43,key_id:'demo',sha256:'test'},
 quality:{healthy:true,calibrated_accuracy_bp:9420,p95_latency_ms:24,offline_resolved_bp:8650,llm_cost_usd_cents:'142',llm_share_bp:1350,levels:[],buckets:[],predictions_total:25,generated_at:'demo'}
 };
 if(name==='bundles:publish')version++;
 if(!Object.hasOwn(data,name!))throw Error('Unknown fixture route');
 await route.fulfill({json:data[name as keyof typeof data]});
 });
 page.on('pageerror',e=>console.error(e.message));
 await page.goto('/admin/');
 await page.locator('flt-semantics-placeholder').evaluate((el:HTMLElement)=>el.click());
 page.setDefaultTimeout(live?15000:6000);
 const button=(name:string)=>page.getByRole('button',{name,exact:true});
 async function type(index:number,value:string){
 const field=page.getByRole('textbox').nth(index);
 await field.click();
 await page.keyboard.insertText(value);
 }
 await type(0,live?ADMIN_TEST_EMAIL!:'operator@example.invalid');
 await type(1,live?ADMIN_TEST_PASSWORD!:'synthetic');
 await type(2,live?otp(ADMIN_TEST_TOTP_HEX!):'123456');
 await button('تأیید هویت و ورود به مدیریت الگوها').click();
 await button('ایجاد پیش‌نویس').click();
 await button('اجرای تست و ذخیره').click();
 await button('ارسال برای انتشار').click();
 if(live)await page.waitForTimeout(31000-Date.now()%30000);
 await type(0,live?otp(ADMIN_TEST_TOTP_HEX!):'654321');
 await page.getByRole('button',{name:/امضا و انتشار نسخه/}).click();
 await button('بازگشت به استودیو').click();
 await expect(button('ایجاد پیش‌نویس')).toBeEnabled();
 const metrics=button('داشبورد کیفیت و متریک‌ها');
 await metrics.click();
 await expect(page.getByText(/دقت کالیبره/)).toBeAttached();
 if(!live)expect(version).toBe(43);
});
