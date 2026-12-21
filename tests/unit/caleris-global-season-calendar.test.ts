import {describe,expect,it} from "vitest";
import {
 buildCalerisSeasonPeriods,
 countGlobalScheduleChanges,
 validateGlobalCircuitSchedule,
} from "../../src/lib/caleris-season-calendar";

describe("CALERIS global season calendar",()=>{
 it("keeps the fixed 12-period sequence and unchanged non-race durations",()=>{
  const periods=buildCalerisSeasonPeriods("2027-01-01");
  expect(periods).toHaveLength(12);
  expect(periods.map(p=>p.days)).toEqual([7,5,2,5,2,5,2,5,2,5,5,7]);
  expect(periods[0]).toMatchObject({name:"Pre Season",start:"2027-01-01",end:"2027-01-07"});
  expect(periods[1]).toMatchObject({name:"Race Period 1",start:"2027-01-08",end:"2027-01-12"});
  expect(periods[9]).toMatchObject({name:"Race Period 5",start:"2027-02-05",end:"2027-02-09"});
  expect(periods[10]).toMatchObject({name:"End Season",start:"2027-02-10",end:"2027-02-14"});
  expect(periods[11]).toMatchObject({name:"Off Season",start:"2027-02-15",end:"2027-02-21"});
 });

 it("creates exactly 25 global race days across five periods",()=>{
  const periods=buildCalerisSeasonPeriods("2027-01-01");
  const racePeriods=periods.filter(p=>p.race);
  expect(racePeriods).toHaveLength(5);
  expect(racePeriods.every(p=>p.days===5)).toBe(true);
  expect(racePeriods.reduce((sum,p)=>sum+p.days,0)).toBe(25);
 });

 it("requires five unique Circuit Pool circuits in every Race Period",()=>{
  const pool=Array.from({length:25},(_,i)=>"circuit-"+i);
  const schedule=Array.from({length:5},(_,period)=>pool.slice(period*5,period*5+5));
  expect(validateGlobalCircuitSchedule(schedule,pool).valid).toBe(true);
  expect(validateGlobalCircuitSchedule(schedule.slice(0,4),pool).valid).toBe(false);
  expect(validateGlobalCircuitSchedule([...schedule.slice(0,4),schedule[4].slice(0,4)],pool).valid).toBe(false);
 });

 it("rejects a circuit reused across different Race Periods",()=>{
  const pool=Array.from({length:25},(_,i)=>"circuit-"+i);
  const schedule=Array.from({length:5},(_,period)=>pool.slice(period*5,period*5+5));
  schedule[4][4]=schedule[0][0];
  const result=validateGlobalCircuitSchedule(schedule,pool);
  expect(result.valid).toBe(false);
  expect(result.unique).toBe(false);
  expect(result.duplicates).toContain(schedule[0][0]);
 });

 it("requires at least 25 circuits in the pool before season creation",()=>{
  const schedule=Array.from({length:5},(_,period)=>Array.from({length:5},(_,day)=>"circuit-"+(period*5+day)));
  expect(validateGlobalCircuitSchedule(schedule,schedule.flat().slice(0,24)).valid).toBe(false);
 });

 it("caps changes from the previous global schedule at three",()=>{
  const previous=Array.from({length:25},(_,i)=>"old-"+i);
  expect(countGlobalScheduleChanges(previous,previous)).toBe(0);
  const three=previous.slice();three[2]="new-2";three[10]="new-10";three[21]="new-21";
  expect(countGlobalScheduleChanges(previous,three)).toBe(3);
  const four=three.slice();four[24]="new-24";
  expect(countGlobalScheduleChanges(previous,four)).toBe(4);
  expect(countGlobalScheduleChanges(previous.slice(1),three)).toBe(Number.POSITIVE_INFINITY);
 });
});
