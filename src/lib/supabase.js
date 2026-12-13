import { createClient } from '@supabase/supabase-js'
const url=import.meta.env.VITE_SUPABASE_URL, key=import.meta.env.VITE_SUPABASE_ANON_KEY
export const isSupabaseConfigured=Boolean(url&&key&&url.startsWith('https://')&&!key.includes('YOUR_'))
export const supabase=isSupabaseConfigured?createClient(url,key):null
