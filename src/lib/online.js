import {supabase} from './supabase'
const fail=()=>{throw new Error('ยังไม่ได้ตั้งค่า Supabase กรุณากรอก VITE_SUPABASE_URL และ VITE_SUPABASE_ANON_KEY')}
export async function identity(){if(!supabase)fail();let {data,error}=await supabase.auth.getSession();if(error)throw error;if(!data.session){const r=await supabase.auth.signInAnonymously();if(r.error)throw r.error;return r.data.user.id}return data.session.user.id}
export async function createRoom(name){if(!supabase)fail();const uid=await identity();const {data,error}=await supabase.rpc('uno_create_room',{p_name:name,p_user:uid});if(error)throw error;return data}
export async function joinRoom(code,name){if(!supabase)fail();const uid=await identity();const {data,error}=await supabase.rpc('uno_join_room',{p_code:code.toUpperCase(),p_name:name,p_user:uid});if(error)throw error;return data}
export async function startRoom(code){const {error}=await supabase.rpc('uno_start_room',{p_code:code});if(error)throw error}
export async function roomAction(code,action,payload={}){const {error}=await supabase.rpc('uno_game_action',{p_code:code,p_action:action,p_payload:payload});if(error)throw error}
export async function getRoom(code){const {data,error}=await supabase.from('uno_rooms').select('*').eq('code',code).single();if(error)throw error;return data}
export function subscribeRoom(code,callback){return supabase.channel('room-'+code).on('postgres_changes',{event:'*',schema:'public',table:'uno_rooms',filter:`code=eq.${code}`},callback).subscribe()}
