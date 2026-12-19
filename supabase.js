// FAIZANÉ public Supabase configuration.
// The publishable key is designed for browser use. Never put a service_role/sb_secret key here.
const SUPABASE_URL = 'https://qaoeotyrcxrrwhtqiwzz.supabase.co';
const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_q6-_FaSGOqrSfA5Lt8Cpag_aAEHmkc_';
window.faizaneSupabase = window.supabase.createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY);
