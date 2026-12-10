CREATE TRIGGER update_transactions_updated_at BEFORE UPDATE ON public.transactions FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
ALTER TABLE ONLY public.ad_watch_progress
    ADD CONSTRAINT ad_watch_progress_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.attacks
    ADD CONSTRAINT attacks_character_id_fkey FOREIGN KEY (character_id) REFERENCES public.characters(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.attacks
    ADD CONSTRAINT attacks_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.auto_notification_log
    ADD CONSTRAINT auto_notification_log_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.battle_inventory
    ADD CONSTRAINT battle_inventory_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.characters
    ADD CONSTRAINT characters_defeated_by_fkey FOREIGN KEY (defeated_by) REFERENCES public.profiles(id);
ALTER TABLE ONLY public.crash_notification_log
    ADD CONSTRAINT crash_notification_log_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.mining_sessions
    ADD CONSTRAINT mining_sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_referred_by_fkey FOREIGN KEY (referred_by) REFERENCES public.profiles(id);
ALTER TABLE ONLY public.pvp_character_owned
    ADD CONSTRAINT pvp_character_owned_character_key_fkey FOREIGN KEY (character_key) REFERENCES public.pvp_characters(key) ON DELETE CASCADE;
ALTER TABLE ONLY public.pvp_match_players
    ADD CONSTRAINT pvp_match_players_match_id_fkey FOREIGN KEY (match_id) REFERENCES public.pvp_matches(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.pvp_weapon_owned
    ADD CONSTRAINT pvp_weapon_owned_weapon_key_fkey FOREIGN KEY (weapon_key) REFERENCES public.pvp_weapons(key) ON DELETE CASCADE;
ALTER TABLE ONLY public.referral_rewards
    ADD CONSTRAINT referral_rewards_referred_user_id_fkey FOREIGN KEY (referred_user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.referral_rewards
    ADD CONSTRAINT referral_rewards_referrer_id_fkey FOREIGN KEY (referrer_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.stakes
    ADD CONSTRAINT stakes_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES public.staking_plans(id);
ALTER TABLE ONLY public.stakes
    ADD CONSTRAINT stakes_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.staking_personal_offers
    ADD CONSTRAINT staking_personal_offers_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.telegram_notifications
    ADD CONSTRAINT telegram_notifications_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT transactions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.user_servers
    ADD CONSTRAINT user_servers_server_id_fkey FOREIGN KEY (server_id) REFERENCES public.servers(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.user_servers
    ADD CONSTRAINT user_servers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.user_tasks
    ADD CONSTRAINT user_tasks_task_id_fkey FOREIGN KEY (task_id) REFERENCES public.tasks(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.user_tasks
    ADD CONSTRAINT user_tasks_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
CREATE POLICY "Admins can manage characters" ON public.characters USING (public.has_role(auth.uid(), 'admin'::public.app_role));
CREATE POLICY "Admins can manage roles" ON public.user_roles USING (public.has_role(auth.uid(), 'admin'::public.app_role));
CREATE POLICY "Admins can manage servers" ON public.servers USING (public.has_role(auth.uid(), 'admin'::public.app_role));
CREATE POLICY "Admins can manage tasks" ON public.tasks USING (public.has_role(auth.uid(), 'admin'::public.app_role));
CREATE POLICY "Anyone can attack" ON public.attacks FOR INSERT WITH CHECK (true);
CREATE POLICY "Anyone can complete tasks" ON public.user_tasks FOR INSERT WITH CHECK (true);
CREATE POLICY "Anyone can insert profile" ON public.profiles FOR INSERT WITH CHECK (true);
CREATE POLICY "Anyone can insert transactions" ON public.transactions FOR INSERT WITH CHECK (true);
CREATE POLICY "Anyone can purchase servers" ON public.user_servers FOR INSERT WITH CHECK (true);
CREATE POLICY "Anyone can start mining" ON public.mining_sessions FOR INSERT WITH CHECK (true);
CREATE POLICY "Anyone can update character hp" ON public.characters FOR UPDATE USING (true) WITH CHECK (true);
CREATE POLICY "Anyone can update mining" ON public.mining_sessions FOR UPDATE USING (true);
CREATE POLICY "Anyone can update profile" ON public.profiles FOR UPDATE USING (true);
CREATE POLICY "Anyone can view active staking plans" ON public.staking_plans FOR SELECT USING (true);
CREATE POLICY "Anyone can view attacks" ON public.attacks FOR SELECT USING (true);
CREATE POLICY "Anyone can view characters" ON public.characters FOR SELECT USING (true);
CREATE POLICY "Anyone can view generated NFTs" ON public.user_nfts FOR SELECT USING (true);
CREATE POLICY "Anyone can view mining" ON public.mining_sessions FOR SELECT USING (true);
CREATE POLICY "Anyone can view profiles" ON public.profiles FOR SELECT USING (true);
CREATE POLICY "Anyone can view servers" ON public.servers FOR SELECT USING (true);
CREATE POLICY "Anyone can view servers" ON public.user_servers FOR SELECT USING (true);
CREATE POLICY "Anyone can view tasks" ON public.tasks FOR SELECT USING (true);
CREATE POLICY "Anyone can view tasks" ON public.user_tasks FOR SELECT USING (true);
CREATE POLICY "Anyone can view transactions" ON public.transactions FOR SELECT USING (true);
CREATE POLICY "Characters are public" ON public.pvp_characters FOR SELECT USING (true);
CREATE POLICY "Crash round results are public" ON public.game_crash_rounds FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "No direct access to battle_inventory" ON public.battle_inventory USING (false) WITH CHECK (false);
CREATE POLICY "No direct access to referral_rewards" ON public.referral_rewards USING (false) WITH CHECK (false);
CREATE POLICY "No direct access to telegram_admins" ON public.telegram_admins USING (false) WITH CHECK (false);
CREATE POLICY "No direct access to telegram_notifications" ON public.telegram_notifications USING (false) WITH CHECK (false);
CREATE POLICY "No direct client access to personal staking offers" ON public.staking_personal_offers TO anon, authenticated USING (false) WITH CHECK (false);
CREATE POLICY "No direct client access to stakes" ON public.stakes FOR SELECT USING (false);
CREATE POLICY "Owned characters readable" ON public.pvp_character_owned FOR SELECT USING (true);
CREATE POLICY "Users can view own roles" ON public.user_roles FOR SELECT USING ((auth.uid() = user_id));
ALTER TABLE public.ad_watch_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_generations ENABLE ROW LEVEL SECURITY;
CREATE POLICY ai_generations_service_only ON public.ai_generations TO service_role USING (true) WITH CHECK (true);
ALTER TABLE public.ai_smart_offers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_subscriptions ENABLE ROW LEVEL SECURITY;
CREATE POLICY ai_subscriptions_service_only ON public.ai_subscriptions TO service_role USING (true) WITH CHECK (true);
ALTER TABLE public.attacks ENABLE ROW LEVEL SECURITY;
CREATE POLICY "attacks readable" ON public.attacks FOR SELECT TO anon, authenticated USING (true);
ALTER TABLE public.auto_notification_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.battle_inventory ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.characters ENABLE ROW LEVEL SECURITY;
CREATE POLICY "characters readable" ON public.characters FOR SELECT TO anon, authenticated USING (true);
ALTER TABLE public.crash_notification_log ENABLE ROW LEVEL SECURITY;
CREATE POLICY "game notifications readable" ON public.game_notifications FOR SELECT TO anon, authenticated USING (true);
ALTER TABLE public.game_bets ENABLE ROW LEVEL SECURITY;
CREATE POLICY game_bets_readonly ON public.game_bets FOR SELECT USING (true);
ALTER TABLE public.game_crash_rounds ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.game_notifications ENABLE ROW LEVEL SECURITY;
CREATE POLICY "inventory readable" ON public.battle_inventory FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "match players readable" ON public.pvp_match_players FOR SELECT USING (true);
CREATE POLICY "matches readable" ON public.pvp_matches FOR SELECT USING (true);
CREATE POLICY "mining readable" ON public.mining_sessions FOR SELECT TO anon, authenticated USING (true);
ALTER TABLE public.mining_reminders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mining_sessions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "owned weapons readable" ON public.pvp_weapon_owned FOR SELECT USING (true);
ALTER TABLE public.prize_broadcast_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "pvp stats readable" ON public.pvp_stats FOR SELECT USING (true);
ALTER TABLE public.pvp_character_owned ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pvp_characters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pvp_match_players ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pvp_matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pvp_stats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pvp_weapon_owned ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pvp_weapons ENABLE ROW LEVEL SECURITY;
CREATE POLICY "referral rewards readable" ON public.referral_rewards FOR SELECT TO anon, authenticated USING (true);
ALTER TABLE public.referral_rewards ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.servers ENABLE ROW LEVEL SECURITY;
CREATE POLICY "servers readable" ON public.servers FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "service role manages mining reminders" ON public.mining_reminders TO service_role USING (true) WITH CHECK (true);
CREATE POLICY "service role manages prize broadcast log" ON public.prize_broadcast_log TO service_role USING (true) WITH CHECK (true);
CREATE POLICY "service role manages smart offers" ON public.ai_smart_offers TO service_role USING (true) WITH CHECK (true);
CREATE POLICY "service role manages star payments" ON public.star_payments TO service_role USING (true) WITH CHECK (true);
CREATE POLICY "service role only" ON public.telegram_task_drafts TO service_role USING (true) WITH CHECK (true);
ALTER TABLE public.stakes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.staking_personal_offers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.staking_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.star_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tasks ENABLE ROW LEVEL SECURITY;
CREATE POLICY "tasks readable" ON public.tasks FOR SELECT TO anon, authenticated USING (true);
ALTER TABLE public.telegram_admins ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.telegram_notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.telegram_task_drafts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ton_payment_intents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_nfts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_servers ENABLE ROW LEVEL SECURITY;
CREATE POLICY "user_servers readable" ON public.user_servers FOR SELECT TO anon, authenticated USING (true);
ALTER TABLE public.user_tasks ENABLE ROW LEVEL SECURITY;
CREATE POLICY "user_tasks readable" ON public.user_tasks FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "weapons are public" ON public.pvp_weapons FOR SELECT USING (true);

