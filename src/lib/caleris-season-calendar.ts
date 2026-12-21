export type CalerisCalendarPeriod={
 name:string;
 race:boolean;
 raceIndex:number;
 days:number;
 start:string;
 end:string;
};

const addUtcDays=(date:string,days:number)=>{
 const value=new Date(date+"T00:00:00Z");
 value.setUTCDate(value.getUTCDate()+days);
 return value.toISOString().slice(0,10);
};

const PERIODS=[
 {name:"Pre Season",days:7,race:false},
 {name:"Race Period 1",days:5,race:true},
 {name:"Break Balancing 1",days:2,race:false},
 {name:"Race Period 2",days:5,race:true},
 {name:"Break Balancing 2",days:2,race:false},
 {name:"Race Period 3",days:5,race:true},
 {name:"Break Balancing 3",days:2,race:false},
 {name:"Race Period 4",days:5,race:true},
 {name:"Break Balancing 4",days:2,race:false},
 {name:"Race Period 5",days:5,race:true},
 {name:"End Season",days:5,race:false},
 {name:"Off Season",days:7,race:false},
] as const;

export const CALERIS_GLOBAL_RACE_DAYS=25;
export const CALERIS_GLOBAL_CIRCUITS_PER_SEASON=25;

export function buildCalerisSeasonPeriods(startDate:string):CalerisCalendarPeriod[]{
 let offset=0;
 return PERIODS.map((period,index)=>{
  const start=addUtcDays(startDate,offset);
  const end=addUtcDays(start,period.days-1);
  const result={name:period.name,race:period.race,raceIndex:period.race?Math.floor(index/2): -1,days:period.days,start,end};
  offset+=period.days;
  return result;
 });
}

export function validateGlobalCircuitSchedule(schedule:string[][],poolIds:string[]){
 const flattened=schedule.flat();
 const uniqueIds=new Set(flattened.filter(Boolean));
 const pool=new Set(poolIds);
 const complete=schedule.length===5&&schedule.every(period=>period.length===5&&period.every(Boolean));
 const unique=flattened.filter(Boolean).length===uniqueIds.size;
 const inPool=flattened.every(id=>!id||pool.has(id));
 return {
  valid:complete&&unique&&inPool&&poolIds.length>=CALERIS_GLOBAL_CIRCUITS_PER_SEASON,
  complete,
  unique,
  inPool,
  total:flattened.filter(Boolean).length,
  duplicates:flattened.filter((id,index)=>Boolean(id)&&flattened.indexOf(id)!==index),
 };
}

export function countGlobalScheduleChanges(previous:string[],next:string[]){
 if(previous.length!==CALERIS_GLOBAL_RACE_DAYS||next.length!==CALERIS_GLOBAL_RACE_DAYS)return Number.POSITIVE_INFINITY;
 return next.reduce((count,circuit,index)=>count+(circuit===previous[index]?0:1),0);
}
