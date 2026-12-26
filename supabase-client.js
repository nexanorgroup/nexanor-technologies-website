(() => {
  const config = window.NEXANOR_CONFIG || {};
  const ready = Boolean(config.supabaseUrl && config.supabaseAnonKey && !config.supabaseUrl.includes('YOUR-PROJECT') && !config.supabaseAnonKey.includes('YOUR_SUPABASE'));
  window.nexanorSupabase = ready && window.supabase && window.supabase.createClient
    ? window.supabase.createClient(config.supabaseUrl, config.supabaseAnonKey)
    : null;
  window.nexanorSupabaseReady = Boolean(window.nexanorSupabase);
})();
