--
-- PostgreSQL database dump
--

\restrict yK81mXwIYa9sFA7Q1EYXJsKOWq0fRadRgm6QZzcIgQ8muYkJlHokX2bxcJdXLIn

-- Dumped from database version 17.12
-- Dumped by pg_dump version 17.12

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: public; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA public;


--
-- Name: app_role; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.app_role AS ENUM (
    'admin',
    'user'
);


--
-- Name: __exec_sql(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.__exec_sql(sql text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  EXECUTE sql;
END;
$$;


--
-- Name: ad_watch_claim(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.ad_watch_claim(_telegram_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_uid uuid; v_count integer; v_p public.profiles%ROWTYPE;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'NO_PROFILE'); END IF;

  UPDATE public.ad_watch_progress
     SET ads_watched = ads_watched - 500,
         total_claims = total_claims + 1,
         updated_at = now()
   WHERE user_id = v_uid AND ads_watched >= 500
  RETURNING ads_watched INTO v_count;

  IF NOT FOUND THEN
    SELECT COALESCE(ads_watched, 0) INTO v_count FROM public.ad_watch_progress WHERE user_id = v_uid;
    RETURN jsonb_build_object('success', false, 'error', 'NOT_ENOUGH_ADS', 'adsWatched', COALESCE(v_count, 0));
  END IF;

  UPDATE public.profiles SET ton_balance = ton_balance + 0.5 WHERE id = v_uid;
  SELECT * INTO v_p FROM public.profiles WHERE id = v_uid;

  RETURN jsonb_build_object('success', true, 'rewardAmount', 0.5, 'rewardType', 'ton', 'adsWatched', v_count,
    'balances', jsonb_build_object('siri', v_p.siri_balance, 'ton', v_p.ton_balance, 'usdt', v_p.usdt_balance));
END; $$;


--
-- Name: ad_watch_claim(bigint, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.ad_watch_claim(_telegram_id bigint, _tier text DEFAULT 'a'::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_uid uuid; v_count integer; v_p public.profiles%ROWTYPE; v_goal integer; v_reward numeric;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'NO_PROFILE'); END IF;

  IF _tier = 'b' THEN
    v_goal := 1000; v_reward := 5;
    UPDATE public.ad_watch_progress
       SET ads_watched_b = ads_watched_b - v_goal,
           total_claims_b = total_claims_b + 1,
           updated_at = now()
     WHERE user_id = v_uid AND ads_watched_b >= v_goal
    RETURNING ads_watched_b INTO v_count;
  ELSE
    v_goal := 500; v_reward := 0.5;
    UPDATE public.ad_watch_progress
       SET ads_watched = ads_watched - v_goal,
           total_claims = total_claims + 1,
           updated_at = now()
     WHERE user_id = v_uid AND ads_watched >= v_goal
    RETURNING ads_watched INTO v_count;
  END IF;

  IF NOT FOUND THEN
    IF _tier = 'b' THEN
      SELECT COALESCE(ads_watched_b, 0) INTO v_count FROM public.ad_watch_progress WHERE user_id = v_uid;
    ELSE
      SELECT COALESCE(ads_watched, 0) INTO v_count FROM public.ad_watch_progress WHERE user_id = v_uid;
    END IF;
    RETURN jsonb_build_object('success', false, 'error', 'NOT_ENOUGH_ADS', 'adsWatched', COALESCE(v_count, 0));
  END IF;

  UPDATE public.profiles SET ton_balance = ton_balance + v_reward WHERE id = v_uid;
  SELECT * INTO v_p FROM public.profiles WHERE id = v_uid;

  RETURN jsonb_build_object('success', true, 'rewardAmount', v_reward, 'rewardType', 'ton', 'adsWatched', v_count,
    'balances', jsonb_build_object('siri', v_p.siri_balance, 'ton', v_p.ton_balance, 'usdt', v_p.usdt_balance));
END; $$;


--
-- Name: ad_watch_get_progress(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.ad_watch_get_progress(_telegram_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_uid uuid; v_r public.ad_watch_progress%ROWTYPE;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('success', false, 'adsWatched', 0, 'totalClaims', 0, 'adsWatchedB', 0, 'totalClaimsB', 0); END IF;
  SELECT * INTO v_r FROM public.ad_watch_progress WHERE user_id = v_uid;
  RETURN jsonb_build_object(
    'success', true,
    'adsWatched', COALESCE(v_r.ads_watched, 0),
    'totalClaims', COALESCE(v_r.total_claims, 0),
    'adsWatchedB', COALESCE(v_r.ads_watched_b, 0),
    'totalClaimsB', COALESCE(v_r.total_claims_b, 0)
  );
END; $$;


--
-- Name: ad_watch_increment(bigint, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.ad_watch_increment(_telegram_id bigint, _tier text DEFAULT 'a'::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_uid uuid; v_a integer; v_b integer; v_last timestamptz;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('success', false, 'adsWatched', 0, 'adsWatchedB', 0); END IF;

  SELECT updated_at, ads_watched, ads_watched_b INTO v_last, v_a, v_b
  FROM public.ad_watch_progress WHERE user_id = v_uid;

  IF v_last IS NOT NULL AND v_last > now() - interval '10 seconds' THEN
    RETURN jsonb_build_object('success', false, 'error', 'too_fast',
      'adsWatched', COALESCE(v_a, 0), 'adsWatchedB', COALESCE(v_b, 0));
  END IF;

  IF _tier = 'b' THEN
    INSERT INTO public.ad_watch_progress (user_id, ads_watched_b)
    VALUES (v_uid, 1)
    ON CONFLICT (user_id) DO UPDATE
      SET ads_watched_b = LEAST(public.ad_watch_progress.ads_watched_b + 1, 1000), updated_at = now()
    RETURNING ads_watched, ads_watched_b INTO v_a, v_b;
  ELSE
    INSERT INTO public.ad_watch_progress (user_id, ads_watched)
    VALUES (v_uid, 1)
    ON CONFLICT (user_id) DO UPDATE
      SET ads_watched = LEAST(public.ad_watch_progress.ads_watched + 1, 500), updated_at = now()
    RETURNING ads_watched, ads_watched_b INTO v_a, v_b;
  END IF;

  RETURN jsonb_build_object('success', true, 'adsWatched', COALESCE(v_a, 0), 'adsWatchedB', COALESCE(v_b, 0));
END; $$;


--
-- Name: admin_activate_character_for_telegram(bigint, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_activate_character_for_telegram(_telegram_id bigint, _character_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN RETURN jsonb_build_object('success', false); END IF;
  UPDATE public.characters SET is_active = false WHERE is_active = true;
  UPDATE public.characters SET is_active = true WHERE id = _character_id;
  RETURN jsonb_build_object('success', true);
END; $$;


--
-- Name: admin_activate_reward_for_telegram(bigint, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_activate_reward_for_telegram(_telegram_id bigint, _reward_amount numeric) RETURNS jsonb
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$ SELECT jsonb_build_object('updated', 0, 'disabled', true) $$;


--
-- Name: admin_broadcast_notification_for_telegram(bigint, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_broadcast_notification_for_telegram(_telegram_id bigint, _title text, _message text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_count integer;
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN RETURN jsonb_build_object('success', false); END IF;
  INSERT INTO public.game_notifications (user_id, title, message)
  SELECT id, _title, _message FROM public.profiles WHERE telegram_id IS NOT NULL AND is_banned = false;
  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN jsonb_build_object('success', true, 'queued', v_count);
END; $$;


--
-- Name: admin_cleanup_expired_rewards(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_cleanup_expired_rewards() RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _cleaned integer := 0;
BEGIN
  UPDATE public.profiles
  SET reward_balance = 0, reward_expires_at = NULL
  WHERE reward_expires_at IS NOT NULL AND reward_expires_at <= now() AND reward_balance > 0;

  GET DIAGNOSTICS _cleaned = ROW_COUNT;

  RETURN jsonb_build_object('success', true, 'cleaned', _cleaned);
END;
$$;


--
-- Name: admin_create_character_for_telegram(bigint, text, text, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_create_character_for_telegram(_telegram_id bigint, _name text, _image_url text, _max_hp integer) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _character_id UUID;
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'FORBIDDEN');
  END IF;

  INSERT INTO public.characters (name, image_url, max_hp, current_hp, is_active)
  VALUES (
    COALESCE(_name, 'Unnamed Boss'),
    COALESCE(_image_url, 'monster-1'),
    GREATEST(COALESCE(_max_hp, 100), 1),
    GREATEST(COALESCE(_max_hp, 100), 1),
    false
  )
  RETURNING id INTO _character_id;

  RETURN jsonb_build_object('success', true, 'characterId', _character_id);
END;
$$;


--
-- Name: admin_create_character_for_telegram(bigint, text, text, bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_create_character_for_telegram(_telegram_id bigint, _name text, _image_url text, _max_hp bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_id uuid;
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN RETURN jsonb_build_object('success', false); END IF;
  INSERT INTO public.characters (name, image_url, max_hp, current_hp) VALUES (_name, _image_url, _max_hp, _max_hp) RETURNING id INTO v_id;
  RETURN jsonb_build_object('success', true, 'characterId', v_id);
END; $$;


--
-- Name: admin_create_server_for_telegram(bigint, text, text, numeric, text, integer, integer, numeric, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_create_server_for_telegram(_telegram_id bigint, _name text, _image_url text, _price_ton numeric, _rarity text, _mining_boost integer, _attack_boost integer, _ton_mining_rate numeric, _usdt_mining_rate numeric) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _server_id UUID;
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'FORBIDDEN');
  END IF;

  INSERT INTO public.servers (
    name,
    image_url,
    price_ton,
    rarity,
    mining_boost,
    attack_boost,
    ton_mining_rate,
    usdt_mining_rate,
    is_active
  ) VALUES (
    COALESCE(_name, 'Unnamed Server'),
    COALESCE(_image_url, 'server-1'),
    GREATEST(COALESCE(_price_ton, 0.15), 0.15),
    LOWER(COALESCE(_rarity, 'common')),
    COALESCE(_mining_boost, 0),
    COALESCE(_attack_boost, 0),
    COALESCE(_ton_mining_rate, 0),
    GREATEST(COALESCE(_usdt_mining_rate, 0.3), 0.3),
    true
  )
  RETURNING id INTO _server_id;

  RETURN jsonb_build_object('success', true, 'serverId', _server_id);
END;
$$;


--
-- Name: admin_create_server_for_telegram(bigint, text, text, numeric, text, numeric, numeric, numeric, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_create_server_for_telegram(_telegram_id bigint, _name text, _image_url text, _price_ton numeric, _rarity text, _mining_boost numeric, _attack_boost numeric, _ton_mining_rate numeric, _usdt_mining_rate numeric) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_id uuid;
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN RETURN jsonb_build_object('success', false); END IF;
  INSERT INTO public.servers (name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate)
  VALUES (_name, _image_url, _price_ton, _rarity, _mining_boost, _attack_boost, _ton_mining_rate, _usdt_mining_rate)
  RETURNING id INTO v_id;
  RETURN jsonb_build_object('success', true, 'serverId', v_id);
END; $$;


--
-- Name: admin_delete_task_for_telegram(bigint, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_delete_task_for_telegram(_telegram_id bigint, _task_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN RETURN jsonb_build_object('success', false); END IF;
  DELETE FROM public.tasks WHERE id = _task_id;
  RETURN jsonb_build_object('success', true);
END; $$;


--
-- Name: admin_get_dashboard_for_telegram(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_get_dashboard_for_telegram(_telegram_id bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'forbidden');
  END IF;
  RETURN jsonb_build_object('success', true,
    'users', COALESCE((SELECT jsonb_agg(to_jsonb(u)) FROM (SELECT id, telegram_id, first_name, username, photo_url, siri_balance, ton_balance, usdt_balance, is_banned, created_at FROM public.profiles WHERE telegram_id IS NOT NULL ORDER BY created_at DESC LIMIT 200) u), '[]'::jsonb),
    'tasks', COALESCE((SELECT jsonb_agg(to_jsonb(t)) FROM (SELECT * FROM public.tasks ORDER BY is_pinned DESC, created_at DESC) t), '[]'::jsonb),
    'characters', COALESCE((SELECT jsonb_agg(to_jsonb(c)) FROM (SELECT * FROM public.characters ORDER BY created_at DESC) c), '[]'::jsonb),
    'servers', COALESCE((SELECT jsonb_agg(to_jsonb(s)) FROM (SELECT * FROM public.servers ORDER BY price_ton) s), '[]'::jsonb),
    'transactions', COALESCE((SELECT jsonb_agg(to_jsonb(x)) FROM (SELECT * FROM public.transactions ORDER BY created_at DESC LIMIT 100) x), '[]'::jsonb),
    'notifications', COALESCE((SELECT jsonb_agg(to_jsonb(n)) FROM (SELECT * FROM public.game_notifications ORDER BY created_at DESC LIMIT 50) n), '[]'::jsonb),
    'stats', jsonb_build_object(
      'total_users', (SELECT count(*) FROM public.profiles WHERE telegram_id IS NOT NULL),
      'total_transactions', (SELECT count(*) FROM public.transactions),
      'total_ton_volume', COALESCE((SELECT sum(amount) FROM public.transactions WHERE currency = 'ton' AND status = 'completed'), 0),
      'active_miners', (SELECT count(*) FROM public.mining_sessions WHERE claimed = false AND ends_at > now()),
      'total_attacks', (SELECT count(*) FROM public.attacks)));
END; $$;


--
-- Name: admin_pin_task_for_telegram(bigint, uuid, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_pin_task_for_telegram(_telegram_id bigint, _task_id uuid, _is_pinned boolean) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN RETURN jsonb_build_object('success', false); END IF;
  UPDATE public.tasks SET is_pinned = _is_pinned WHERE id = _task_id;
  RETURN jsonb_build_object('success', true);
END; $$;


--
-- Name: admin_set_welcome_image_for_telegram(bigint, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_set_welcome_image_for_telegram(_telegram_id bigint, _url text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'not_admin');
  END IF;
  UPDATE public.telegram_admins SET welcome_image_url = _url WHERE telegram_id = _telegram_id;
  RETURN jsonb_build_object('success', true);
END; $$;


--
-- Name: admin_toggle_ban_for_telegram(bigint, uuid, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_toggle_ban_for_telegram(_telegram_id bigint, _profile_id uuid, _is_banned boolean) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN RETURN jsonb_build_object('success', false); END IF;
  UPDATE public.profiles SET is_banned = _is_banned WHERE id = _profile_id;
  RETURN jsonb_build_object('success', true);
END; $$;


--
-- Name: admin_toggle_task_for_telegram(bigint, uuid, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_toggle_task_for_telegram(_telegram_id bigint, _task_id uuid, _is_active boolean) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN RETURN jsonb_build_object('success', false); END IF;
  UPDATE public.tasks SET is_active = _is_active WHERE id = _task_id;
  RETURN jsonb_build_object('success', true);
END; $$;


--
-- Name: admin_upsert_task_for_telegram(bigint, uuid, text, numeric, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_upsert_task_for_telegram(_telegram_id bigint, _task_id uuid, _title text, _reward_amount numeric, _reward_type text, _task_type text, _link text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_id uuid;
BEGIN
  IF NOT public.is_telegram_admin(_telegram_id) THEN RETURN jsonb_build_object('success', false); END IF;
  IF _task_id IS NULL THEN
    INSERT INTO public.tasks (title, reward_amount, reward_type, task_type, link)
    VALUES (_title, _reward_amount, _reward_type, _task_type, _link) RETURNING id INTO v_id;
  ELSE
    UPDATE public.tasks SET title = _title, reward_amount = _reward_amount, reward_type = _reward_type,
      task_type = _task_type, link = _link WHERE id = _task_id RETURNING id INTO v_id;
  END IF;
  RETURN jsonb_build_object('success', true, 'taskId', v_id);
END; $$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: ai_subscriptions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_subscriptions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    plan text DEFAULT 'free'::text NOT NULL,
    status text DEFAULT 'none'::text NOT NULL,
    expires_at timestamp with time zone,
    period_start timestamp with time zone DEFAULT now() NOT NULL,
    images_used integer DEFAULT 0 NOT NULL,
    videos_used integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ai_activate_plan(uuid, text, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.ai_activate_plan(_profile_id uuid, _plan text, _price numeric) RETURNS public.ai_subscriptions
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _bal numeric;
  _row public.ai_subscriptions;
BEGIN
  SELECT COALESCE(usdt_balance, 0) INTO _bal FROM public.profiles WHERE id = _profile_id FOR UPDATE;
  IF _bal IS NULL THEN
    RAISE EXCEPTION 'profile_not_found';
  END IF;
  IF _bal < _price THEN
    RAISE EXCEPTION 'insufficient_balance';
  END IF;

  UPDATE public.profiles SET usdt_balance = COALESCE(usdt_balance, 0) - _price WHERE id = _profile_id;

  INSERT INTO public.ai_subscriptions (profile_id, plan, status, expires_at, period_start, images_used, videos_used)
  VALUES (_profile_id, _plan, 'active', now() + interval '30 days', now(), 0, 0)
  ON CONFLICT (profile_id) DO UPDATE
    SET plan = EXCLUDED.plan,
        status = 'active',
        expires_at = now() + interval '30 days',
        period_start = now(),
        images_used = 0,
        videos_used = 0
  RETURNING * INTO _row;

  RETURN _row;
END;
$$;


--
-- Name: ai_activate_plan_with_intent(uuid, bigint, text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.ai_activate_plan_with_intent(_profile_id uuid, _telegram_id bigint, _plan text, _intent_id uuid) RETURNS public.ai_subscriptions
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_row public.ai_subscriptions;
BEGIN
  PERFORM public.consume_ton_intent(_intent_id, _telegram_id, 'ai_pro');
  SELECT * INTO v_row FROM public.ai_activate_plan(_profile_id, _plan, 0);
  RETURN v_row;
END; $$;


--
-- Name: ai_get_subscription(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.ai_get_subscription(_profile_id uuid) RETURNS public.ai_subscriptions
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT * FROM public.ai_subscriptions WHERE profile_id = _profile_id;
$$;


--
-- Name: all_prize_broadcast_targets(integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.all_prize_broadcast_targets(_limit integer DEFAULT 500, _offset integer DEFAULT 0) RETURNS TABLE(id uuid, telegram_id bigint, first_name text)
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$ SELECT NULL::uuid, NULL::bigint, NULL::text WHERE false $$;


--
-- Name: attach_referral_for_telegram(bigint, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.attach_referral_for_telegram(_telegram_id bigint, _code text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_uid uuid; v_ref uuid; v_current uuid;
BEGIN
  IF _code IS NULL OR length(trim(_code)) = 0 THEN
    RETURN jsonb_build_object('success', false, 'reason', 'no_code');
  END IF;

  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('success', false, 'reason', 'no_profile'); END IF;

  SELECT referred_by INTO v_current FROM public.profiles WHERE id = v_uid;
  IF v_current IS NOT NULL THEN RETURN jsonb_build_object('success', false, 'reason', 'already_referred'); END IF;

  SELECT id INTO v_ref FROM public.profiles WHERE upper(referral_code) = upper(trim(_code)) LIMIT 1;
  IF v_ref IS NULL OR v_ref = v_uid THEN RETURN jsonb_build_object('success', false, 'reason', 'invalid_code'); END IF;

  UPDATE public.profiles SET referred_by = v_ref WHERE id = v_uid;
  RETURN jsonb_build_object('success', true, 'referrerId', v_ref);
END; $$;


--
-- Name: auto_activate_next_character(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.auto_activate_next_character() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _next_id UUID;
BEGIN
  IF OLD.is_active = true AND NEW.is_active = false AND NEW.current_hp <= 0 THEN
    SELECT id INTO _next_id
    FROM public.characters
    WHERE id != NEW.id AND is_active = false
    ORDER BY random()
    LIMIT 1;

    IF _next_id IS NOT NULL THEN
      UPDATE public.characters
      SET is_active = true,
          current_hp = max_hp,
          defeated_by = NULL,
          ton_pool = 0,
          updated_at = now()
      WHERE id = _next_id;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;


--
-- Name: complete_task_for_telegram(bigint, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.complete_task_for_telegram(_telegram_id bigint, _task_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_uid uuid; v_t public.tasks%ROWTYPE; v_p public.profiles%ROWTYPE; v_new boolean := true;
  v_ver text; v_n integer;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('success', false); END IF;
  SELECT * INTO v_t FROM public.tasks WHERE id = _task_id AND is_active = true;
  IF NOT FOUND THEN RETURN jsonb_build_object('success', false, 'error', 'TASK_NOT_FOUND'); END IF;

  v_ver := COALESCE(v_t.verification_type, 'none');

  IF v_ver = 'referral_count' THEN
    SELECT COUNT(*) INTO v_n FROM public.profiles WHERE referred_by = v_uid;
    IF v_n < 3 THEN RETURN jsonb_build_object('success', false, 'error', 'NEED_3_REFERRALS', 'current', v_n, 'required', 3); END IF;
  ELSIF v_ver = 'mining_hours' THEN
    SELECT COUNT(*) INTO v_n FROM public.mining_sessions WHERE user_id = v_uid AND claimed = true;
    IF v_n < 3 THEN RETURN jsonb_build_object('success', false, 'error', 'NEED_3_MINING_SESSIONS', 'current', v_n, 'required', 3); END IF;
  ELSIF v_ver = 'server_purchase' THEN
    SELECT COUNT(*) INTO v_n FROM public.user_servers WHERE user_id = v_uid;
    IF v_n < 1 THEN RETURN jsonb_build_object('success', false, 'error', 'NEED_SERVER_PURCHASE', 'current', v_n, 'required', 1); END IF;
  ELSIF v_ver = 'kill_monster' THEN
    SELECT COUNT(*) INTO v_n FROM public.attacks WHERE user_id = v_uid AND is_killing_blow = true;
    IF v_n < 1 THEN RETURN jsonb_build_object('success', false, 'error', 'NEED_MONSTER_KILL', 'current', v_n, 'required', 1); END IF;
  END IF;

  INSERT INTO public.user_tasks (user_id, task_id, reward_amount, reward_type)
  VALUES (v_uid, _task_id, v_t.reward_amount, v_t.reward_type)
  ON CONFLICT (user_id, task_id) DO NOTHING;
  IF NOT FOUND THEN v_new := false; END IF;

  IF v_new THEN
    UPDATE public.profiles SET
      siri_balance = siri_balance + CASE WHEN v_t.reward_type = 'siri' THEN v_t.reward_amount ELSE 0 END,
      ton_balance  = ton_balance  + CASE WHEN v_t.reward_type = 'ton'  THEN v_t.reward_amount ELSE 0 END,
      usdt_balance = usdt_balance + CASE WHEN v_t.reward_type = 'usdt' THEN v_t.reward_amount ELSE 0 END
    WHERE id = v_uid;
  END IF;

  SELECT * INTO v_p FROM public.profiles WHERE id = v_uid;
  RETURN jsonb_build_object('success', true, 'alreadyCompleted', NOT v_new,
    'rewardAmount', v_t.reward_amount, 'rewardType', v_t.reward_type,
    'balances', jsonb_build_object('siri', v_p.siri_balance, 'ton', v_p.ton_balance, 'usdt', v_p.usdt_balance));
END; $$;


--
-- Name: consume_ton_intent(uuid, bigint, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.consume_ton_intent(_intent_id uuid, _telegram_id bigint, _action text) RETURNS numeric
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_row public.ton_payment_intents%ROWTYPE;
BEGIN
  SELECT * INTO v_row FROM public.ton_payment_intents
  WHERE id = _intent_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'intent_not_found'; END IF;
  IF v_row.telegram_id <> _telegram_id THEN RAISE EXCEPTION 'intent_owner_mismatch'; END IF;
  IF v_row.action <> _action THEN RAISE EXCEPTION 'intent_action_mismatch'; END IF;
  IF v_row.status <> 'confirmed' THEN RAISE EXCEPTION 'intent_not_confirmed'; END IF;
  IF v_row.credited_at IS NOT NULL THEN RAISE EXCEPTION 'intent_already_used'; END IF;

  UPDATE public.ton_payment_intents SET credited_at = now() WHERE id = _intent_id;
  RETURN round(v_row.amount_nano::numeric / 1000000000, 9);
END; $$;


--
-- Name: create_smart_offer_for_telegram(bigint, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_smart_offer_for_telegram(_telegram_id bigint, _surface text DEFAULT 'general'::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_focus text := CASE WHEN _surface IN ('servers','shop','ai','general') THEN _surface ELSE 'general' END;
  v_spent numeric := 0;
  v_payments int := 0;
  v_bonus numeric;
  v_headline text;
  v_message text;
  v_existing record;
  v_profile uuid;
BEGIN
  IF _telegram_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'NO_TELEGRAM_ID');
  END IF;

  SELECT * INTO v_existing
  FROM public.ai_smart_offers
  WHERE telegram_id = _telegram_id AND expires_at > now()
  ORDER BY created_at DESC
  LIMIT 1;

  IF v_existing.id IS NOT NULL THEN
    RETURN jsonb_build_object('success', true, 'bonus_pct', v_existing.bonus_pct, 'headline', v_existing.headline,
                              'message', v_existing.message, 'cta', v_existing.cta, 'existing', true);
  END IF;

  SELECT id INTO v_profile FROM public.profiles WHERE telegram_id = _telegram_id LIMIT 1;

  IF v_profile IS NOT NULL THEN
    SELECT COALESCE(SUM(amount), 0), COUNT(*) INTO v_spent, v_payments
    FROM public.transactions
    WHERE user_id = v_profile AND status = 'completed' AND currency = 'ton';
  END IF;

  v_bonus := LEAST(15, GREATEST(3, ROUND(3 + (v_payments * 1.5) + LEAST(6, v_spent))));

  v_headline := CASE v_focus
    WHEN 'servers' THEN 'Extra ' || v_bonus || '% off servers'
    WHEN 'shop' THEN 'Extra ' || v_bonus || '% off battle gear'
    WHEN 'ai' THEN 'Extra ' || v_bonus || '% off AI credits'
    ELSE 'Extra ' || v_bonus || '% off today'
  END;

  v_message := 'Personal bonus unlocked for the next 24 hours. It stacks on top of your member discount.';

  INSERT INTO public.ai_smart_offers (telegram_id, bonus_pct, headline, message, cta, focus, context, expires_at)
  VALUES (_telegram_id, v_bonus, v_headline, v_message, 'Claim now', v_focus,
          jsonb_build_object('spent_ton', v_spent, 'payments', v_payments, 'source', 'rpc'),
          now() + interval '24 hours');

  RETURN jsonb_build_object('success', true, 'bonus_pct', v_bonus, 'headline', v_headline, 'message', v_message, 'cta', 'Claim now');
END;
$$;


--
-- Name: credit_ton_deposit_with_intent(bigint, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.credit_ton_deposit_with_intent(_telegram_id bigint, _intent_id uuid, _wallet_address text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_profile uuid; v_amount numeric; v_tx uuid; v_hash text; v_balance numeric;
BEGIN
  SELECT id INTO v_profile FROM public.profiles WHERE telegram_id = _telegram_id LIMIT 1;
  IF v_profile IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'no_profile'); END IF;
  BEGIN
    v_amount := public.consume_ton_intent(_intent_id, _telegram_id, 'deposit');
  EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'error', SQLERRM);
  END;
  SELECT tx_hash INTO v_hash FROM public.ton_payment_intents WHERE id = _intent_id;
  UPDATE public.profiles SET ton_balance = COALESCE(ton_balance, 0) + v_amount
  WHERE id = v_profile RETURNING ton_balance INTO v_balance;
  INSERT INTO public.transactions (user_id, type, amount, currency, status, wallet_address, tx_hash)
  VALUES (v_profile, 'deposit', v_amount, 'ton', 'completed', _wallet_address, v_hash)
  RETURNING id INTO v_tx;
  RETURN jsonb_build_object('success', true, 'amount', v_amount, 'transactionId', v_tx, 'tonBalance', v_balance);
END; $$;


--
-- Name: ensure_monthly_prize(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.ensure_monthly_prize() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF NEW.reward_balance IS NULL OR NEW.reward_balance < 10000 THEN
    NEW.reward_balance := 10000;
  END IF;
  IF NEW.reward_expires_at IS NULL OR NEW.reward_expires_at <= now() THEN
    NEW.reward_expires_at := now() + interval '72 hours';
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: expire_prize_rewards(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.expire_prize_rewards() RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  n integer;
BEGIN
  UPDATE public.profiles
  SET reward_balance = 0
  WHERE reward_balance > 0
    AND reward_expires_at IS NOT NULL
    AND reward_expires_at <= now();
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END;
$$;


--
-- Name: game_crash_cashout(bigint, uuid, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_crash_cashout(_telegram_id bigint, _bet_id uuid, _at numeric) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _bet game_bets%ROWTYPE;
  _crash numeric;
  _elapsed double precision;
  _allowed numeric;
  _mult numeric := 0;
  _payout numeric := 0;
  _bal numeric;
BEGIN
  SELECT * INTO _bet FROM game_bets
  WHERE id = _bet_id AND telegram_id = _telegram_id AND status = 'open' AND game_slug = 'crash'
  FOR UPDATE;

  IF _bet.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'bet_not_found');
  END IF;

  _crash := (_bet.meta->>'crash')::numeric;
  _elapsed := EXTRACT(EPOCH FROM (now() - _bet.created_at));
  _allowed := round((power(1.07::numeric, LEAST(_elapsed, 120)::numeric) * 1.02), 4);

  _mult := LEAST(COALESCE(_at, 0), _allowed);

  IF _mult >= 1.01 AND _mult < _crash THEN
    _payout := round(_bet.stake * _mult, 6);
    UPDATE profiles SET ton_balance = ton_balance + _payout WHERE telegram_id = _telegram_id;
  ELSE
    _mult := 0;
  END IF;

  UPDATE game_bets
    SET status = CASE WHEN _payout > 0 THEN 'won' ELSE 'lost' END,
        payout = _payout,
        multiplier = _mult,
        settled_at = now()
  WHERE id = _bet.id;

  SELECT ton_balance INTO _bal FROM profiles WHERE telegram_id = _telegram_id;

  RETURN jsonb_build_object('success', true, 'multiplier', _mult, 'payout', _payout, 'crash', _crash, 'balance', _bal);
END;
$$;


--
-- Name: game_crash_history(integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_crash_history(_limit integer DEFAULT 12) RETURNS TABLE(round_id bigint, crash_multiplier numeric)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT r.round_id, r.crash_multiplier
  FROM public.game_crash_rounds r
  ORDER BY r.round_id DESC
  LIMIT LEAST(GREATEST(_limit, 1), 50)
$$;


--
-- Name: game_crash_pick(double precision, double precision); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_crash_pick(_u double precision, _v double precision) RETURNS numeric
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO 'public'
    AS $$
DECLARE _c numeric;
BEGIN
  -- ~60% of rounds bust early (loss zone), ~40% run higher, hard cap 500x.
  IF _u < 0.06 THEN
    RETURN 1.00;
  ELSIF _u < 0.62 THEN
    RETURN round((1.01 + _v * 0.54)::numeric, 2);
  END IF;
  _c := (0.97 / GREATEST(1.0 - _v, 0.0019))::numeric;
  RETURN round(LEAST(500, GREATEST(1.56, _c)), 2);
END;
$$;


--
-- Name: game_crash_players(bigint, integer, bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_crash_players(_round bigint, _limit integer DEFAULT 8, _exclude bigint DEFAULT NULL::bigint) RETURNS TABLE(name text, photo_url text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT
    COALESCE(NULLIF(btrim(p.first_name), ''), NULLIF(btrim(p.username), ''), 'Player') AS name,
    p.photo_url
  FROM public.profiles p
  WHERE p.telegram_id IS NOT NULL
    AND (_exclude IS NULL OR p.telegram_id <> _exclude)
    AND COALESCE(p.is_banned, false) = false
    AND NULLIF(btrim(p.photo_url), '') IS NOT NULL
  ORDER BY md5(p.telegram_id::text || '-' || _round::text)
  LIMIT LEAST(GREATEST(_limit, 1), 20)
$$;


--
-- Name: game_crash_round_result(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_crash_round_result(_round_id bigint) RETURNS numeric
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _crash numeric;
  _u double precision;
  _v double precision;
BEGIN
  SELECT crash_multiplier INTO _crash FROM public.game_crash_rounds WHERE round_id = _round_id;
  IF _crash IS NOT NULL THEN RETURN _crash; END IF;

  _u := ('x' || substr(md5(_round_id::text || '-nova-crash-v2'), 1, 13))::bit(52)::bigint::double precision / 4503599627370496.0;
  _v := ('x' || substr(md5(_round_id::text || '-nova-crash-v2-b'), 1, 13))::bit(52)::bigint::double precision / 4503599627370496.0;
  _crash := public.game_crash_pick(_u, _v);

  INSERT INTO public.game_crash_rounds (round_id, crash_multiplier)
  VALUES (_round_id, _crash)
  ON CONFLICT (round_id) DO NOTHING;

  SELECT crash_multiplier INTO _crash FROM public.game_crash_rounds WHERE round_id = _round_id;
  RETURN _crash;
END;
$$;


--
-- Name: game_crash_start(bigint, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_crash_start(_telegram_id bigint, _stake numeric) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _bal numeric;
  _bet_id uuid;
  _crash numeric;
BEGIN
  IF _stake IS NULL OR _stake <= 0 OR _stake > 100 THEN
    RETURN jsonb_build_object('success', false, 'error', 'invalid_stake');
  END IF;

  SELECT ton_balance INTO _bal FROM profiles WHERE telegram_id = _telegram_id FOR UPDATE;
  IF _bal IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'no_profile'); END IF;
  IF _bal < _stake THEN RETURN jsonb_build_object('success', false, 'error', 'insufficient_funds'); END IF;

  _crash := public.game_crash_pick(random(), random());

  UPDATE profiles SET ton_balance = ton_balance - _stake WHERE telegram_id = _telegram_id;

  INSERT INTO game_bets (telegram_id, game_slug, stake, meta, status)
  VALUES (_telegram_id, 'crash', _stake, jsonb_build_object('crash', _crash), 'open')
  RETURNING id INTO _bet_id;

  SELECT ton_balance INTO _bal FROM profiles WHERE telegram_id = _telegram_id;
  RETURN jsonb_build_object('success', true, 'bet_id', _bet_id, 'balance', _bal);
END;
$$;


--
-- Name: game_crash_start(bigint, numeric, bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_crash_start(_telegram_id bigint, _stake numeric, _round_id bigint DEFAULT NULL::bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _bal numeric;
  _bet_id uuid;
  _crash numeric;
  _effective_round bigint;
BEGIN
  IF _stake IS NULL OR _stake <= 0 OR _stake > 100 THEN
    RETURN jsonb_build_object('success', false, 'error', 'invalid_stake');
  END IF;

  SELECT ton_balance INTO _bal FROM profiles WHERE telegram_id = _telegram_id FOR UPDATE;
  IF _bal IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'no_profile');
  END IF;
  IF _bal < _stake THEN
    RETURN jsonb_build_object('success', false, 'error', 'insufficient_funds');
  END IF;

  _effective_round := COALESCE(_round_id, floor(extract(epoch FROM now()) / 15)::bigint);
  _crash := public.game_crash_round_result(_effective_round);

  UPDATE profiles SET ton_balance = ton_balance - _stake WHERE telegram_id = _telegram_id;

  INSERT INTO game_bets (telegram_id, game_slug, stake, meta, status)
  VALUES (_telegram_id, 'crash', _stake, jsonb_build_object('crash', _crash, 'round_id', _effective_round), 'open')
  RETURNING id INTO _bet_id;

  SELECT ton_balance INTO _bal FROM profiles WHERE telegram_id = _telegram_id;

  RETURN jsonb_build_object('success', true, 'bet_id', _bet_id, 'balance', _bal, 'round_id', _effective_round);
END;
$$;


--
-- Name: game_create_own_profile(bigint, text, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_create_own_profile(_telegram_id bigint, _first_name text, _last_name text, _username text, _photo_url text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_id uuid;
  v_code text;
BEGIN
  IF _telegram_id IS NULL OR _telegram_id = 0 THEN
    RETURN NULL;
  END IF;

  SELECT id INTO v_id
  FROM public.profiles
  WHERE telegram_id = _telegram_id
  LIMIT 1;

  IF v_id IS NULL THEN
    v_code := upper('SIRI' || _telegram_id::text || to_char(clock_timestamp(), 'SSSSFF3'));

    INSERT INTO public.profiles (
      telegram_id,
      first_name,
      last_name,
      username,
      photo_url,
      referral_code,
      reward_balance,
      reward_expires_at
    )
    VALUES (
      _telegram_id,
      coalesce(nullif(_first_name, ''), 'Player'),
      coalesce(_last_name, ''),
      coalesce(_username, ''),
      coalesce(_photo_url, ''),
      v_code,
      10000,
      now() + interval '24 hours'
    )
    ON CONFLICT DO NOTHING;
  END IF;

  RETURN public.game_get_own_profile(_telegram_id);
END;
$$;


--
-- Name: game_create_transaction(bigint, text, numeric, text, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_create_transaction(_telegram_id bigint, _type text, _amount numeric, _currency text, _wallet_address text, _tx_hash text DEFAULT NULL::text, _status text DEFAULT 'pending'::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_profile uuid; v_id uuid;
BEGIN
  SELECT id INTO v_profile FROM public.profiles WHERE telegram_id = _telegram_id LIMIT 1;
  IF v_profile IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'no_profile'); END IF;
  IF _type NOT IN ('deposit','withdrawal','wallet_verification') THEN
    RETURN jsonb_build_object('success', false, 'error', 'bad_type');
  END IF;
  IF _amount IS NULL OR _amount <= 0 OR _amount > 1000000 THEN
    RETURN jsonb_build_object('success', false, 'error', 'bad_amount');
  END IF;
  IF _currency NOT IN ('ton','usdt','siri') THEN
    RETURN jsonb_build_object('success', false, 'error', 'bad_currency');
  END IF;
  INSERT INTO public.transactions (user_id, type, amount, currency, status, wallet_address, tx_hash)
  VALUES (v_profile, _type, _amount, _currency, 'pending', _wallet_address, _tx_hash)
  RETURNING id INTO v_id;
  RETURN jsonb_build_object('success', true, 'id', v_id);
END;
$$;


--
-- Name: game_credit_referral(uuid, numeric, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_credit_referral(_user_id uuid, _ton_paid numeric, _source text) RETURNS numeric
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_ref uuid; v_reward numeric := 0;
BEGIN
  SELECT referred_by INTO v_ref FROM public.profiles WHERE id = _user_id;
  IF v_ref IS NULL OR _ton_paid <= 0 THEN RETURN 0; END IF;
  v_reward := round(_ton_paid * 0.5, 6);
  UPDATE public.profiles SET ton_balance = ton_balance + v_reward WHERE id = v_ref;
  INSERT INTO public.referral_rewards (referrer_id, referred_user_id, source_type, ton_amount)
  VALUES (v_ref, _user_id, _source, v_reward);
  RETURN v_reward;
END; $$;


--
-- Name: game_get_own_profile(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_get_own_profile(_telegram_id bigint) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT to_jsonb(t) FROM (
    SELECT id, telegram_id, first_name, last_name, username, photo_url, referral_code,
           referred_by, siri_balance, ton_balance, usdt_balance, reward_balance, reward_expires_at
    FROM public.profiles WHERE telegram_id = _telegram_id LIMIT 1
  ) t;
$$;


--
-- Name: game_is_wallet_verified(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_is_wallet_verified(_telegram_id bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.transactions t
    JOIN public.profiles p ON p.id = t.user_id
    WHERE p.telegram_id = _telegram_id
      AND t.type = 'wallet_verification' AND t.status = 'completed'
  );
$$;


--
-- Name: game_place_bet_for_telegram(bigint, text, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_place_bet_for_telegram(_telegram_id bigint, _game_slug text, _stake numeric) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _bal numeric;
  _bet_id uuid;
BEGIN
  IF _stake IS NULL OR _stake <= 0 OR _stake > 100 THEN
    RETURN jsonb_build_object('success', false, 'error', 'invalid_stake');
  END IF;

  SELECT ton_balance INTO _bal FROM profiles WHERE telegram_id = _telegram_id FOR UPDATE;
  IF _bal IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'no_profile');
  END IF;
  IF _bal < _stake THEN
    RETURN jsonb_build_object('success', false, 'error', 'insufficient_funds');
  END IF;

  UPDATE profiles SET ton_balance = ton_balance - _stake WHERE telegram_id = _telegram_id;

  INSERT INTO game_bets (telegram_id, game_slug, stake)
  VALUES (_telegram_id, _game_slug, _stake)
  RETURNING id INTO _bet_id;

  RETURN jsonb_build_object('success', true, 'bet_id', _bet_id, 'balance', _bal - _stake);
END;
$$;


--
-- Name: game_play_round(bigint, text, numeric, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_play_round(_telegram_id bigint, _game_slug text, _stake numeric, _params jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _bal numeric;
  _mult numeric := 0;
  _payout numeric := 0;
  _outcome jsonb := '{}'::jsonb;
  _r double precision;
  _r2 double precision;
  _target numeric;
  _roll numeric;
  _pick text;
  _pocket int;
  _color text;
  _syms int[];
  _mtab numeric[] := ARRAY[3,4,5,8,12,20,40,100];
  _bet_id uuid;
BEGIN
  IF _stake IS NULL OR _stake <= 0 OR _stake > 100 THEN
    RETURN jsonb_build_object('success', false, 'error', 'invalid_stake');
  END IF;

  SELECT ton_balance INTO _bal FROM profiles WHERE telegram_id = _telegram_id FOR UPDATE;
  IF _bal IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'no_profile');
  END IF;
  IF _bal < _stake THEN
    RETURN jsonb_build_object('success', false, 'error', 'insufficient_funds');
  END IF;

  IF _game_slug = 'coinflip' THEN
    _pick := COALESCE(_params->>'side', 'heads');
    _r := random();
    _outcome := jsonb_build_object('side', CASE WHEN _r < 0.5 THEN 'heads' ELSE 'tails' END);
    IF (_outcome->>'side') = _pick THEN _mult := 1.96; END IF;

  ELSIF _game_slug = 'dice' THEN
    _target := COALESCE((_params->>'target')::numeric, 50);
    IF _target < 2 OR _target > 95 THEN
      RETURN jsonb_build_object('success', false, 'error', 'invalid_target');
    END IF;
    _roll := round((random() * 100)::numeric, 2);
    _outcome := jsonb_build_object('roll', _roll, 'target', _target);
    IF _roll < _target THEN _mult := round(96 / _target, 4); END IF;

  ELSIF _game_slug = 'roulette' THEN
    _pick := COALESCE(_params->>'color', 'red');
    _pocket := floor(random() * 37)::int;
    _color := CASE WHEN _pocket = 0 THEN 'green'
                   WHEN _pocket % 2 = 1 THEN 'red' ELSE 'black' END;
    _outcome := jsonb_build_object('pocket', _pocket, 'color', _color);
    IF _pick = _color THEN
      _mult := CASE WHEN _color = 'green' THEN 14 ELSE 1.94 END;
    END IF;

  ELSIF _game_slug = 'slots' THEN
    _syms := ARRAY[
      floor(random() * 8)::int,
      floor(random() * 8)::int,
      floor(random() * 8)::int
    ];
    _outcome := jsonb_build_object('reels', to_jsonb(_syms));
    IF _syms[1] = _syms[2] AND _syms[2] = _syms[3] THEN
      _mult := _mtab[_syms[1] + 1];
    ELSIF _syms[1] = _syms[2] OR _syms[2] = _syms[3] OR _syms[1] = _syms[3] THEN
      _mult := 1.8;
    END IF;

  ELSIF _game_slug = 'wheel' THEN
    _r := random();
    _mult := CASE
      WHEN _r < 0.40 THEN 0
      WHEN _r < 0.70 THEN 1.2
      WHEN _r < 0.88 THEN 1.8
      WHEN _r < 0.97 THEN 3
      WHEN _r < 0.995 THEN 8
      ELSE 25 END;
    _outcome := jsonb_build_object('segment', _mult);

  ELSE
    RETURN jsonb_build_object('success', false, 'error', 'unknown_game');
  END IF;

  _payout := round(_stake * _mult, 6);

  UPDATE profiles
    SET ton_balance = ton_balance - _stake + _payout
  WHERE telegram_id = _telegram_id;

  INSERT INTO game_bets (telegram_id, game_slug, stake, payout, multiplier, meta, status, settled_at)
  VALUES (_telegram_id, _game_slug, _stake, _payout, _mult, _outcome,
          CASE WHEN _payout > 0 THEN 'won' ELSE 'lost' END, now())
  RETURNING id INTO _bet_id;

  SELECT ton_balance INTO _bal FROM profiles WHERE telegram_id = _telegram_id;

  RETURN jsonb_build_object(
    'success', true,
    'bet_id', _bet_id,
    'multiplier', _mult,
    'payout', _payout,
    'outcome', _outcome,
    'balance', _bal
  );
END;
$$;


--
-- Name: game_profile_id(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_profile_id(_telegram_id bigint) RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT id FROM public.profiles WHERE telegram_id = _telegram_id AND is_banned = false LIMIT 1;
$$;


--
-- Name: game_public_profiles(uuid[]); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_public_profiles(_ids uuid[]) RETURNS TABLE(id uuid, username text, first_name text, photo_url text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT p.id, p.username, p.first_name, p.photo_url
  FROM public.profiles p
  WHERE p.id = ANY(coalesce(_ids, '{}'::uuid[]))
  LIMIT 500;
$$;


--
-- Name: game_settle_bet_for_telegram(bigint, uuid, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_settle_bet_for_telegram(_telegram_id bigint, _bet_id uuid, _won boolean) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _bet game_bets%ROWTYPE;
  _payout numeric := 0;
  _bal numeric;
BEGIN
  SELECT * INTO _bet FROM game_bets
  WHERE id = _bet_id AND telegram_id = _telegram_id AND status = 'open'
  FOR UPDATE;

  IF _bet.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'bet_not_found');
  END IF;

  IF _won THEN
    _payout := round(_bet.stake * 1.8, 6);
    UPDATE profiles SET ton_balance = ton_balance + _payout WHERE telegram_id = _telegram_id;
  END IF;

  UPDATE game_bets
  SET status = CASE WHEN _won THEN 'won' ELSE 'lost' END,
      payout = _payout,
      settled_at = now()
  WHERE id = _bet.id;

  SELECT ton_balance INTO _bal FROM profiles WHERE telegram_id = _telegram_id;

  RETURN jsonb_build_object('success', true, 'payout', _payout, 'balance', _bal);
END;
$$;


--
-- Name: game_touch_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.game_touch_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END; $$;


--
-- Name: get_battle_inventory_for_telegram(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_battle_inventory_for_telegram(_telegram_id bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_uid uuid;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN '[]'::jsonb; END IF;
  RETURN COALESCE((SELECT jsonb_agg(jsonb_build_object('id', b.id, 'category', b.category, 'package_key', b.package_key,
    'package_name', b.package_name, 'quantity', b.quantity, 'total_purchased', b.total_purchased, 'updated_at', b.updated_at))
    FROM public.battle_inventory b WHERE b.user_id = v_uid AND b.quantity > 0), '[]'::jsonb);
END; $$;


--
-- Name: get_payment_discount_for_telegram(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_payment_discount_for_telegram(_telegram_id bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_spent numeric := 0;
  v_count integer := 0;
  v_tier text := 'none';
  v_label text := 'Newcomer';
  v_pct numeric := 0;
  v_first boolean := false;
  v_next_pct numeric := NULL;
  v_next_at numeric := NULL;
  v_ai record;
  v_ai_pct numeric := 0;
BEGIN
  SELECT COALESCE(SUM(COALESCE(base_amount_nano, amount_nano)) / 1e9, 0), COUNT(*)
    INTO v_spent, v_count
  FROM public.ton_payment_intents
  WHERE telegram_id = _telegram_id AND status = 'confirmed';

  IF v_spent >= 100 THEN
    v_tier := 'diamond'; v_label := 'Diamond'; v_pct := 25;
  ELSIF v_spent >= 40 THEN
    v_tier := 'gold'; v_label := 'Gold'; v_pct := 15; v_next_pct := 25; v_next_at := 100;
  ELSIF v_spent >= 15 THEN
    v_tier := 'silver'; v_label := 'Silver'; v_pct := 10; v_next_pct := 15; v_next_at := 40;
  ELSIF v_spent >= 5 THEN
    v_tier := 'bronze'; v_label := 'Bronze'; v_pct := 5; v_next_pct := 10; v_next_at := 15;
  ELSE
    v_tier := 'none'; v_label := 'Newcomer'; v_pct := 0; v_next_pct := 5; v_next_at := 5;
  END IF;

  IF v_count = 0 THEN
    v_first := true;
    v_pct := GREATEST(v_pct, 20);
  END IF;

  SELECT * INTO v_ai
  FROM public.ai_smart_offers
  WHERE telegram_id = _telegram_id AND expires_at > now()
  ORDER BY created_at DESC
  LIMIT 1;

  IF v_ai.id IS NOT NULL THEN
    v_ai_pct := LEAST(GREATEST(COALESCE(v_ai.bonus_pct, 0), 0), 15);
  END IF;

  v_pct := LEAST(v_pct + v_ai_pct, 50);

  RETURN jsonb_build_object(
    'total_spent_ton', ROUND(v_spent, 4),
    'payments', v_count,
    'tier', v_tier,
    'tier_label', v_label,
    'discount_pct', v_pct,
    'first_purchase', v_first,
    'ai_bonus_pct', v_ai_pct,
    'ai_headline', COALESCE(v_ai.headline, ''),
    'ai_message', COALESCE(v_ai.message, ''),
    'ai_cta', COALESCE(v_ai.cta, ''),
    'ai_expires_at', v_ai.expires_at,
    'next_tier_pct', v_next_pct,
    'next_tier_ton', v_next_at,
    'remaining_to_next_ton', CASE WHEN v_next_at IS NULL THEN NULL ELSE GREATEST(ROUND(v_next_at - v_spent, 4), 0) END
  );
END;
$$;


--
-- Name: get_referral_summary_for_telegram(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_referral_summary_for_telegram(_telegram_id bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_uid uuid;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('count', 0, 'ton_earned', 0, 'users', '[]'::jsonb, 'rewards', '[]'::jsonb); END IF;
  RETURN jsonb_build_object(
    'count', (SELECT count(*) FROM public.profiles WHERE referred_by = v_uid),
    'ton_earned', COALESCE((SELECT sum(ton_amount) FROM public.referral_rewards WHERE referrer_id = v_uid), 0),
    'users', COALESCE((SELECT jsonb_agg(jsonb_build_object('id', p.id, 'first_name', p.first_name, 'username', p.username, 'photo_url', p.photo_url, 'joined_at', p.created_at) ORDER BY p.created_at DESC)
                       FROM public.profiles p WHERE p.referred_by = v_uid), '[]'::jsonb),
    'rewards', COALESCE((SELECT jsonb_agg(jsonb_build_object('id', r.id, 'source_type', r.source_type, 'ton_amount', r.ton_amount, 'created_at', r.created_at, 'referred_user_id', r.referred_user_id) ORDER BY r.created_at DESC)
                       FROM public.referral_rewards r WHERE r.referrer_id = v_uid), '[]'::jsonb));
END; $$;


--
-- Name: get_server_time(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_server_time() RETURNS timestamp with time zone
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT now();
$$;


--
-- Name: grant_prize_to_all(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.grant_prize_to_all() RETURNS jsonb
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$ SELECT jsonb_build_object('granted', 0, 'disabled', true) $$;


--
-- Name: grant_referral_reward(uuid, text, uuid, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.grant_referral_reward(_buyer_profile_id uuid, _source_type text, _source_id uuid, _ton_amount numeric) RETURNS numeric
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _referrer_id UUID;
  _reward NUMERIC := ROUND(GREATEST(COALESCE(_ton_amount, 0), 0) * 0.5, 4);
BEGIN
  IF _reward <= 0 THEN
    RETURN 0;
  END IF;

  SELECT referred_by INTO _referrer_id
  FROM public.profiles
  WHERE id = _buyer_profile_id;

  IF _referrer_id IS NULL THEN
    RETURN 0;
  END IF;

  INSERT INTO public.referral_rewards (
    referrer_id,
    referred_user_id,
    source_type,
    source_id,
    ton_amount
  ) VALUES (
    _referrer_id,
    _buyer_profile_id,
    _source_type,
    _source_id,
    _reward
  );

  UPDATE public.profiles
  SET ton_balance = COALESCE(ton_balance, 0) + _reward
  WHERE id = _referrer_id;

  PERFORM public.queue_telegram_notification(
    _referrer_id,
    'referral_reward',
    'Referral Reward',
    'You received ' || _reward || ' TON from a referral purchase.',
    jsonb_build_object(
      'source_type', _source_type,
      'source_id', _source_id,
      'amount', _reward,
      'buyer_profile_id', _buyer_profile_id
    )
  );

  RETURN _reward;
END;
$$;


--
-- Name: grant_welcome_prize(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.grant_welcome_prize(_telegram_id bigint) RETURNS jsonb
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$ SELECT jsonb_build_object('granted', false, 'disabled', true) $$;


--
-- Name: has_role(uuid, public.app_role); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.has_role(_user_id uuid, _role public.app_role) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles WHERE user_id = _user_id AND role = _role
  )
$$;


--
-- Name: is_telegram_admin(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.is_telegram_admin(_telegram_id bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT EXISTS (SELECT 1 FROM public.telegram_admins WHERE telegram_id = _telegram_id);
$$;


--
-- Name: next_prize_broadcast_targets(integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.next_prize_broadcast_targets(_limit integer) RETURNS TABLE(id uuid, telegram_id bigint, first_name text)
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$ SELECT NULL::uuid, NULL::bigint, NULL::text WHERE false $$;


--
-- Name: perform_attack_for_telegram(bigint, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.perform_attack_for_telegram(_telegram_id bigint, _attack_type text DEFAULT 'free'::text, _package_key text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_uid uuid; v_c public.characters%ROWTYPE; v_free int; v_dmg bigint; v_boost numeric := 1;
  v_ton numeric := 0; v_kill boolean := false; v_qty int;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'no_profile'); END IF;

  SELECT * INTO v_c FROM public.characters WHERE is_active = true ORDER BY updated_at DESC LIMIT 1 FOR UPDATE;
  IF NOT FOUND THEN RETURN jsonb_build_object('success', false, 'error', 'no_boss'); END IF;

  SELECT COALESCE(1 + SUM(s.attack_boost - 1), 1) INTO v_boost
    FROM public.user_servers us JOIN public.servers s ON s.id = us.server_id WHERE us.user_id = v_uid;

  SELECT count(*) INTO v_free FROM public.attacks
   WHERE user_id = v_uid AND attack_type = 'free' AND created_at >= date_trunc('day', now());

  IF _attack_type = 'free' OR _package_key IS NULL THEN
    IF v_free >= 3 THEN RETURN jsonb_build_object('success', false, 'error', 'no_free_attacks'); END IF;
    v_dmg := GREATEST(1, floor(100 * COALESCE(v_boost, 1)))::bigint;
  ELSE
    SELECT quantity INTO v_qty FROM public.battle_inventory WHERE user_id = v_uid AND package_key = _package_key FOR UPDATE;
    IF COALESCE(v_qty, 0) <= 0 THEN RETURN jsonb_build_object('success', false, 'error', 'no_items'); END IF;
    UPDATE public.battle_inventory SET quantity = quantity - 1 WHERE user_id = v_uid AND package_key = _package_key;
    v_dmg := GREATEST(1, floor(1000 * COALESCE(v_boost, 1)))::bigint;
  END IF;

  IF v_dmg >= v_c.current_hp THEN
    v_dmg := v_c.current_hp; v_kill := true;
    v_ton := round(v_c.ton_pool * 0.3, 6);
  ELSE
    v_ton := round(v_c.ton_pool * (v_dmg::numeric / GREATEST(v_c.max_hp, 1)) * 0.5, 6);
  END IF;

  UPDATE public.characters
     SET current_hp = GREATEST(0, current_hp - v_dmg),
         ton_pool = GREATEST(0, ton_pool - v_ton),
         is_active = CASE WHEN current_hp - v_dmg <= 0 THEN false ELSE is_active END
   WHERE id = v_c.id RETURNING * INTO v_c;

  INSERT INTO public.attacks (user_id, character_id, damage, attack_type, package_key, ton_reward, is_killing_blow)
  VALUES (v_uid, v_c.id, v_dmg, CASE WHEN _package_key IS NULL THEN 'free' ELSE _attack_type END, _package_key, v_ton, v_kill);

  IF v_ton > 0 THEN
    UPDATE public.profiles SET ton_balance = ton_balance + v_ton WHERE id = v_uid;
  END IF;

  SELECT count(*) INTO v_free FROM public.attacks
   WHERE user_id = v_uid AND attack_type = 'free' AND created_at >= date_trunc('day', now());

  RETURN jsonb_build_object('success', true, 'damage', v_dmg,
    'character', jsonb_build_object('id', v_c.id, 'name', v_c.name, 'current_hp', v_c.current_hp,
      'max_hp', v_c.max_hp, 'ton_pool', v_c.ton_pool, 'is_active', v_c.is_active),
    'inventory', public.get_battle_inventory_for_telegram(_telegram_id),
    'freeAttacksRemaining', GREATEST(0, 3 - v_free));
END; $$;


--
-- Name: purchase_battle_item_for_telegram(bigint, text, text, text, integer, numeric, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.purchase_battle_item_for_telegram(_telegram_id bigint, _category text, _package_key text, _package_name text, _quantity integer, _ton_paid numeric, _wallet_address text DEFAULT NULL::text, _tx_hash text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_uid uuid; v_tx uuid; v_ref numeric := 0;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('success', false); END IF;

  INSERT INTO public.battle_inventory (user_id, category, package_key, package_name, quantity, total_purchased)
  VALUES (v_uid, _category, _package_key, _package_name, _quantity, _quantity)
  ON CONFLICT (user_id, package_key) DO UPDATE
    SET quantity = public.battle_inventory.quantity + EXCLUDED.quantity,
        total_purchased = public.battle_inventory.total_purchased + EXCLUDED.quantity,
        package_name = EXCLUDED.package_name,
        category = EXCLUDED.category;

  INSERT INTO public.transactions (user_id, type, amount, currency, status, wallet_address, tx_hash, metadata)
  VALUES (v_uid, 'battle_purchase', _ton_paid, 'ton', 'completed', _wallet_address, _tx_hash,
          jsonb_build_object('package_key', _package_key, 'quantity', _quantity))
  RETURNING id INTO v_tx;

  UPDATE public.characters SET ton_pool = ton_pool + round(_ton_paid * 0.25, 6) WHERE is_active = true;
  v_ref := public.game_credit_referral(v_uid, _ton_paid, 'battle_purchase');

  RETURN jsonb_build_object('success', true, 'transactionId', v_tx, 'referralReward', v_ref,
    'inventory', public.get_battle_inventory_for_telegram(_telegram_id));
END; $$;


--
-- Name: purchase_battle_item_with_balance(bigint, text, text, text, integer, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.purchase_battle_item_with_balance(_telegram_id bigint, _category text, _package_key text, _package_name text, _quantity integer, _price numeric) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _user_id uuid;
  _balance numeric;
  _tx_id uuid;
BEGIN
  SELECT id, ton_balance INTO _user_id, _balance FROM public.profiles WHERE telegram_id = _telegram_id;
  IF _user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'user_not_found');
  END IF;
  IF _balance < _price THEN
    RETURN jsonb_build_object('success', false, 'error', 'insufficient_balance');
  END IF;

  UPDATE public.profiles SET ton_balance = ton_balance - _price, updated_at = now() WHERE id = _user_id;

  INSERT INTO public.battle_inventory (user_id, category, package_key, package_name, quantity, total_purchased)
  VALUES (_user_id, _category, _package_key, _package_name, _quantity, _quantity)
  ON CONFLICT (user_id, category, package_key) DO UPDATE
    SET quantity = battle_inventory.quantity + EXCLUDED.quantity,
        total_purchased = battle_inventory.total_purchased + EXCLUDED.total_purchased;

  INSERT INTO public.transactions (user_id, type, amount, status, metadata)
  VALUES (_user_id, 'battle_purchase', _price, 'completed',
          jsonb_build_object('paid_with', 'balance', 'package_key', _package_key, 'package_name', _package_name, 'quantity', _quantity))
  RETURNING id INTO _tx_id;

  RETURN jsonb_build_object('success', true, 'transactionId', _tx_id);
END;
$$;


--
-- Name: purchase_battle_item_with_intent(bigint, text, text, text, integer, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.purchase_battle_item_with_intent(_telegram_id bigint, _category text, _package_key text, _package_name text, _quantity integer, _intent_id uuid, _wallet_address text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_ton numeric;
BEGIN
  v_ton := public.consume_ton_intent(_intent_id, _telegram_id, 'battle_item');
  RETURN public.purchase_battle_item_for_telegram(_telegram_id, _category, _package_key, _package_name,
    _quantity, v_ton, _wallet_address, _intent_id::text);
END; $$;


--
-- Name: purchase_server_for_telegram(bigint, uuid, numeric, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.purchase_server_for_telegram(_telegram_id bigint, _server_id uuid, _ton_paid numeric, _wallet_address text DEFAULT NULL::text, _tx_hash text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_uid uuid; v_tx uuid; v_ref numeric := 0;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('success', false); END IF;

  INSERT INTO public.user_servers (user_id, server_id, ton_paid) VALUES (v_uid, _server_id, _ton_paid);
  INSERT INTO public.transactions (user_id, type, amount, currency, status, wallet_address, tx_hash, metadata)
  VALUES (v_uid, 'server_purchase', _ton_paid, 'ton', 'completed', _wallet_address, _tx_hash, jsonb_build_object('server_id', _server_id))
  RETURNING id INTO v_tx;

  UPDATE public.characters SET ton_pool = ton_pool + round(_ton_paid * 0.25, 6) WHERE is_active = true;
  v_ref := public.game_credit_referral(v_uid, _ton_paid, 'server_purchase');
  RETURN jsonb_build_object('success', true, 'transactionId', v_tx, 'referralReward', v_ref);
END; $$;


--
-- Name: purchase_server_with_balance(bigint, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.purchase_server_with_balance(_telegram_id bigint, _server_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_uid uuid; v_price numeric; v_bal numeric; v_tx uuid; v_ref numeric := 0;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'profile_not_found'); END IF;

  SELECT price_ton INTO v_price FROM public.servers WHERE id = _server_id AND is_active = true;
  IF v_price IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'server_not_found'); END IF;

  SELECT COALESCE(ton_balance, 0) INTO v_bal FROM public.profiles WHERE id = v_uid FOR UPDATE;
  IF v_bal < v_price THEN
    RETURN jsonb_build_object('success', false, 'error', 'insufficient_balance');
  END IF;

  UPDATE public.profiles SET ton_balance = COALESCE(ton_balance, 0) - v_price, updated_at = now() WHERE id = v_uid;

  INSERT INTO public.user_servers (user_id, server_id, ton_paid) VALUES (v_uid, _server_id, v_price);
  INSERT INTO public.transactions (user_id, type, amount, currency, status, metadata)
  VALUES (v_uid, 'server_purchase', v_price, 'ton', 'completed',
          jsonb_build_object('server_id', _server_id, 'paid_with', 'balance'))
  RETURNING id INTO v_tx;

  UPDATE public.characters SET ton_pool = ton_pool + round(v_price * 0.25, 6) WHERE is_active = true;
  v_ref := public.game_credit_referral(v_uid, v_price, 'server_purchase');

  RETURN jsonb_build_object('success', true, 'transactionId', v_tx, 'referralReward', v_ref, 'price', v_price);
END; $$;


--
-- Name: purchase_server_with_intent(bigint, uuid, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.purchase_server_with_intent(_telegram_id bigint, _server_id uuid, _intent_id uuid, _wallet_address text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_ton numeric;
BEGIN
  v_ton := public.consume_ton_intent(_intent_id, _telegram_id, 'server');
  RETURN public.purchase_server_for_telegram(_telegram_id, _server_id, v_ton, _wallet_address, _intent_id::text);
END; $$;


--
-- Name: pvp_add_bots(uuid, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pvp_add_bots(_match_id uuid, _count integer) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_slot int; i int; v_names text[] := ARRAY['Wraith','Vortex','Nomad','Sentinel','Havoc','Cipher'];
BEGIN
  SELECT COALESCE(max(slot) + 1, 0) INTO v_slot FROM public.pvp_match_players WHERE match_id = _match_id;
  FOR i IN 0.._count - 1 LOOP
    INSERT INTO public.pvp_match_players (match_id, username, slot, is_bot, weapon_key)
    VALUES (_match_id, v_names[1 + ((v_slot + i) % array_length(v_names,1))] , v_slot + i, true,
            (ARRAY['pistol','smg','shotgun','rifle'])[1 + floor(random()*4)::int])
    ON CONFLICT DO NOTHING;
  END LOOP;
  UPDATE public.pvp_matches SET status = 'live', started_at = now(), ends_at = now() + interval '90 seconds', updated_at = now()
  WHERE id = _match_id AND status = 'waiting';
  RETURN jsonb_build_object('success', true);
END; $$;


--
-- Name: pvp_buy_character(bigint, text, numeric, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pvp_buy_character(_telegram_id bigint, _character_key text, _ton_paid numeric, _tx_hash text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _pid uuid;
  _price numeric;
BEGIN
  SELECT id INTO _pid FROM public.profiles WHERE telegram_id = _telegram_id;
  IF _pid IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'profile_not_found'); END IF;
  SELECT price_ton INTO _price FROM public.pvp_characters WHERE key = _character_key;
  IF _price IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'character_not_found'); END IF;
  IF _ton_paid < _price THEN RETURN jsonb_build_object('success', false, 'error', 'insufficient_payment'); END IF;

  INSERT INTO public.pvp_character_owned (profile_id, character_key, ton_paid, tx_hash)
  VALUES (_pid, _character_key, _ton_paid, _tx_hash)
  ON CONFLICT (profile_id, character_key) DO NOTHING;

  RETURN jsonb_build_object('success', true);
END;
$$;


--
-- Name: pvp_buy_weapon(bigint, text, numeric, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pvp_buy_weapon(_telegram_id bigint, _weapon_key text, _ton_paid numeric, _tx_hash text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_profile uuid; v_price numeric;
BEGIN
  v_profile := public.game_profile_id(_telegram_id);
  IF v_profile IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'profile_not_found'); END IF;
  SELECT price_ton INTO v_price FROM public.pvp_weapons WHERE key = _weapon_key;
  IF v_price IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'weapon_not_found'); END IF;
  IF _ton_paid + 0.0000001 < v_price THEN RETURN jsonb_build_object('success', false, 'error', 'underpaid'); END IF;

  INSERT INTO public.pvp_weapon_owned (profile_id, weapon_key, ton_paid, tx_hash)
  VALUES (v_profile, _weapon_key, _ton_paid, _tx_hash)
  ON CONFLICT (profile_id, weapon_key) DO NOTHING;

  RETURN jsonb_build_object('success', true, 'weapon_key', _weapon_key);
END; $$;


--
-- Name: pvp_equip_character(bigint, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pvp_equip_character(_telegram_id bigint, _character_key text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _pid uuid;
  _price numeric;
BEGIN
  SELECT id INTO _pid FROM public.profiles WHERE telegram_id = _telegram_id;
  IF _pid IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'profile_not_found'); END IF;
  SELECT price_ton INTO _price FROM public.pvp_characters WHERE key = _character_key;
  IF _price IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'character_not_found'); END IF;

  IF _price > 0 AND NOT EXISTS (
    SELECT 1 FROM public.pvp_character_owned WHERE profile_id = _pid AND character_key = _character_key
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'not_owned');
  END IF;

  UPDATE public.pvp_character_owned SET equipped = false WHERE profile_id = _pid;
  INSERT INTO public.pvp_character_owned (profile_id, character_key, equipped)
  VALUES (_pid, _character_key, true)
  ON CONFLICT (profile_id, character_key) DO UPDATE SET equipped = true;

  RETURN jsonb_build_object('success', true);
END;
$$;


--
-- Name: pvp_find_or_create_match(bigint, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pvp_find_or_create_match(_telegram_id bigint, _mode text DEFAULT 'squad'::text, _weapon_key text DEFAULT 'pistol'::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_profile uuid;
  v_match public.pvp_matches;
  v_max int;
  v_slot int;
  v_count int;
  v_username text;
  v_photo text;
  v_owned boolean;
BEGIN
  v_profile := public.game_profile_id(_telegram_id);
  IF v_profile IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'profile_not_found'); END IF;

  SELECT COALESCE(username, first_name, 'Player'), photo_url INTO v_username, v_photo
  FROM public.profiles WHERE id = v_profile;

  SELECT (is_default OR EXISTS (SELECT 1 FROM public.pvp_weapon_owned o WHERE o.profile_id = v_profile AND o.weapon_key = w.key))
  INTO v_owned FROM public.pvp_weapons w WHERE w.key = _weapon_key;
  IF v_owned IS NOT TRUE THEN _weapon_key := 'pistol'; END IF;

  v_max := CASE WHEN _mode = 'duel' THEN 2 ELSE 4 END;

  -- leave any stale match
  DELETE FROM public.pvp_match_players p
  USING public.pvp_matches m
  WHERE p.match_id = m.id AND p.profile_id = v_profile AND m.status <> 'finished';

  SELECT m.* INTO v_match FROM public.pvp_matches m
  WHERE m.status = 'waiting' AND m.mode = _mode
    AND m.created_at > now() - interval '2 minutes'
    AND (SELECT count(*) FROM public.pvp_match_players p WHERE p.match_id = m.id) < m.max_players
  ORDER BY m.created_at ASC LIMIT 1
  FOR UPDATE SKIP LOCKED;

  IF v_match.id IS NULL THEN
    INSERT INTO public.pvp_matches (mode, max_players, prize_ton)
    VALUES (_mode, v_max, CASE WHEN _mode = 'duel' THEN 0.015 ELSE 0.03 END)
    RETURNING * INTO v_match;
  END IF;

  SELECT COALESCE(max(slot) + 1, 0), count(*) INTO v_slot, v_count
  FROM public.pvp_match_players WHERE match_id = v_match.id;

  INSERT INTO public.pvp_match_players (match_id, profile_id, telegram_id, username, photo_url, slot, weapon_key)
  VALUES (v_match.id, v_profile, _telegram_id, v_username, v_photo, v_slot, _weapon_key);

  RETURN jsonb_build_object(
    'success', true,
    'match_id', v_match.id,
    'mode', v_match.mode,
    'max_players', v_match.max_players,
    'arena_seed', v_match.arena_seed,
    'prize_ton', v_match.prize_ton,
    'slot', v_slot,
    'profile_id', v_profile,
    'weapon_key', _weapon_key
  );
END; $$;


--
-- Name: pvp_finish_match(bigint, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pvp_finish_match(_telegram_id bigint, _match_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_profile uuid; v_match public.pvp_matches; v_winner public.pvp_match_players;
  v_me public.pvp_match_players; v_reward numeric := 0;
BEGIN
  v_profile := public.game_profile_id(_telegram_id);
  IF v_profile IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'profile_not_found'); END IF;

  SELECT * INTO v_match FROM public.pvp_matches WHERE id = _match_id FOR UPDATE;
  IF v_match.id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'match_not_found'); END IF;

  SELECT * INTO v_me FROM public.pvp_match_players WHERE match_id = _match_id AND profile_id = v_profile;
  IF v_me.id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'not_in_match'); END IF;

  IF v_match.status <> 'finished' THEN
    SELECT * INTO v_winner FROM public.pvp_match_players
    WHERE match_id = _match_id ORDER BY score DESC, kills DESC, deaths ASC LIMIT 1;

    UPDATE public.pvp_matches
    SET status = 'finished', winner_profile_id = v_winner.profile_id, updated_at = now()
    WHERE id = _match_id;
  ELSE
    SELECT * INTO v_winner FROM public.pvp_match_players
    WHERE match_id = _match_id ORDER BY score DESC, kills DESC, deaths ASC LIMIT 1;
  END IF;

  -- rewards: winner takes prize pool, everyone gets siri per kill
  IF v_winner.profile_id = v_profile THEN v_reward := v_match.prize_ton; END IF;

  INSERT INTO public.pvp_stats (profile_id, matches, wins, kills, deaths, rating, ton_earned, updated_at)
  VALUES (v_profile, 1, CASE WHEN v_reward > 0 THEN 1 ELSE 0 END, v_me.kills, v_me.deaths,
          1000 + CASE WHEN v_reward > 0 THEN 25 ELSE -10 END, v_reward, now())
  ON CONFLICT (profile_id) DO UPDATE SET
    matches = public.pvp_stats.matches + 1,
    wins = public.pvp_stats.wins + CASE WHEN v_reward > 0 THEN 1 ELSE 0 END,
    kills = public.pvp_stats.kills + v_me.kills,
    deaths = public.pvp_stats.deaths + v_me.deaths,
    rating = GREATEST(0, public.pvp_stats.rating + CASE WHEN v_reward > 0 THEN 25 ELSE -10 END),
    ton_earned = public.pvp_stats.ton_earned + v_reward,
    updated_at = now();

  UPDATE public.profiles
  SET ton_balance = COALESCE(ton_balance, 0) + v_reward,
      siri_balance = COALESCE(siri_balance, 0) + (v_me.kills * 250)
  WHERE id = v_profile;

  RETURN jsonb_build_object(
    'success', true,
    'won', (v_winner.profile_id = v_profile),
    'ton_reward', v_reward,
    'siri_reward', v_me.kills * 250,
    'winner', v_winner.username,
    'kills', v_me.kills,
    'deaths', v_me.deaths,
    'score', v_me.score
  );
END; $$;


--
-- Name: pvp_get_characters(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pvp_get_characters(_telegram_id bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _pid uuid;
  _res jsonb;
BEGIN
  SELECT id INTO _pid FROM public.profiles WHERE telegram_id = _telegram_id;
  SELECT jsonb_agg(to_jsonb(t) ORDER BY t.sort_order) INTO _res
  FROM (
    SELECT c.key, c.name, c.title, c.rarity, c.price_ton, c.speed_mod, c.hp_mod, c.color, c.sort_order,
           (c.price_ton = 0 OR o.id IS NOT NULL) AS owned,
           COALESCE(o.equipped, false) AS equipped
    FROM public.pvp_characters c
    LEFT JOIN public.pvp_character_owned o ON o.character_key = c.key AND o.profile_id = _pid
  ) t;
  RETURN COALESCE(_res, '[]'::jsonb);
END;
$$;


--
-- Name: pvp_get_loadout(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pvp_get_loadout(_telegram_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_profile uuid; v_res jsonb;
BEGIN
  v_profile := public.game_profile_id(_telegram_id);
  SELECT jsonb_agg(jsonb_build_object(
    'key', w.key, 'name', w.name, 'rarity', w.rarity, 'damage', w.damage,
    'fire_rate_ms', w.fire_rate_ms, 'bullet_speed', w.bullet_speed, 'spread', w.spread,
    'pellets', w.pellets, 'range_px', w.range_px, 'price_ton', w.price_ton,
    'color', w.color, 'sort_order', w.sort_order,
    'owned', (w.is_default OR EXISTS (SELECT 1 FROM public.pvp_weapon_owned o WHERE o.profile_id = v_profile AND o.weapon_key = w.key))
  ) ORDER BY w.sort_order) INTO v_res FROM public.pvp_weapons w;
  RETURN COALESCE(v_res, '[]'::jsonb);
END; $$;


--
-- Name: pvp_leaderboard(integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pvp_leaderboard(_limit integer DEFAULT 20) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT COALESCE(jsonb_agg(x), '[]'::jsonb) FROM (
    SELECT COALESCE(p.username, p.first_name, 'Player') AS username, p.photo_url,
           s.wins, s.kills, s.rating, s.ton_earned
    FROM public.pvp_stats s JOIN public.profiles p ON p.id = s.profile_id
    ORDER BY s.rating DESC, s.wins DESC LIMIT _limit
  ) x;
$$;


--
-- Name: pvp_report_frag(bigint, uuid, integer, integer, integer, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pvp_report_frag(_telegram_id bigint, _match_id uuid, _kills integer, _deaths integer, _score integer, _alive boolean) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_profile uuid;
BEGIN
  v_profile := public.game_profile_id(_telegram_id);
  IF v_profile IS NULL THEN RETURN jsonb_build_object('success', false); END IF;
  UPDATE public.pvp_match_players
  SET kills = GREATEST(kills, _kills), deaths = GREATEST(deaths, _deaths),
      score = GREATEST(score, _score), alive = _alive
  WHERE match_id = _match_id AND profile_id = v_profile;
  RETURN jsonb_build_object('success', true);
END; $$;


--
-- Name: pvp_set_match_character(bigint, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pvp_set_match_character(_telegram_id bigint, _match_id uuid, _character_key text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _pid uuid;
BEGIN
  SELECT id INTO _pid FROM public.profiles WHERE telegram_id = _telegram_id;
  IF _pid IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'profile_not_found'); END IF;
  UPDATE public.pvp_match_players SET character_key = _character_key
  WHERE match_id = _match_id AND profile_id = _pid;
  RETURN jsonb_build_object('success', true);
END;
$$;


--
-- Name: pvp_start_match(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.pvp_start_match(_match_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  UPDATE public.pvp_matches
  SET status = 'live', started_at = now(), ends_at = now() + interval '90 seconds', updated_at = now()
  WHERE id = _match_id AND status = 'waiting';
  RETURN jsonb_build_object('success', true);
END; $$;


--
-- Name: queue_telegram_notification(uuid, text, text, text, jsonb, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.queue_telegram_notification(_profile_id uuid, _notification_type text, _title text, _message text, _metadata jsonb DEFAULT '{}'::jsonb, _scheduled_for timestamp with time zone DEFAULT now()) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _notification_id UUID;
BEGIN
  INSERT INTO public.telegram_notifications (
    profile_id,
    notification_type,
    title,
    message,
    metadata,
    scheduled_for
  )
  VALUES (
    _profile_id,
    _notification_type,
    _title,
    _message,
    COALESCE(_metadata, '{}'::jsonb),
    COALESCE(_scheduled_for, now())
  )
  RETURNING id INTO _notification_id;

  RETURN _notification_id;
END;
$$;


--
-- Name: request_withdrawal_for_telegram(bigint, numeric, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.request_withdrawal_for_telegram(_telegram_id bigint, _amount numeric, _currency text, _wallet_address text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_profile uuid; v_balance numeric; v_verified boolean; v_pending int; v_id uuid;
BEGIN
  SELECT id INTO v_profile FROM public.profiles WHERE telegram_id = _telegram_id LIMIT 1;
  IF v_profile IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'no_profile'); END IF;
  IF _currency NOT IN ('ton','usdt') THEN RETURN jsonb_build_object('success', false, 'error', 'bad_currency'); END IF;
  IF _amount IS NULL OR _amount <= 0 OR _amount > 1000000 THEN
    RETURN jsonb_build_object('success', false, 'error', 'bad_amount');
  END IF;
  IF _wallet_address IS NULL OR length(_wallet_address) < 10 THEN
    RETURN jsonb_build_object('success', false, 'error', 'no_wallet');
  END IF;

  v_verified := public.game_is_wallet_verified(_telegram_id);
  IF NOT v_verified THEN RETURN jsonb_build_object('success', false, 'error', 'wallet_not_verified'); END IF;

  SELECT CASE WHEN _currency = 'ton' THEN COALESCE(ton_balance, 0) ELSE COALESCE(usdt_balance, 0) END
  INTO v_balance FROM public.profiles WHERE id = v_profile FOR UPDATE;
  IF v_balance < _amount THEN
    RETURN jsonb_build_object('success', false, 'error', 'insufficient_balance', 'balance', v_balance);
  END IF;

  SELECT count(*) INTO v_pending FROM public.transactions
  WHERE user_id = v_profile AND type = 'withdrawal' AND currency = _currency AND status = 'pending';
  IF v_pending > 0 THEN RETURN jsonb_build_object('success', false, 'error', 'pending_request_exists'); END IF;

  INSERT INTO public.transactions (user_id, type, amount, currency, status, wallet_address)
  VALUES (v_profile, 'withdrawal', _amount, _currency, 'pending', _wallet_address)
  RETURNING id INTO v_id;
  RETURN jsonb_build_object('success', true, 'id', v_id);
END; $$;


--
-- Name: set_ton_payment_intent_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.set_ton_payment_intent_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;


--
-- Name: staking_claim_for_telegram(bigint, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.staking_claim_for_telegram(_telegram_id bigint, _stake_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _pid uuid;
  _stake public.stakes;
  _yield numeric;
BEGIN
  SELECT id INTO _pid FROM public.profiles WHERE telegram_id = _telegram_id;
  IF _pid IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'profile_not_found'); END IF;

  SELECT * INTO _stake FROM public.stakes WHERE id = _stake_id AND profile_id = _pid AND status = 'active' FOR UPDATE;
  IF _stake.id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'stake_not_found'); END IF;

  _yield := public.staking_pending_yield(_stake);
  IF _yield <= 0 THEN RETURN jsonb_build_object('success', false, 'error', 'nothing_to_claim'); END IF;

  IF _stake.currency = 'ton' THEN
    UPDATE public.profiles SET ton_balance = COALESCE(ton_balance,0) + _yield WHERE id = _pid;
  ELSE
    UPDATE public.profiles SET siri_balance = COALESCE(siri_balance,0) + _yield WHERE id = _pid;
  END IF;

  UPDATE public.stakes
  SET last_claim_at = LEAST(now(), ends_at), claimed_yield = claimed_yield + _yield
  WHERE id = _stake.id;

  RETURN jsonb_build_object('success', true, 'claimed', _yield, 'currency', _stake.currency);
END;
$$;


--
-- Name: staking_create_for_telegram(bigint, uuid, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.staking_create_for_telegram(_telegram_id bigint, _plan_id uuid, _amount numeric) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _pid uuid;
  _plan public.staking_plans;
  _bal numeric;
  _stake_id uuid;
  _multiplier numeric := 1;
  _credited_amount numeric;
BEGIN
  SELECT id INTO _pid FROM public.profiles WHERE telegram_id = _telegram_id;
  IF _pid IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'profile_not_found'); END IF;

  SELECT * INTO _plan FROM public.staking_plans WHERE id = _plan_id AND is_active;
  IF _plan.id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'plan_not_found'); END IF;

  IF _amount IS NULL OR _amount <= 0 OR _amount < _plan.min_amount THEN
    RETURN jsonb_build_object('success', false, 'error', 'amount_too_low');
  END IF;
  IF _plan.max_amount IS NOT NULL AND _amount > _plan.max_amount THEN
    RETURN jsonb_build_object('success', false, 'error', 'amount_too_high');
  END IF;

  IF _plan.currency = 'ton' THEN
    SELECT COALESCE(ton_balance,0) INTO _bal FROM public.profiles WHERE id = _pid FOR UPDATE;
  ELSE
    SELECT COALESCE(siri_balance,0) INTO _bal FROM public.profiles WHERE id = _pid FOR UPDATE;
  END IF;

  IF _bal < _amount THEN RETURN jsonb_build_object('success', false, 'error', 'insufficient_balance'); END IF;

  IF _plan.currency = 'ton' THEN
    SELECT COALESCE(o.multiplier, 1) INTO _multiplier
    FROM public.staking_personal_offers o
    WHERE o.profile_id = _pid
      AND o.currency = 'ton'
      AND o.is_active
      AND now() >= o.starts_at
      AND now() < o.expires_at
    ORDER BY o.expires_at DESC
    LIMIT 1;
    _multiplier := COALESCE(_multiplier, 1);
  END IF;

  _credited_amount := _amount * _multiplier;

  IF _plan.currency = 'ton' THEN
    UPDATE public.profiles SET ton_balance = COALESCE(ton_balance,0) - _amount WHERE id = _pid;
  ELSE
    UPDATE public.profiles SET siri_balance = COALESCE(siri_balance,0) - _amount WHERE id = _pid;
  END IF;

  INSERT INTO public.stakes (profile_id, plan_id, currency, amount, funded_amount, apr, duration_days, early_exit_fee_pct, ends_at)
  VALUES (_pid, _plan.id, _plan.currency, _credited_amount, _amount, _plan.apr, _plan.duration_days, _plan.early_exit_fee_pct,
          now() + (_plan.duration_days || ' days')::interval)
  RETURNING id INTO _stake_id;

  RETURN jsonb_build_object(
    'success', true,
    'stake_id', _stake_id,
    'funded_amount', _amount,
    'credited_amount', _credited_amount,
    'multiplier', _multiplier
  );
END;
$$;


--
-- Name: staking_get_overview_for_telegram(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.staking_get_overview_for_telegram(_telegram_id bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _pid uuid;
  _offer jsonb;
BEGIN
  SELECT id INTO _pid FROM public.profiles WHERE telegram_id = _telegram_id;

  SELECT jsonb_build_object(
    'active', true,
    'multiplier', o.multiplier,
    'starts_at', o.starts_at,
    'expires_at', o.expires_at,
    'currency', o.currency
  ) INTO _offer
  FROM public.staking_personal_offers o
  WHERE o.profile_id = _pid
    AND o.currency = 'ton'
    AND o.is_active
    AND now() >= o.starts_at
    AND now() < o.expires_at
  ORDER BY o.expires_at DESC
  LIMIT 1;

  RETURN jsonb_build_object(
    'success', true,
    'plans', COALESCE((
      SELECT jsonb_agg(to_jsonb(p) ORDER BY p.sort_order)
      FROM public.staking_plans p WHERE p.is_active
    ), '[]'::jsonb),
    'stakes', COALESCE((
      SELECT jsonb_agg(to_jsonb(s) || jsonb_build_object(
        'pending_yield', public.staking_pending_yield(s),
        'plan_name', pl.name
      ) ORDER BY s.created_at DESC)
      FROM public.stakes s
      JOIN public.staking_plans pl ON pl.id = s.plan_id
      WHERE s.profile_id = _pid
    ), '[]'::jsonb),
    'balances', (
      SELECT jsonb_build_object('ton', COALESCE(ton_balance,0), 'siri', COALESCE(siri_balance,0))
      FROM public.profiles WHERE id = _pid
    ),
    'personal_offer', _offer
  );
END;
$$;


--
-- Name: stakes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stakes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    plan_id uuid NOT NULL,
    currency text NOT NULL,
    amount numeric NOT NULL,
    apr numeric NOT NULL,
    duration_days integer NOT NULL,
    early_exit_fee_pct numeric DEFAULT 20 NOT NULL,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    ends_at timestamp with time zone NOT NULL,
    last_claim_at timestamp with time zone DEFAULT now() NOT NULL,
    claimed_yield numeric DEFAULT 0 NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    closed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    funded_amount numeric NOT NULL,
    CONSTRAINT stakes_amount_check CHECK ((amount > (0)::numeric)),
    CONSTRAINT stakes_status_check CHECK ((status = ANY (ARRAY['active'::text, 'closed'::text, 'early_closed'::text])))
);


--
-- Name: staking_pending_yield(public.stakes); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.staking_pending_yield(_stake public.stakes) RETURNS numeric
    LANGUAGE sql STABLE
    SET search_path TO 'public'
    AS $$
  SELECT GREATEST(0, _stake.amount * (_stake.apr / 100.0)
    * (EXTRACT(EPOCH FROM (LEAST(now(), _stake.ends_at) - _stake.last_claim_at)) / 86400.0) / 365.0);
$$;


--
-- Name: staking_unstake_for_telegram(bigint, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.staking_unstake_for_telegram(_telegram_id bigint, _stake_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _pid uuid;
  _stake public.stakes;
  _yield numeric;
  _fee numeric := 0;
  _payout numeric;
  _principal numeric;
  _early boolean;
BEGIN
  SELECT id INTO _pid FROM public.profiles WHERE telegram_id = _telegram_id;
  IF _pid IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'profile_not_found'); END IF;

  SELECT * INTO _stake FROM public.stakes WHERE id = _stake_id AND profile_id = _pid AND status = 'active' FOR UPDATE;
  IF _stake.id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'stake_not_found'); END IF;

  _early := now() < _stake.ends_at;
  _yield := public.staking_pending_yield(_stake);
  _principal := CASE WHEN _early THEN _stake.funded_amount ELSE _stake.amount END;

  IF _early THEN
    _yield := 0;
    _fee := _principal * (_stake.early_exit_fee_pct / 100.0);
  END IF;

  _payout := _principal - _fee + _yield;

  IF _stake.currency = 'ton' THEN
    UPDATE public.profiles SET ton_balance = COALESCE(ton_balance,0) + _payout WHERE id = _pid;
  ELSE
    UPDATE public.profiles SET siri_balance = COALESCE(siri_balance,0) + _payout WHERE id = _pid;
  END IF;

  UPDATE public.stakes
  SET status = CASE WHEN _early THEN 'early_closed' ELSE 'closed' END,
      closed_at = now(),
      last_claim_at = LEAST(now(), ends_at),
      claimed_yield = claimed_yield + _yield
  WHERE id = _stake.id;

  RETURN jsonb_build_object('success', true, 'payout', _payout, 'fee', _fee, 'yield', _yield,
                            'early', _early, 'currency', _stake.currency);
END;
$$;


--
-- Name: start_mining_for_telegram(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.start_mining_for_telegram(_telegram_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_uid uuid; v_exists uuid; v_boost numeric := 1; v_ton numeric := 0; v_usdt numeric := 0; v_ends timestamptz; v_id uuid;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('success', false, 'isMining', false); END IF;

  SELECT id INTO v_exists FROM public.mining_sessions
   WHERE user_id = v_uid AND claimed = false AND ends_at > now() LIMIT 1;
  IF v_exists IS NOT NULL THEN
    RETURN public.sync_mining_for_telegram(_telegram_id);
  END IF;

  SELECT COALESCE(1 + SUM(s.mining_boost - 1), 1), COALESCE(SUM(s.ton_mining_rate), 0), COALESCE(SUM(s.usdt_mining_rate), 0)
    INTO v_boost, v_ton, v_usdt
    FROM public.user_servers us JOIN public.servers s ON s.id = us.server_id
   WHERE us.user_id = v_uid;

  v_ends := now() + interval '8 hours';
  INSERT INTO public.mining_sessions (user_id, ends_at, siri_reward, ton_reward, usdt_reward)
  VALUES (v_uid, v_ends, round(500 * COALESCE(v_boost,1), 4), round(COALESCE(v_ton,0), 6), round(COALESCE(v_usdt,0), 6))
  RETURNING id INTO v_id;

  RETURN jsonb_build_object('success', true, 'isMining', true, 'endsAt', v_ends, 'sessionId', v_id);
END; $$;


--
-- Name: sync_mining_for_telegram(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.sync_mining_for_telegram(_telegram_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_uid uuid; v_s public.mining_sessions%ROWTYPE; v_p public.profiles%ROWTYPE;
BEGIN
  v_uid := public.game_profile_id(_telegram_id);
  IF v_uid IS NULL THEN RETURN jsonb_build_object('success', false, 'isMining', false); END IF;

  SELECT * INTO v_s FROM public.mining_sessions
   WHERE user_id = v_uid AND claimed = false ORDER BY started_at DESC LIMIT 1;

  IF FOUND AND v_s.ends_at <= now() THEN
    UPDATE public.mining_sessions SET claimed = true WHERE id = v_s.id;
    UPDATE public.profiles
       SET siri_balance = siri_balance + v_s.siri_reward,
           ton_balance = ton_balance + v_s.ton_reward,
           usdt_balance = usdt_balance + v_s.usdt_reward
     WHERE id = v_uid RETURNING * INTO v_p;
    RETURN jsonb_build_object('success', true, 'isMining', false, 'claimed', true,
      'siriReward', v_s.siri_reward, 'tonReward', v_s.ton_reward, 'usdtReward', v_s.usdt_reward,
      'balances', jsonb_build_object('siri', v_p.siri_balance, 'ton', v_p.ton_balance, 'usdt', v_p.usdt_balance));
  END IF;

  SELECT * INTO v_p FROM public.profiles WHERE id = v_uid;
  IF v_s.id IS NOT NULL THEN
    RETURN jsonb_build_object('success', true, 'isMining', true, 'endsAt', v_s.ends_at, 'sessionId', v_s.id,
      'balances', jsonb_build_object('siri', v_p.siri_balance, 'ton', v_p.ton_balance, 'usdt', v_p.usdt_balance));
  END IF;

  RETURN jsonb_build_object('success', true, 'isMining', false,
    'balances', jsonb_build_object('siri', v_p.siri_balance, 'ton', v_p.ton_balance, 'usdt', v_p.usdt_balance));
END; $$;


--
-- Name: update_updated_at_column(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_updated_at_column() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;


--
-- Name: verify_wallet_with_intent(bigint, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.verify_wallet_with_intent(_telegram_id bigint, _intent_id uuid, _wallet_address text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE v_profile uuid; v_amount numeric; v_hash text;
BEGIN
  SELECT id INTO v_profile FROM public.profiles WHERE telegram_id = _telegram_id LIMIT 1;
  IF v_profile IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'no_profile'); END IF;
  BEGIN
    v_amount := public.consume_ton_intent(_intent_id, _telegram_id, 'wallet_verification');
  EXCEPTION WHEN OTHERS THEN
    RETURN jsonb_build_object('success', false, 'error', SQLERRM);
  END;
  SELECT tx_hash INTO v_hash FROM public.ton_payment_intents WHERE id = _intent_id;
  INSERT INTO public.transactions (user_id, type, amount, currency, status, wallet_address, tx_hash)
  VALUES (v_profile, 'wallet_verification', v_amount, 'ton', 'completed', _wallet_address, v_hash);
  RETURN jsonb_build_object('success', true, 'verified', true);
END; $$;


--
-- Name: ad_watch_progress; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ad_watch_progress (
    user_id uuid NOT NULL,
    ads_watched integer DEFAULT 0 NOT NULL,
    total_claims integer DEFAULT 0 NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    ads_watched_b integer DEFAULT 0 NOT NULL,
    total_claims_b integer DEFAULT 0 NOT NULL
);


--
-- Name: ai_generations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_generations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    kind text NOT NULL,
    model text NOT NULL,
    prompt text NOT NULL,
    url text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ai_smart_offers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_smart_offers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    telegram_id bigint NOT NULL,
    bonus_pct numeric DEFAULT 0 NOT NULL,
    headline text DEFAULT ''::text NOT NULL,
    message text DEFAULT ''::text NOT NULL,
    cta text DEFAULT ''::text NOT NULL,
    focus text DEFAULT 'general'::text NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    expires_at timestamp with time zone DEFAULT (now() + '24:00:00'::interval) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: attacks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attacks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    character_id uuid NOT NULL,
    damage integer NOT NULL,
    ton_spent numeric(20,8) DEFAULT 0,
    is_killing_blow boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    attack_type text DEFAULT 'free'::text NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL
);


--
-- Name: auto_notification_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.auto_notification_log (
    profile_id uuid NOT NULL,
    topic text DEFAULT 'mining'::text NOT NULL,
    last_sent_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: battle_inventory; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.battle_inventory (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    category text NOT NULL,
    package_key text NOT NULL,
    package_name text NOT NULL,
    quantity integer DEFAULT 0 NOT NULL,
    total_purchased integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT battle_inventory_category_check CHECK ((category = ANY (ARRAY['attack'::text, 'power'::text, 'boost'::text, 'spell'::text]))),
    CONSTRAINT battle_inventory_quantity_check CHECK ((quantity >= 0)),
    CONSTRAINT battle_inventory_total_purchased_check CHECK ((total_purchased >= 0))
);


--
-- Name: characters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.characters (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    image_url text NOT NULL,
    max_hp integer DEFAULT 10000 NOT NULL,
    current_hp integer DEFAULT 10000 NOT NULL,
    ton_pool numeric(20,8) DEFAULT 0,
    is_active boolean DEFAULT true,
    defeated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: crash_notification_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.crash_notification_log (
    profile_id uuid NOT NULL,
    last_sent_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: game_bets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.game_bets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    telegram_id bigint NOT NULL,
    game_slug text NOT NULL,
    stake numeric NOT NULL,
    payout numeric DEFAULT 0 NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    settled_at timestamp with time zone,
    multiplier numeric DEFAULT 0 NOT NULL,
    meta jsonb DEFAULT '{}'::jsonb NOT NULL,
    CONSTRAINT game_bets_stake_check CHECK ((stake > (0)::numeric))
);


--
-- Name: game_crash_rounds; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.game_crash_rounds (
    round_id bigint NOT NULL,
    crash_multiplier numeric NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT game_crash_rounds_crash_multiplier_check CHECK ((crash_multiplier >= (1)::numeric))
);


--
-- Name: game_notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.game_notifications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    title text NOT NULL,
    message text DEFAULT ''::text NOT NULL,
    is_read boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: mining_reminders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mining_reminders (
    profile_id uuid NOT NULL,
    last_sent_at timestamp with time zone DEFAULT now() NOT NULL,
    sent_count integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: mining_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mining_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    ends_at timestamp with time zone NOT NULL,
    reward_amount numeric(20,4) DEFAULT 100,
    claimed boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    siri_reward numeric DEFAULT 0 NOT NULL,
    ton_reward numeric DEFAULT 0 NOT NULL,
    usdt_reward numeric DEFAULT 0 NOT NULL
);


--
-- Name: prize_broadcast_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.prize_broadcast_log (
    profile_id uuid NOT NULL,
    sent_at timestamp with time zone DEFAULT now() NOT NULL,
    delivered boolean DEFAULT true NOT NULL
);


--
-- Name: profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profiles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    telegram_id bigint NOT NULL,
    first_name text DEFAULT ''::text NOT NULL,
    last_name text DEFAULT ''::text,
    username text DEFAULT ''::text,
    photo_url text DEFAULT ''::text,
    siri_balance numeric(20,4) DEFAULT 0,
    ton_balance numeric(20,8) DEFAULT 0,
    usdt_balance numeric(20,4) DEFAULT 0,
    referral_code text,
    referred_by uuid,
    is_banned boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    reward_balance numeric DEFAULT 10000,
    reward_expires_at timestamp with time zone DEFAULT (now() + '72:00:00'::interval),
    wallet_address text
);


--
-- Name: pvp_character_owned; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pvp_character_owned (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    character_key text NOT NULL,
    equipped boolean DEFAULT false NOT NULL,
    ton_paid numeric DEFAULT 0 NOT NULL,
    tx_hash text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pvp_characters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pvp_characters (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    key text NOT NULL,
    name text NOT NULL,
    title text DEFAULT ''::text NOT NULL,
    rarity text DEFAULT 'common'::text NOT NULL,
    price_ton numeric DEFAULT 0 NOT NULL,
    speed_mod numeric DEFAULT 1 NOT NULL,
    hp_mod numeric DEFAULT 1 NOT NULL,
    color text DEFAULT '#ffffff'::text NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pvp_match_players; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pvp_match_players (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    match_id uuid NOT NULL,
    profile_id uuid,
    telegram_id bigint,
    username text DEFAULT 'Player'::text NOT NULL,
    photo_url text,
    slot integer DEFAULT 0 NOT NULL,
    is_bot boolean DEFAULT false NOT NULL,
    weapon_key text DEFAULT 'pistol'::text NOT NULL,
    kills integer DEFAULT 0 NOT NULL,
    deaths integer DEFAULT 0 NOT NULL,
    score integer DEFAULT 0 NOT NULL,
    alive boolean DEFAULT true NOT NULL,
    joined_at timestamp with time zone DEFAULT now() NOT NULL,
    character_key text DEFAULT 'striker'::text NOT NULL
);

ALTER TABLE ONLY public.pvp_match_players REPLICA IDENTITY FULL;


--
-- Name: pvp_matches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pvp_matches (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    mode text DEFAULT 'duo'::text NOT NULL,
    max_players integer DEFAULT 4 NOT NULL,
    status text DEFAULT 'waiting'::text NOT NULL,
    arena_seed integer DEFAULT floor((random() * (100000)::double precision)) NOT NULL,
    prize_ton numeric DEFAULT 0.02 NOT NULL,
    started_at timestamp with time zone,
    ends_at timestamp with time zone,
    winner_profile_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY public.pvp_matches REPLICA IDENTITY FULL;


--
-- Name: pvp_stats; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pvp_stats (
    profile_id uuid NOT NULL,
    matches integer DEFAULT 0 NOT NULL,
    wins integer DEFAULT 0 NOT NULL,
    kills integer DEFAULT 0 NOT NULL,
    deaths integer DEFAULT 0 NOT NULL,
    rating integer DEFAULT 1000 NOT NULL,
    ton_earned numeric DEFAULT 0 NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pvp_weapon_owned; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pvp_weapon_owned (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    weapon_key text NOT NULL,
    ton_paid numeric DEFAULT 0 NOT NULL,
    tx_hash text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pvp_weapons; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pvp_weapons (
    key text NOT NULL,
    name text NOT NULL,
    rarity text DEFAULT 'common'::text NOT NULL,
    damage integer DEFAULT 10 NOT NULL,
    fire_rate_ms integer DEFAULT 300 NOT NULL,
    bullet_speed integer DEFAULT 420 NOT NULL,
    spread numeric DEFAULT 0 NOT NULL,
    pellets integer DEFAULT 1 NOT NULL,
    range_px integer DEFAULT 600 NOT NULL,
    price_ton numeric DEFAULT 0 NOT NULL,
    is_default boolean DEFAULT false NOT NULL,
    color text DEFAULT '#7dd3fc'::text NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: referral_rewards; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.referral_rewards (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    referrer_id uuid NOT NULL,
    referred_user_id uuid NOT NULL,
    source_type text NOT NULL,
    source_id uuid,
    ton_amount numeric DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: servers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.servers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    image_url text NOT NULL,
    price_ton numeric(20,8) NOT NULL,
    rarity text DEFAULT 'common'::text NOT NULL,
    mining_boost integer DEFAULT 0,
    attack_boost integer DEFAULT 0,
    ton_mining_rate numeric(20,8) DEFAULT 0,
    usdt_mining_rate numeric(20,8) DEFAULT 0,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: staking_personal_offers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.staking_personal_offers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    currency text DEFAULT 'ton'::text NOT NULL,
    multiplier numeric DEFAULT 2 NOT NULL,
    starts_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    message_sent_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: staking_plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.staking_plans (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    currency text NOT NULL,
    duration_days integer NOT NULL,
    apr numeric NOT NULL,
    min_amount numeric DEFAULT 0 NOT NULL,
    max_amount numeric,
    early_exit_fee_pct numeric DEFAULT 20 NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT staking_plans_apr_check CHECK ((apr >= (0)::numeric)),
    CONSTRAINT staking_plans_currency_check CHECK ((currency = ANY (ARRAY['ton'::text, 'siri'::text]))),
    CONSTRAINT staking_plans_duration_days_check CHECK ((duration_days > 0))
);


--
-- Name: star_payments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.star_payments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid,
    telegram_id bigint,
    product text NOT NULL,
    stars integer NOT NULL,
    payload text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    charge_id text,
    meta jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    paid_at timestamp with time zone
);


--
-- Name: tasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tasks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    title text NOT NULL,
    description text DEFAULT ''::text,
    reward_amount numeric(20,4) NOT NULL,
    reward_type text DEFAULT 'siri'::text NOT NULL,
    task_type text DEFAULT 'social'::text NOT NULL,
    link text DEFAULT ''::text,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    verification_type text DEFAULT 'none'::text NOT NULL,
    is_pinned boolean DEFAULT false NOT NULL
);


--
-- Name: telegram_admins; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telegram_admins (
    telegram_id bigint NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    welcome_image_url text
);


--
-- Name: telegram_notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telegram_notifications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    notification_type text NOT NULL,
    title text NOT NULL,
    message text NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    scheduled_for timestamp with time zone DEFAULT now() NOT NULL,
    sent_at timestamp with time zone,
    error_message text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT telegram_notifications_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'sent'::text, 'failed'::text])))
);


--
-- Name: telegram_task_drafts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telegram_task_drafts (
    telegram_id bigint NOT NULL,
    draft jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ton_payment_intents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ton_payment_intents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    telegram_id bigint NOT NULL,
    action text NOT NULL,
    amount_nano bigint NOT NULL,
    wallet_address text,
    memo text NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    status text DEFAULT 'created'::text NOT NULL,
    boc text,
    tx_hash text,
    failure_reason text,
    expires_at timestamp with time zone DEFAULT (now() + '00:15:00'::interval) NOT NULL,
    confirmed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    base_amount_nano bigint,
    discount_pct numeric DEFAULT 0 NOT NULL,
    discount_reason text,
    credited_at timestamp with time zone,
    CONSTRAINT ton_payment_intents_action_valid CHECK ((action = ANY (ARRAY['deposit'::text, 'wallet_verification'::text, 'server'::text, 'server_purchase'::text, 'custom_server'::text, 'battle_item'::text, 'battle_purchase'::text, 'ai_pro'::text, 'nft_purchase'::text]))),
    CONSTRAINT ton_payment_intents_amount_positive CHECK ((amount_nano > 0)),
    CONSTRAINT ton_payment_intents_status_valid CHECK ((status = ANY (ARRAY['created'::text, 'submitted'::text, 'confirmed'::text, 'failed'::text, 'expired'::text])))
);


--
-- Name: transactions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.transactions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    type text NOT NULL,
    currency text DEFAULT 'ton'::text NOT NULL,
    amount numeric(20,8) NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    tx_hash text DEFAULT ''::text,
    wallet_address text DEFAULT ''::text,
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    verification_status text DEFAULT 'unverified'::text NOT NULL
);


--
-- Name: user_nfts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_nfts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    telegram_id bigint NOT NULL,
    profile_id uuid,
    name text DEFAULT 'Custom NFT'::text NOT NULL,
    image_url text NOT NULL,
    storage_path text,
    rarity text DEFAULT 'custom'::text NOT NULL,
    price_ton numeric DEFAULT 1 NOT NULL,
    tx_hash text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: user_roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_roles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    role public.app_role NOT NULL
);


--
-- Name: user_servers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_servers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    server_id uuid NOT NULL,
    purchased_at timestamp with time zone DEFAULT now() NOT NULL,
    ton_paid numeric(20,8) NOT NULL
);


--
-- Name: user_tasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_tasks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    task_id uuid NOT NULL,
    completed_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ad_watch_progress ad_watch_progress_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ad_watch_progress
    ADD CONSTRAINT ad_watch_progress_pkey PRIMARY KEY (user_id);


--
-- Name: ai_generations ai_generations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_generations
    ADD CONSTRAINT ai_generations_pkey PRIMARY KEY (id);


--
-- Name: ai_smart_offers ai_smart_offers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_smart_offers
    ADD CONSTRAINT ai_smart_offers_pkey PRIMARY KEY (id);


--
-- Name: ai_subscriptions ai_subscriptions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_subscriptions
    ADD CONSTRAINT ai_subscriptions_pkey PRIMARY KEY (id);


--
-- Name: ai_subscriptions ai_subscriptions_profile_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_subscriptions
    ADD CONSTRAINT ai_subscriptions_profile_id_key UNIQUE (profile_id);


--
-- Name: attacks attacks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attacks
    ADD CONSTRAINT attacks_pkey PRIMARY KEY (id);


--
-- Name: auto_notification_log auto_notification_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.auto_notification_log
    ADD CONSTRAINT auto_notification_log_pkey PRIMARY KEY (profile_id);


--
-- Name: battle_inventory battle_inventory_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.battle_inventory
    ADD CONSTRAINT battle_inventory_pkey PRIMARY KEY (id);


--
-- Name: battle_inventory battle_inventory_user_package_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.battle_inventory
    ADD CONSTRAINT battle_inventory_user_package_unique UNIQUE (user_id, category, package_key);


--
-- Name: characters characters_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.characters
    ADD CONSTRAINT characters_pkey PRIMARY KEY (id);


--
-- Name: crash_notification_log crash_notification_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crash_notification_log
    ADD CONSTRAINT crash_notification_log_pkey PRIMARY KEY (profile_id);


--
-- Name: game_bets game_bets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.game_bets
    ADD CONSTRAINT game_bets_pkey PRIMARY KEY (id);


--
-- Name: game_crash_rounds game_crash_rounds_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.game_crash_rounds
    ADD CONSTRAINT game_crash_rounds_pkey PRIMARY KEY (round_id);


--
-- Name: game_notifications game_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.game_notifications
    ADD CONSTRAINT game_notifications_pkey PRIMARY KEY (id);


--
-- Name: mining_reminders mining_reminders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mining_reminders
    ADD CONSTRAINT mining_reminders_pkey PRIMARY KEY (profile_id);


--
-- Name: mining_sessions mining_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mining_sessions
    ADD CONSTRAINT mining_sessions_pkey PRIMARY KEY (id);


--
-- Name: prize_broadcast_log prize_broadcast_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prize_broadcast_log
    ADD CONSTRAINT prize_broadcast_log_pkey PRIMARY KEY (profile_id);


--
-- Name: profiles profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_pkey PRIMARY KEY (id);


--
-- Name: profiles profiles_referral_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_referral_code_key UNIQUE (referral_code);


--
-- Name: profiles profiles_telegram_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_telegram_id_key UNIQUE (telegram_id);


--
-- Name: profiles profiles_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_user_id_key UNIQUE (user_id);


--
-- Name: pvp_character_owned pvp_character_owned_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_character_owned
    ADD CONSTRAINT pvp_character_owned_pkey PRIMARY KEY (id);


--
-- Name: pvp_character_owned pvp_character_owned_profile_id_character_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_character_owned
    ADD CONSTRAINT pvp_character_owned_profile_id_character_key_key UNIQUE (profile_id, character_key);


--
-- Name: pvp_characters pvp_characters_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_characters
    ADD CONSTRAINT pvp_characters_key_key UNIQUE (key);


--
-- Name: pvp_characters pvp_characters_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_characters
    ADD CONSTRAINT pvp_characters_pkey PRIMARY KEY (id);


--
-- Name: pvp_match_players pvp_match_players_match_id_slot_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_match_players
    ADD CONSTRAINT pvp_match_players_match_id_slot_key UNIQUE (match_id, slot);


--
-- Name: pvp_match_players pvp_match_players_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_match_players
    ADD CONSTRAINT pvp_match_players_pkey PRIMARY KEY (id);


--
-- Name: pvp_matches pvp_matches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_matches
    ADD CONSTRAINT pvp_matches_pkey PRIMARY KEY (id);


--
-- Name: pvp_stats pvp_stats_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_stats
    ADD CONSTRAINT pvp_stats_pkey PRIMARY KEY (profile_id);


--
-- Name: pvp_weapon_owned pvp_weapon_owned_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_weapon_owned
    ADD CONSTRAINT pvp_weapon_owned_pkey PRIMARY KEY (id);


--
-- Name: pvp_weapon_owned pvp_weapon_owned_profile_id_weapon_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_weapon_owned
    ADD CONSTRAINT pvp_weapon_owned_profile_id_weapon_key_key UNIQUE (profile_id, weapon_key);


--
-- Name: pvp_weapons pvp_weapons_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_weapons
    ADD CONSTRAINT pvp_weapons_pkey PRIMARY KEY (key);


--
-- Name: referral_rewards referral_rewards_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.referral_rewards
    ADD CONSTRAINT referral_rewards_pkey PRIMARY KEY (id);


--
-- Name: servers servers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.servers
    ADD CONSTRAINT servers_pkey PRIMARY KEY (id);


--
-- Name: stakes stakes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stakes
    ADD CONSTRAINT stakes_pkey PRIMARY KEY (id);


--
-- Name: staking_personal_offers staking_personal_offers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staking_personal_offers
    ADD CONSTRAINT staking_personal_offers_pkey PRIMARY KEY (id);


--
-- Name: staking_plans staking_plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staking_plans
    ADD CONSTRAINT staking_plans_pkey PRIMARY KEY (id);


--
-- Name: star_payments star_payments_payload_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.star_payments
    ADD CONSTRAINT star_payments_payload_key UNIQUE (payload);


--
-- Name: star_payments star_payments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.star_payments
    ADD CONSTRAINT star_payments_pkey PRIMARY KEY (id);


--
-- Name: tasks tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tasks
    ADD CONSTRAINT tasks_pkey PRIMARY KEY (id);


--
-- Name: telegram_admins telegram_admins_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telegram_admins
    ADD CONSTRAINT telegram_admins_pkey PRIMARY KEY (telegram_id);


--
-- Name: telegram_notifications telegram_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telegram_notifications
    ADD CONSTRAINT telegram_notifications_pkey PRIMARY KEY (id);


--
-- Name: telegram_task_drafts telegram_task_drafts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telegram_task_drafts
    ADD CONSTRAINT telegram_task_drafts_pkey PRIMARY KEY (telegram_id);


--
-- Name: ton_payment_intents ton_payment_intents_memo_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ton_payment_intents
    ADD CONSTRAINT ton_payment_intents_memo_key UNIQUE (memo);


--
-- Name: ton_payment_intents ton_payment_intents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ton_payment_intents
    ADD CONSTRAINT ton_payment_intents_pkey PRIMARY KEY (id);


--
-- Name: ton_payment_intents ton_payment_intents_tx_hash_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ton_payment_intents
    ADD CONSTRAINT ton_payment_intents_tx_hash_key UNIQUE (tx_hash);


--
-- Name: transactions transactions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT transactions_pkey PRIMARY KEY (id);


--
-- Name: user_nfts user_nfts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_nfts
    ADD CONSTRAINT user_nfts_pkey PRIMARY KEY (id);


--
-- Name: user_roles user_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_pkey PRIMARY KEY (id);


--
-- Name: user_roles user_roles_user_id_role_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_user_id_role_key UNIQUE (user_id, role);


--
-- Name: user_servers user_servers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_servers
    ADD CONSTRAINT user_servers_pkey PRIMARY KEY (id);


--
-- Name: user_servers user_servers_user_id_server_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_servers
    ADD CONSTRAINT user_servers_user_id_server_id_key UNIQUE (user_id, server_id);


--
-- Name: user_tasks user_tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_tasks
    ADD CONSTRAINT user_tasks_pkey PRIMARY KEY (id);


--
-- Name: user_tasks user_tasks_user_id_task_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_tasks
    ADD CONSTRAINT user_tasks_user_id_task_id_key UNIQUE (user_id, task_id);


--
-- Name: ai_generations_profile_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ai_generations_profile_idx ON public.ai_generations USING btree (profile_id, created_at DESC);


--
-- Name: ai_smart_offers_tg_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ai_smart_offers_tg_idx ON public.ai_smart_offers USING btree (telegram_id, expires_at DESC);


--
-- Name: attacks_character_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX attacks_character_idx ON public.attacks USING btree (character_id, created_at DESC);


--
-- Name: attacks_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX attacks_user_idx ON public.attacks USING btree (user_id, created_at DESC);


--
-- Name: auto_notification_log_last_sent_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX auto_notification_log_last_sent_idx ON public.auto_notification_log USING btree (last_sent_at);


--
-- Name: battle_inventory_user_package_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX battle_inventory_user_package_key ON public.battle_inventory USING btree (user_id, package_key);


--
-- Name: idx_attacks_character_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attacks_character_created_at ON public.attacks USING btree (character_id, created_at DESC);


--
-- Name: idx_attacks_user_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attacks_user_created_at ON public.attacks USING btree (user_id, created_at DESC);


--
-- Name: idx_battle_inventory_category; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_battle_inventory_category ON public.battle_inventory USING btree (category);


--
-- Name: idx_battle_inventory_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_battle_inventory_user_id ON public.battle_inventory USING btree (user_id);


--
-- Name: idx_game_bets_telegram; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_game_bets_telegram ON public.game_bets USING btree (telegram_id, created_at DESC);


--
-- Name: idx_profiles_referral_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profiles_referral_code ON public.profiles USING btree (referral_code);


--
-- Name: idx_profiles_telegram_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profiles_telegram_id ON public.profiles USING btree (telegram_id);


--
-- Name: idx_referral_rewards_referred_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_referral_rewards_referred_user_id ON public.referral_rewards USING btree (referred_user_id);


--
-- Name: idx_referral_rewards_referrer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_referral_rewards_referrer_id ON public.referral_rewards USING btree (referrer_id);


--
-- Name: idx_stakes_profile; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stakes_profile ON public.stakes USING btree (profile_id, status);


--
-- Name: idx_staking_personal_offers_profile_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_staking_personal_offers_profile_active ON public.staking_personal_offers USING btree (profile_id, expires_at DESC) WHERE is_active;


--
-- Name: idx_star_payments_profile; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_star_payments_profile ON public.star_payments USING btree (profile_id);


--
-- Name: idx_telegram_notifications_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telegram_notifications_profile_id ON public.telegram_notifications USING btree (profile_id);


--
-- Name: idx_telegram_notifications_status_scheduled_for; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telegram_notifications_status_scheduled_for ON public.telegram_notifications USING btree (status, scheduled_for);


--
-- Name: idx_user_nfts_telegram; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_nfts_telegram ON public.user_nfts USING btree (telegram_id);


--
-- Name: idx_user_servers_user_server; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_servers_user_server ON public.user_servers USING btree (user_id, server_id);


--
-- Name: idx_user_tasks_user_task; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_tasks_user_task ON public.user_tasks USING btree (user_id, task_id);


--
-- Name: mining_sessions_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX mining_sessions_user_idx ON public.mining_sessions USING btree (user_id, claimed);


--
-- Name: pvp_match_players_match_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pvp_match_players_match_idx ON public.pvp_match_players USING btree (match_id);


--
-- Name: pvp_matches_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pvp_matches_status_idx ON public.pvp_matches USING btree (status, created_at DESC);


--
-- Name: referral_rewards_referrer_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX referral_rewards_referrer_idx ON public.referral_rewards USING btree (referrer_id);


--
-- Name: ton_payment_intents_lookup_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ton_payment_intents_lookup_idx ON public.ton_payment_intents USING btree (telegram_id, status, created_at DESC);


--
-- Name: ton_payment_intents_pending_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ton_payment_intents_pending_idx ON public.ton_payment_intents USING btree (status, expires_at) WHERE (status = ANY (ARRAY['created'::text, 'submitted'::text]));


--
-- Name: transactions_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX transactions_user_idx ON public.transactions USING btree (user_id, created_at DESC);


--
-- Name: user_servers_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX user_servers_user_idx ON public.user_servers USING btree (user_id);


--
-- Name: ai_subscriptions ai_subscriptions_set_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER ai_subscriptions_set_updated_at BEFORE UPDATE ON public.ai_subscriptions FOR EACH ROW EXECUTE FUNCTION public.game_touch_updated_at();


--
-- Name: ton_payment_intents set_ton_payment_intent_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER set_ton_payment_intent_updated_at BEFORE UPDATE ON public.ton_payment_intents FOR EACH ROW EXECUTE FUNCTION public.set_ton_payment_intent_updated_at();


--
-- Name: characters trg_auto_activate_next_character; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_auto_activate_next_character AFTER UPDATE ON public.characters FOR EACH ROW EXECUTE FUNCTION public.auto_activate_next_character();


--
-- Name: characters trg_characters_updated; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_characters_updated BEFORE UPDATE ON public.characters FOR EACH ROW EXECUTE FUNCTION public.game_touch_updated_at();


--
-- Name: battle_inventory trg_inventory_updated; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_inventory_updated BEFORE UPDATE ON public.battle_inventory FOR EACH ROW EXECUTE FUNCTION public.game_touch_updated_at();


--
-- Name: mining_sessions trg_mining_updated; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_mining_updated BEFORE UPDATE ON public.mining_sessions FOR EACH ROW EXECUTE FUNCTION public.game_touch_updated_at();


--
-- Name: servers trg_servers_updated; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_servers_updated BEFORE UPDATE ON public.servers FOR EACH ROW EXECUTE FUNCTION public.game_touch_updated_at();


--
-- Name: stakes trg_stakes_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_stakes_updated_at BEFORE UPDATE ON public.stakes FOR EACH ROW EXECUTE FUNCTION public.game_touch_updated_at();


--
-- Name: staking_personal_offers trg_staking_personal_offers_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_staking_personal_offers_updated_at BEFORE UPDATE ON public.staking_personal_offers FOR EACH ROW EXECUTE FUNCTION public.game_touch_updated_at();


--
-- Name: staking_plans trg_staking_plans_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_staking_plans_updated_at BEFORE UPDATE ON public.staking_plans FOR EACH ROW EXECUTE FUNCTION public.game_touch_updated_at();


--
-- Name: tasks trg_tasks_updated; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_tasks_updated BEFORE UPDATE ON public.tasks FOR EACH ROW EXECUTE FUNCTION public.game_touch_updated_at();


--
-- Name: telegram_task_drafts trg_telegram_task_drafts_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_telegram_task_drafts_updated_at BEFORE UPDATE ON public.telegram_task_drafts FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: battle_inventory update_battle_inventory_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_battle_inventory_updated_at BEFORE UPDATE ON public.battle_inventory FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: characters update_characters_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_characters_updated_at BEFORE UPDATE ON public.characters FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: profiles update_profiles_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: pvp_character_owned update_pvp_character_owned_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_pvp_character_owned_updated_at BEFORE UPDATE ON public.pvp_character_owned FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: pvp_characters update_pvp_characters_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_pvp_characters_updated_at BEFORE UPDATE ON public.pvp_characters FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: servers update_servers_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_servers_updated_at BEFORE UPDATE ON public.servers FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: tasks update_tasks_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_tasks_updated_at BEFORE UPDATE ON public.tasks FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: telegram_notifications update_telegram_notifications_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_telegram_notifications_updated_at BEFORE UPDATE ON public.telegram_notifications FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: transactions update_transactions_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_transactions_updated_at BEFORE UPDATE ON public.transactions FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: ad_watch_progress ad_watch_progress_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ad_watch_progress
    ADD CONSTRAINT ad_watch_progress_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: attacks attacks_character_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attacks
    ADD CONSTRAINT attacks_character_id_fkey FOREIGN KEY (character_id) REFERENCES public.characters(id) ON DELETE CASCADE;


--
-- Name: attacks attacks_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attacks
    ADD CONSTRAINT attacks_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: auto_notification_log auto_notification_log_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.auto_notification_log
    ADD CONSTRAINT auto_notification_log_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: battle_inventory battle_inventory_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.battle_inventory
    ADD CONSTRAINT battle_inventory_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: characters characters_defeated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.characters
    ADD CONSTRAINT characters_defeated_by_fkey FOREIGN KEY (defeated_by) REFERENCES public.profiles(id);


--
-- Name: crash_notification_log crash_notification_log_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crash_notification_log
    ADD CONSTRAINT crash_notification_log_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: mining_sessions mining_sessions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mining_sessions
    ADD CONSTRAINT mining_sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: profiles profiles_referred_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_referred_by_fkey FOREIGN KEY (referred_by) REFERENCES public.profiles(id);


--
-- Name: pvp_character_owned pvp_character_owned_character_key_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_character_owned
    ADD CONSTRAINT pvp_character_owned_character_key_fkey FOREIGN KEY (character_key) REFERENCES public.pvp_characters(key) ON DELETE CASCADE;


--
-- Name: pvp_match_players pvp_match_players_match_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_match_players
    ADD CONSTRAINT pvp_match_players_match_id_fkey FOREIGN KEY (match_id) REFERENCES public.pvp_matches(id) ON DELETE CASCADE;


--
-- Name: pvp_weapon_owned pvp_weapon_owned_weapon_key_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pvp_weapon_owned
    ADD CONSTRAINT pvp_weapon_owned_weapon_key_fkey FOREIGN KEY (weapon_key) REFERENCES public.pvp_weapons(key) ON DELETE CASCADE;


--
-- Name: referral_rewards referral_rewards_referred_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.referral_rewards
    ADD CONSTRAINT referral_rewards_referred_user_id_fkey FOREIGN KEY (referred_user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: referral_rewards referral_rewards_referrer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.referral_rewards
    ADD CONSTRAINT referral_rewards_referrer_id_fkey FOREIGN KEY (referrer_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: stakes stakes_plan_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stakes
    ADD CONSTRAINT stakes_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES public.staking_plans(id);


--
-- Name: stakes stakes_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stakes
    ADD CONSTRAINT stakes_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: staking_personal_offers staking_personal_offers_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staking_personal_offers
    ADD CONSTRAINT staking_personal_offers_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: telegram_notifications telegram_notifications_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telegram_notifications
    ADD CONSTRAINT telegram_notifications_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: transactions transactions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT transactions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: user_roles user_roles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: user_servers user_servers_server_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_servers
    ADD CONSTRAINT user_servers_server_id_fkey FOREIGN KEY (server_id) REFERENCES public.servers(id) ON DELETE CASCADE;


--
-- Name: user_servers user_servers_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_servers
    ADD CONSTRAINT user_servers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: user_tasks user_tasks_task_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_tasks
    ADD CONSTRAINT user_tasks_task_id_fkey FOREIGN KEY (task_id) REFERENCES public.tasks(id) ON DELETE CASCADE;


--
-- Name: user_tasks user_tasks_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_tasks
    ADD CONSTRAINT user_tasks_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: characters Admins can manage characters; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admins can manage characters" ON public.characters USING (public.has_role(auth.uid(), 'admin'::public.app_role));


--
-- Name: user_roles Admins can manage roles; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admins can manage roles" ON public.user_roles USING (public.has_role(auth.uid(), 'admin'::public.app_role));


--
-- Name: servers Admins can manage servers; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admins can manage servers" ON public.servers USING (public.has_role(auth.uid(), 'admin'::public.app_role));


--
-- Name: tasks Admins can manage tasks; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admins can manage tasks" ON public.tasks USING (public.has_role(auth.uid(), 'admin'::public.app_role));


--
-- Name: attacks Anyone can attack; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can attack" ON public.attacks FOR INSERT WITH CHECK (true);


--
-- Name: user_tasks Anyone can complete tasks; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can complete tasks" ON public.user_tasks FOR INSERT WITH CHECK (true);


--
-- Name: profiles Anyone can insert profile; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can insert profile" ON public.profiles FOR INSERT WITH CHECK (true);


--
-- Name: transactions Anyone can insert transactions; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can insert transactions" ON public.transactions FOR INSERT WITH CHECK (true);


--
-- Name: user_servers Anyone can purchase servers; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can purchase servers" ON public.user_servers FOR INSERT WITH CHECK (true);


--
-- Name: mining_sessions Anyone can start mining; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can start mining" ON public.mining_sessions FOR INSERT WITH CHECK (true);


--
-- Name: characters Anyone can update character hp; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can update character hp" ON public.characters FOR UPDATE USING (true) WITH CHECK (true);


--
-- Name: mining_sessions Anyone can update mining; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can update mining" ON public.mining_sessions FOR UPDATE USING (true);


--
-- Name: profiles Anyone can update profile; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can update profile" ON public.profiles FOR UPDATE USING (true);


--
-- Name: staking_plans Anyone can view active staking plans; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view active staking plans" ON public.staking_plans FOR SELECT USING (true);


--
-- Name: attacks Anyone can view attacks; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view attacks" ON public.attacks FOR SELECT USING (true);


--
-- Name: characters Anyone can view characters; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view characters" ON public.characters FOR SELECT USING (true);


--
-- Name: user_nfts Anyone can view generated NFTs; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view generated NFTs" ON public.user_nfts FOR SELECT USING (true);


--
-- Name: mining_sessions Anyone can view mining; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view mining" ON public.mining_sessions FOR SELECT USING (true);


--
-- Name: profiles Anyone can view profiles; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view profiles" ON public.profiles FOR SELECT USING (true);


--
-- Name: servers Anyone can view servers; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view servers" ON public.servers FOR SELECT USING (true);


--
-- Name: user_servers Anyone can view servers; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view servers" ON public.user_servers FOR SELECT USING (true);


--
-- Name: tasks Anyone can view tasks; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view tasks" ON public.tasks FOR SELECT USING (true);


--
-- Name: user_tasks Anyone can view tasks; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view tasks" ON public.user_tasks FOR SELECT USING (true);


--
-- Name: transactions Anyone can view transactions; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can view transactions" ON public.transactions FOR SELECT USING (true);


--
-- Name: pvp_characters Characters are public; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Characters are public" ON public.pvp_characters FOR SELECT USING (true);


--
-- Name: game_crash_rounds Crash round results are public; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Crash round results are public" ON public.game_crash_rounds FOR SELECT TO anon, authenticated USING (true);


--
-- Name: battle_inventory No direct access to battle_inventory; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "No direct access to battle_inventory" ON public.battle_inventory USING (false) WITH CHECK (false);


--
-- Name: referral_rewards No direct access to referral_rewards; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "No direct access to referral_rewards" ON public.referral_rewards USING (false) WITH CHECK (false);


--
-- Name: telegram_admins No direct access to telegram_admins; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "No direct access to telegram_admins" ON public.telegram_admins USING (false) WITH CHECK (false);


--
-- Name: telegram_notifications No direct access to telegram_notifications; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "No direct access to telegram_notifications" ON public.telegram_notifications USING (false) WITH CHECK (false);


--
-- Name: staking_personal_offers No direct client access to personal staking offers; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "No direct client access to personal staking offers" ON public.staking_personal_offers TO anon, authenticated USING (false) WITH CHECK (false);


--
-- Name: stakes No direct client access to stakes; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "No direct client access to stakes" ON public.stakes FOR SELECT USING (false);


--
-- Name: pvp_character_owned Owned characters readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Owned characters readable" ON public.pvp_character_owned FOR SELECT USING (true);


--
-- Name: user_roles Users can view own roles; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own roles" ON public.user_roles FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: ad_watch_progress; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.ad_watch_progress ENABLE ROW LEVEL SECURITY;

--
-- Name: ai_generations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.ai_generations ENABLE ROW LEVEL SECURITY;

--
-- Name: ai_generations ai_generations_service_only; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY ai_generations_service_only ON public.ai_generations TO service_role USING (true) WITH CHECK (true);


--
-- Name: ai_smart_offers; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.ai_smart_offers ENABLE ROW LEVEL SECURITY;

--
-- Name: ai_subscriptions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.ai_subscriptions ENABLE ROW LEVEL SECURITY;

--
-- Name: ai_subscriptions ai_subscriptions_service_only; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY ai_subscriptions_service_only ON public.ai_subscriptions TO service_role USING (true) WITH CHECK (true);


--
-- Name: attacks; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.attacks ENABLE ROW LEVEL SECURITY;

--
-- Name: attacks attacks readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "attacks readable" ON public.attacks FOR SELECT TO anon, authenticated USING (true);


--
-- Name: auto_notification_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.auto_notification_log ENABLE ROW LEVEL SECURITY;

--
-- Name: battle_inventory; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.battle_inventory ENABLE ROW LEVEL SECURITY;

--
-- Name: characters; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.characters ENABLE ROW LEVEL SECURITY;

--
-- Name: characters characters readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "characters readable" ON public.characters FOR SELECT TO anon, authenticated USING (true);


--
-- Name: crash_notification_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.crash_notification_log ENABLE ROW LEVEL SECURITY;

--
-- Name: game_notifications game notifications readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "game notifications readable" ON public.game_notifications FOR SELECT TO anon, authenticated USING (true);


--
-- Name: game_bets; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.game_bets ENABLE ROW LEVEL SECURITY;

--
-- Name: game_bets game_bets_readonly; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY game_bets_readonly ON public.game_bets FOR SELECT USING (true);


--
-- Name: game_crash_rounds; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.game_crash_rounds ENABLE ROW LEVEL SECURITY;

--
-- Name: game_notifications; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.game_notifications ENABLE ROW LEVEL SECURITY;

--
-- Name: battle_inventory inventory readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "inventory readable" ON public.battle_inventory FOR SELECT TO anon, authenticated USING (true);


--
-- Name: pvp_match_players match players readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "match players readable" ON public.pvp_match_players FOR SELECT USING (true);


--
-- Name: pvp_matches matches readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "matches readable" ON public.pvp_matches FOR SELECT USING (true);


--
-- Name: mining_sessions mining readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "mining readable" ON public.mining_sessions FOR SELECT TO anon, authenticated USING (true);


--
-- Name: mining_reminders; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mining_reminders ENABLE ROW LEVEL SECURITY;

--
-- Name: mining_sessions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mining_sessions ENABLE ROW LEVEL SECURITY;

--
-- Name: pvp_weapon_owned owned weapons readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "owned weapons readable" ON public.pvp_weapon_owned FOR SELECT USING (true);


--
-- Name: prize_broadcast_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.prize_broadcast_log ENABLE ROW LEVEL SECURITY;

--
-- Name: profiles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

--
-- Name: pvp_stats pvp stats readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "pvp stats readable" ON public.pvp_stats FOR SELECT USING (true);


--
-- Name: pvp_character_owned; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.pvp_character_owned ENABLE ROW LEVEL SECURITY;

--
-- Name: pvp_characters; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.pvp_characters ENABLE ROW LEVEL SECURITY;

--
-- Name: pvp_match_players; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.pvp_match_players ENABLE ROW LEVEL SECURITY;

--
-- Name: pvp_matches; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.pvp_matches ENABLE ROW LEVEL SECURITY;

--
-- Name: pvp_stats; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.pvp_stats ENABLE ROW LEVEL SECURITY;

--
-- Name: pvp_weapon_owned; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.pvp_weapon_owned ENABLE ROW LEVEL SECURITY;

--
-- Name: pvp_weapons; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.pvp_weapons ENABLE ROW LEVEL SECURITY;

--
-- Name: referral_rewards referral rewards readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "referral rewards readable" ON public.referral_rewards FOR SELECT TO anon, authenticated USING (true);


--
-- Name: referral_rewards; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.referral_rewards ENABLE ROW LEVEL SECURITY;

--
-- Name: servers; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.servers ENABLE ROW LEVEL SECURITY;

--
-- Name: servers servers readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "servers readable" ON public.servers FOR SELECT TO anon, authenticated USING (true);


--
-- Name: mining_reminders service role manages mining reminders; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "service role manages mining reminders" ON public.mining_reminders TO service_role USING (true) WITH CHECK (true);


--
-- Name: prize_broadcast_log service role manages prize broadcast log; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "service role manages prize broadcast log" ON public.prize_broadcast_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: ai_smart_offers service role manages smart offers; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "service role manages smart offers" ON public.ai_smart_offers TO service_role USING (true) WITH CHECK (true);


--
-- Name: star_payments service role manages star payments; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "service role manages star payments" ON public.star_payments TO service_role USING (true) WITH CHECK (true);


--
-- Name: telegram_task_drafts service role only; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "service role only" ON public.telegram_task_drafts TO service_role USING (true) WITH CHECK (true);


--
-- Name: stakes; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.stakes ENABLE ROW LEVEL SECURITY;

--
-- Name: staking_personal_offers; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.staking_personal_offers ENABLE ROW LEVEL SECURITY;

--
-- Name: staking_plans; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.staking_plans ENABLE ROW LEVEL SECURITY;

--
-- Name: star_payments; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.star_payments ENABLE ROW LEVEL SECURITY;

--
-- Name: tasks; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tasks ENABLE ROW LEVEL SECURITY;

--
-- Name: tasks tasks readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "tasks readable" ON public.tasks FOR SELECT TO anon, authenticated USING (true);


--
-- Name: telegram_admins; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.telegram_admins ENABLE ROW LEVEL SECURITY;

--
-- Name: telegram_notifications; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.telegram_notifications ENABLE ROW LEVEL SECURITY;

--
-- Name: telegram_task_drafts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.telegram_task_drafts ENABLE ROW LEVEL SECURITY;

--
-- Name: ton_payment_intents; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.ton_payment_intents ENABLE ROW LEVEL SECURITY;

--
-- Name: transactions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;

--
-- Name: user_nfts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_nfts ENABLE ROW LEVEL SECURITY;

--
-- Name: user_roles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

--
-- Name: user_servers; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_servers ENABLE ROW LEVEL SECURITY;

--
-- Name: user_servers user_servers readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "user_servers readable" ON public.user_servers FOR SELECT TO anon, authenticated USING (true);


--
-- Name: user_tasks; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_tasks ENABLE ROW LEVEL SECURITY;

--
-- Name: user_tasks user_tasks readable; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "user_tasks readable" ON public.user_tasks FOR SELECT TO anon, authenticated USING (true);


--
-- Name: pvp_weapons weapons are public; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "weapons are public" ON public.pvp_weapons FOR SELECT USING (true);


--
-- PostgreSQL database dump complete
--

\unrestrict yK81mXwIYa9sFA7Q1EYXJsKOWq0fRadRgm6QZzcIgQ8muYkJlHokX2bxcJdXLIn

