import { useEffect, useState, type ReactNode } from "react";
import { Link } from "react-router-dom";
import { supabase } from "./lib/supabase";
import "./entity-profile-link.css";

const PUBLIC_MEMBER_ID=/^[A-Z0-9]{12,16}$/;
const TEAM_ID=/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

const identityCache = new Map<string, boolean>();
const identityRequests = new Map<string, Promise<boolean>>();

async function resolveAIIdentity(kind: "member" | "team", id: string): Promise<boolean> {
  const key = kind + ":" + id;
  if (identityCache.has(key)) return identityCache.get(key)!;
  const pending = identityRequests.get(key);
  if (pending) return pending;
  const request = (async () => {
    if (!supabase) return false;
    const query = kind === "team"
      ? supabase.from("caleris_team_directory").select("is_ai").eq("id", id).maybeSingle()
      : supabase.from("caleris_member_directory").select("is_ai").eq("public_member_id", id).maybeSingle();
    const { data, error } = await query;
    if (error) return false;
    const isAI = Boolean(data?.is_ai);
    identityCache.set(key, isAI);
    return isAI;
  })();
  identityRequests.set(key, request);
  try { return await request; }
  finally { identityRequests.delete(key); }
}

export function AIIdentityBadge(){return <span className="caleris-ai-identity-badge" title="AI-controlled entity" aria-label="AI">AI</span>}
function useAIIdentity(kind: "member" | "team", id: string, explicit?: boolean) {
  const [resolved, setResolved] = useState(() => explicit ?? identityCache.get(kind + ":" + id) ?? false);
  useEffect(() => {
    if (explicit === true) { setResolved(true); return; }
    if (!id) { setResolved(false); return; }
    let active = true;
    void resolveAIIdentity(kind, id).then(value => { if (active) setResolved(value); });
    return () => { active = false; };
  }, [kind, id, explicit]);
  return explicit === true || resolved;
}
function identity(children:ReactNode,isAI:boolean){return isAI?<span className="caleris-ai-identity-name">{children}<AIIdentityBadge/></span>:<>{children}</>}

export function MemberProfileLink({memberId,children,className="",isAI}:{memberId:string|null|undefined;children:ReactNode;className?:string;isAI?:boolean}){
 const publicId=memberId?.trim().toUpperCase()||"";
 const isValid=PUBLIC_MEMBER_ID.test(publicId);
 const ai=useAIIdentity("member",isValid?publicId:"",isAI);
 const content=isValid?<Link className={"caleris-entity-profile-link "+className} to={"/member/"+encodeURIComponent(publicId)}>{children}</Link>:children;
 return identity(content,ai);
}
export function TeamProfileLink({teamId,children,className="",isAI}:{teamId:string|null|undefined;children:ReactNode;className?:string;isAI?:boolean}){
 const id=teamId?.trim()||"";
 const isValid=TEAM_ID.test(id);
 const ai=useAIIdentity("team",isValid?id:"",isAI);
 const content=isValid?<Link className={"caleris-entity-profile-link "+className} to={"/team/"+encodeURIComponent(id)}>{children}</Link>:children;
 return identity(content,ai);
}
