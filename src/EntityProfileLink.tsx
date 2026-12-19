import type { ReactNode } from "react";
import { Link } from "react-router-dom";
import "./entity-profile-link.css";

const PUBLIC_MEMBER_ID=/^[A-Z0-9]{12,16}$/;
const TEAM_ID=/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export function AIIdentityBadge(){return <span className="caleris-ai-identity-badge" title="AI-controlled entity" aria-label="AI">AI</span>}
function identity(children:ReactNode,isAI:boolean){return isAI?<span className="caleris-ai-identity-name">{children}<AIIdentityBadge/></span>:<>{children}</>}

export function MemberProfileLink({memberId,children,className="",isAI=false}:{memberId:string|null|undefined;children:ReactNode;className?:string;isAI?:boolean}){
 const publicId=memberId?.trim().toUpperCase()||"";
 const content=PUBLIC_MEMBER_ID.test(publicId)?<Link className={"caleris-entity-profile-link "+className} to={"/member/"+encodeURIComponent(publicId)}>{children}</Link>:children;
 return identity(content,isAI);
}
export function TeamProfileLink({teamId,children,className="",isAI=false}:{teamId:string|null|undefined;children:ReactNode;className?:string;isAI?:boolean}){
 const id=teamId?.trim()||"";
 const content=TEAM_ID.test(id)?<Link className={"caleris-entity-profile-link "+className} to={"/team/"+encodeURIComponent(id)}>{children}</Link>:children;
 return identity(content,isAI);
}
