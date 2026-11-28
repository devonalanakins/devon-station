/**
 * Dadog Core — public-safe owner-guided operating contract.
 *
 * This is deterministic local presentation, not a model, persistent memory,
 * delegated authority, or a new task database. The existing owner-scoped
 * capture/Today state remains the only source of personal focus.
 */
export const DADOG_CORE_CONTRACT=Object.freeze({
  product:'Dadog',
  scope:'personal-owner',
  nextActionSource:'owner-selected-focus',
  autonomousExecution:false,
  modelConnection:false,
  privateKnowledgeConnection:false,
  requiresExplicitApproval:true,
});

export function dadogCoreSnapshot(focused){
  const selected=Array.isArray(focused)?focused.slice(0,3):[];
  const first=selected[0];
  const nextAction=first&&typeof first.title==='string'&&first.title.trim()
    ?Object.freeze({
       title:first.title,
       area:typeof first.area==='string'?first.area:'',
       source:'owner-selected-focus'
     }):null;
  return Object.freeze({
    product:DADOG_CORE_CONTRACT.product,
    nextAction,
    selectedCount:selected.length,
    source:'existing-local-captures',
    modelConnected:false,
    canExecute:false
  });
}

/** Shared classification for existing, validated local captures. */
export const DADOG_CAPTURE_LANES=Object.freeze(['Now','Inbox','Next','Parked','Discarded','Archived']);
export function dadogCaptureLane(draft,focusedIds){
 if(draft.state==='Archived')return 'Archived';
 if(focusedIds.has(draft.id))return 'Now';
 return ['Next','Parked','Discarded'].includes(draft.triage)?draft.triage:'Inbox';
}
export function dadogCaptureSummary(drafts,focused){
 const focusedIds=new Set(focused.map(d=>d.id));
 const counts=Object.fromEntries(DADOG_CAPTURE_LANES.map(lane=>[lane,0]));
 for(const draft of drafts)counts[dadogCaptureLane(draft,focusedIds)]++;
 return DADOG_CAPTURE_LANES.map(lane=>({lane,count:counts[lane]}));
}
