import {expect,it} from '@jest/globals';
import {monthlyRecaps} from '@/utils/monthly-recap';
import type {TimelineItem} from '@/db/activity';
function fuel(id:number,date:string,odometer:number,liters:number,fullTank=true):TimelineItem{return {kind:'fuel',log:{id,vehicleId:1,date,time:'12:00',odometer,liters,cost:liters*2,fuelType:'Diesel',fullTank,chargingKwh:null}} as TimelineItem;}
it('adds completed months only with spending separate from income',()=>{
 const items=[fuel(1,'2026-09-01',1000,40),fuel(2,'2026-09-25',1500,40),fuel(3,'2026-10-10',2000,50),{kind:'income',income:{id:1,date:'2026-09-20',time:'12:00',amount:100,odometer:null}} as TimelineItem];
 const recaps=monthlyRecaps(items,'2026-10-27');
 expect([...recaps.keys()]).toEqual(['2026-09']);
 expect(recaps.get('2026-09')).toMatchObject({spend:160,income:100,distance:500,efficiency:8});
});
it('uses full-tank intervals, includes partial fills and compares adjacent months',()=>{
 const items=[fuel(1,'2026-07-30',1000,40),fuel(2,'2026-08-10',1200,10,false),fuel(3,'2026-08-30',1500,30),fuel(4,'2026-09-25',2000,30)];
 const recaps=monthlyRecaps(items,'2026-10-27');
 expect(recaps.get('2026-08')).toMatchObject({distance:500,efficiency:8});
 expect(recaps.get('2026-09')).toMatchObject({distance:500,efficiency:6,change:-25});
});
it('does not invent efficiency for partial fills, charging or hour meters',()=>{
 expect(monthlyRecaps([fuel(1,'2026-09-01',1000,40,false),fuel(2,'2026-09-20',1200,20,false)],'2026-10-27').get('2026-09')?.efficiency).toBeNull();
 expect(monthlyRecaps([fuel(1,'2026-09-01',1000,40),fuel(2,'2026-09-20',1200,20)],'2026-10-27','hours').get('2026-09')?.efficiency).toBeNull();
});
it('does not treat reminder target mileage as driven distance or total trip revenue as spending',()=>{
 const items=[{kind:'reminder',reminder:{id:1,createdAt:'2026-09-01T00:00:00Z',dueOdometer:99999}} as TimelineItem,{kind:'route',route:{id:1,startDate:'2026-09-03',endDate:'2026-09-03',startTime:'10:00',endTime:'11:00',startOdometer:100,endOdometer:150,total:1000}} as TimelineItem];
 expect(monthlyRecaps(items,'2026-10-27').get('2026-09')).toMatchObject({distance:50,spend:0,income:0});
});
it('converts miles to km for consumption and suppresses unreliable decreasing mileage',()=>{
 const items=[fuel(1,'2026-09-01',1000,40),fuel(2,'2026-09-20',1500,40)];
 expect(monthlyRecaps(items,'2026-10-27','mi').get('2026-09')?.efficiency).toBeCloseTo(8/1.609344);
 expect(monthlyRecaps([fuel(1,'2026-09-01',1500,40),fuel(2,'2026-09-20',1000,40)],'2026-10-27').get('2026-09')?.distance).toBeNull();
});
