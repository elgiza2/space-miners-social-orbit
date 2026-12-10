SET check_function_bodies = off;
CREATE TRIGGER update_transactions_updated_at BEFORE UPDATE ON public.transactions FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
ALTER TABLE ONLY public.ad_watch_progress ADD CONSTRAINT ad_watch_progress_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.attacks ADD CONSTRAINT attacks_character_id_fkey FOREIGN KEY (character_id) REFERENCES public.characters(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.attacks ADD CONSTRAINT attacks_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.auto_notification_log ADD CONSTRAINT auto_notification_log_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.battle_inventory ADD CONSTRAINT battle_inventory_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.characters ADD CONSTRAINT characters_defeated_by_fkey FOREIGN KEY (defeated_by) REFERENCES public.profiles(id);
ALTER TABLE ONLY public.crash_notification_log ADD CONSTRAINT crash_notification_log_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.mining_sessions ADD CONSTRAINT mining_sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.profiles ADD CONSTRAINT profiles_referred_by_fkey FOREIGN KEY (referred_by) REFERENCES public.profiles(id);
ALTER TABLE ONLY public.pvp_character_owned ADD CONSTRAINT pvp_character_owned_character_key_fkey FOREIGN KEY (character_key) REFERENCES public.pvp_characters(key) ON DELETE CASCADE;
ALTER TABLE ONLY public.pvp_match_players ADD CONSTRAINT pvp_match_players_match_id_fkey FOREIGN KEY (match_id) REFERENCES public.pvp_matches(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.pvp_weapon_owned ADD CONSTRAINT pvp_weapon_owned_weapon_key_fkey FOREIGN KEY (weapon_key) REFERENCES public.pvp_weapons(key) ON DELETE CASCADE;
ALTER TABLE ONLY public.referral_rewards ADD CONSTRAINT referral_rewards_referred_user_id_fkey FOREIGN KEY (referred_user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.referral_rewards ADD CONSTRAINT referral_rewards_referrer_id_fkey FOREIGN KEY (referrer_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.stakes ADD CONSTRAINT stakes_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES public.staking_plans(id);
ALTER TABLE ONLY public.stakes ADD CONSTRAINT stakes_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.staking_personal_offers ADD CONSTRAINT staking_personal_offers_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.telegram_notifications ADD CONSTRAINT telegram_notifications_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.transactions ADD CONSTRAINT transactions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.user_roles ADD CONSTRAINT user_roles_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.user_servers ADD CONSTRAINT user_servers_server_id_fkey FOREIGN KEY (server_id) REFERENCES public.servers(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.user_servers ADD CONSTRAINT user_servers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.user_tasks ADD CONSTRAINT user_tasks_task_id_fkey FOREIGN KEY (task_id) REFERENCES public.tasks(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.user_tasks ADD CONSTRAINT user_tasks_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
CREATE INDEX IF NOT EXISTS idx_user_servers_server ON public.user_servers (server_id);
CREATE INDEX IF NOT EXISTS idx_user_tasks_task ON public.user_tasks (task_id);
CREATE INDEX IF NOT EXISTS idx_stakes_plan ON public.stakes (plan_id);
CREATE INDEX IF NOT EXISTS idx_pvp_character_owned_key ON public.pvp_character_owned (character_key);
CREATE INDEX IF NOT EXISTS idx_pvp_weapon_owned_key ON public.pvp_weapon_owned (weapon_key);
CREATE INDEX IF NOT EXISTS idx_characters_defeated_by ON public.characters (defeated_by);

-- Row level security on every app table; writes only through SECURITY DEFINER game functions or the service role.
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['ad_watch_progress','ai_generations','ai_smart_offers','ai_subscriptions','attacks','auto_notification_log','battle_inventory','characters','crash_notification_log','game_bets','game_crash_rounds','game_notifications','mining_reminders','mining_sessions','prize_broadcast_log','profiles','pvp_character_owned','pvp_characters','pvp_match_players','pvp_matches','pvp_stats','pvp_weapon_owned','pvp_weapons','referral_rewards','servers','stakes','staking_personal_offers','staking_plans','star_payments','tasks','telegram_admins','telegram_notifications','telegram_task_drafts','ton_payment_intents','transactions','user_nfts','user_roles','user_servers','user_tasks'] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('GRANT ALL ON public.%I TO service_role', t);
  END LOOP;
  FOREACH t IN ARRAY ARRAY['attacks','battle_inventory','characters','game_bets','game_crash_rounds','mining_sessions','pvp_character_owned','pvp_characters','pvp_match_players','pvp_matches','pvp_stats','pvp_weapon_owned','pvp_weapons','servers','staking_plans','tasks','user_nfts','user_servers','user_tasks'] LOOP
    EXECUTE format('GRANT SELECT ON public.%I TO anon, authenticated', t);
    EXECUTE format('CREATE POLICY "Public read" ON public.%I FOR SELECT TO anon, authenticated USING (true)', t);
  END LOOP;
END $$;
GRANT SELECT ON public.user_roles TO authenticated;
CREATE POLICY "Users can view own roles" ON public.user_roles FOR SELECT TO authenticated USING (auth.uid() = user_id);

-- Functions: callable by the app, except money/admin internals which only the server may run.
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated, service_role;
REVOKE EXECUTE ON FUNCTION public.purchase_server_for_telegram(bigint,uuid,numeric,text,text) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.purchase_battle_item_for_telegram(bigint,text,text,text,integer,numeric,text,text) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.game_credit_referral(uuid,numeric,text) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.grant_referral_reward(uuid,text,uuid,numeric) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.ai_activate_plan(uuid,text,numeric) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.game_settle_bet_for_telegram(bigint,uuid,boolean) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.game_place_bet_for_telegram(bigint,text,numeric) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.consume_ton_intent(uuid,bigint,text) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.all_prize_broadcast_targets(integer,integer) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.grant_prize_to_all() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.queue_telegram_notification(uuid,text,text,text,jsonb,timestamp with time zone) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.admin_cleanup_expired_rewards() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.expire_prize_rewards() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.pvp_buy_character(bigint,text,numeric,text) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.pvp_buy_weapon(bigint,text,numeric,text) FROM PUBLIC, anon, authenticated;

-- Live updates
ALTER PUBLICATION supabase_realtime ADD TABLE public.characters;
ALTER PUBLICATION supabase_realtime ADD TABLE public.attacks;
ALTER PUBLICATION supabase_realtime ADD TABLE public.pvp_matches;
ALTER PUBLICATION supabase_realtime ADD TABLE public.pvp_match_players;

-- Starting data
INSERT INTO public.pvp_characters (id, key, name, title, rarity, price_ton, speed_mod, hp_mod, color, sort_order) VALUES
 ('078708b3-255e-4c19-abbc-bb2ed0edcc19', 'striker', 'Striker', 'Assault Veteran', 'common', 0, 1.00, 1.00, '#ef4444', 1),
 ('c6d16923-785c-4f25-b64c-644c5dfee66a', 'ghost', 'Ghost', 'Silent Blade', 'rare', 1.5, 1.12, 0.92, '#a855f7', 2),
 ('6e5a6715-c666-465a-bdc0-3a73ac1dc4cb', 'valkyrie', 'Valkyrie', 'Cyber Ace', 'epic', 3.0, 1.06, 1.05, '#22d3ee', 3),
 ('52859acb-405e-4be0-a502-5812e62eec92', 'sandstorm', 'Sandstorm', 'Iron Bulwark', 'legendary', 5.0, 0.90, 1.35, '#f59e0b', 4);
INSERT INTO public.pvp_weapons (key, name, rarity, damage, fire_rate_ms, bullet_speed, spread, pellets, range_px, price_ton, is_default, color, sort_order) VALUES
 ('pistol', 'Recruit Pistol', 'common', 14, 320, 460, 0.02, 1, 560, 0, true, '#93c5fd', 1),
 ('smg', 'Nano SMG', 'common', 9, 130, 500, 0.09, 1, 480, 0, true, '#a7f3d0', 2),
 ('shotgun', 'Void Shotgun', 'rare', 8, 620, 420, 0.26, 6, 300, 0.35, false, '#fbbf24', 3),
 ('rifle', 'Pulse Rifle', 'rare', 17, 180, 620, 0.05, 1, 700, 0.5, false, '#f472b6', 4),
 ('sniper', 'Orbit Sniper', 'epic', 62, 1100, 980, 0.0, 1, 1200, 0.9, false, '#22d3ee', 5),
 ('minigun', 'Titan Minigun', 'epic', 7, 60, 540, 0.13, 1, 520, 1.2, false, '#fb7185', 6),
 ('plasma', 'Plasma Lance', 'legendary', 30, 240, 760, 0.02, 2, 820, 2.0, false, '#c084fc', 7),
 ('railgun', 'TON Railgun', 'legendary', 85, 900, 1400, 0.0, 1, 1400, 3.5, false, '#facc15', 8);
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active) VALUES
 ('df2998b0-424e-464d-b108-feea0b92966a', 'Nano Core', 'server-1', 3, 'common', 6, 3, 0.0115, 0.0345, true),
 ('ad20d868-29e7-441e-91b8-c4bf53730705', 'Spark Node', 'server-2', 5, 'common', 9, 5, 0.0192, 0.0575, true),
 ('057850df-4bf8-4feb-b368-976deeab2c7b', 'Pulse Unit', 'server-3', 8, 'common', 12, 7, 0.0307, 0.092, true),
 ('8b549c08-18ef-4b86-abc9-7afa1191c523', 'Vortex Hub', 'server-4', 12, 'rare', 17, 10, 0.046, 0.138, true),
 ('070ccf7e-43b8-476d-bc57-75c4c82c61fa', 'Blaze Engine', 'server-1', 18, 'rare', 23, 15, 0.069, 0.207, true),
 ('d1257fc8-1bcf-4844-b179-7a25ea5ee2f1', 'Storm Rack', 'server-2', 25, 'rare', 29, 18, 0.0958, 0.2875, true),
 ('57676056-7398-42ab-a9f7-a67ad9aa4e33', 'Titan Frame', 'server-3', 40, 'epic', 40, 25, 0.1533, 0.46, true),
 ('6cf83cf7-0df4-4e3f-a83d-d803afca787a', 'Phantom Grid', 'server-4', 60, 'epic', 52, 30, 0.23, 0.69, true),
 ('30712283-9a8a-41fe-a3a4-8d05fd5cc4f3', 'Space Cluster', 'server-1', 85, 'epic', 63, 40, 0.3258, 0.9775, true),
 ('04a23391-ff69-43ab-9088-1a459cbe3db8', 'Hyper Matrix', 'server-2', 120, 'legendary', 81, 50, 0.46, 1.38, true),
 ('fab370f9-041a-4f00-8212-d429fe02f930', 'Quantum Forge', 'server-3', 180, 'legendary', 98, 65, 0.69, 2.07, true),
 ('cc5f1c44-b819-483a-b823-ace68817071e', 'Omega Tower', 'server-4', 250, 'legendary', 115, 80, 0.9583, 2.875, true),
 ('47158491-bf10-46d5-af01-5387509bfba5', 'Eclipse Vault', 'server-1', 350, 'legendary', 138, 95, 1.3417, 4.025, true),
 ('15b782c3-119e-4e6b-ab8c-a281331e85e8', 'Infinity Core', 'server-2', 450, 'legendary', 173, 110, 1.725, 5.175, true),
 ('6369d81a-599b-4634-bea4-0fc4b994753b', 'Genesis Prime', 'server-3', 500, 'legendary', 230, 150, 1.9167, 5.75, true);
INSERT INTO public.staking_plans (id, name, currency, duration_days, apr, min_amount, max_amount, early_exit_fee_pct, is_active, sort_order) VALUES
 ('8b54b4c2-c1ce-4eb5-8f83-fe5b991d4907', 'TON Flex Bond', 'ton', 7, 18, 0.5, NULL, 25, true, 1),
 ('9caa5c2c-b1e3-4848-89bd-13dcdc36ee78', 'TON Growth Bond', 'ton', 30, 42, 1, NULL, 20, true, 2),
 ('6a48b062-4081-4aab-b582-1d532a35e762', 'TON Elite Bond', 'ton', 90, 90, 3, NULL, 15, true, 3),
 ('806e24c1-81aa-4e21-b8fa-790fa5a48b91', 'SPACE Flex Bond', 'siri', 7, 60, 1000, NULL, 25, true, 4),
 ('716e7f3f-25e9-4e57-a9eb-8e6bc26ace2e', 'SPACE Growth Bond', 'siri', 30, 140, 5000, NULL, 20, true, 5),
 ('e1c5363a-5847-4a73-bb25-407ca4a7e57e', 'SPACE Elite Bond', 'siri', 90, 300, 20000, NULL, 15, true, 6);
INSERT INTO public.tasks (id, title, description, reward_amount, reward_type, task_type, link, is_active, verification_type, is_pinned) VALUES
 ('e88bc0b5-5f19-4784-a25b-acf84b64c153', 'Join our Community', '', 100, 'siri', 'link', 'https://t.me/noveoi', true, 'auto', false);